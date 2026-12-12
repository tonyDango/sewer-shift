extends RefCounted

# A lobby listens on one UDP port. Searching guests use ephemeral return
# ports, so several players on the same computer can join independently.
const PORT:=29456
const PREFIX:="SEWER511"
var udp:PacketPeerUDP
var code:=""
var challenge:=""
var countdown:=0.
var retry:=0.

func clear() -> void:
	if udp!=null: udp.close()
	udp=null
	challenge=""
	code=""
	countdown=0.

func listen() -> bool:
	clear()
	udp=PacketPeerUDP.new()
	if udp.bind(PORT,"0.0.0.0")!=OK: return false
	code=str(100000+Crypto.new().generate_random_bytes(4).decode_u32(0)%900000)
	return true

func search(value:String) -> bool:
	clear()
	udp=PacketPeerUDP.new()
	if udp.bind(0,"0.0.0.0")!=OK: return false
	udp.set_broadcast_enabled(true)
	code=value
	challenge=Crypto.new().generate_random_bytes(8).hex_encode()
	countdown=5.
	retry=0.
	return true

func _send(address:String,port:int,text:String) -> void:
	if udp.set_dest_address(address,port)==OK:
		udp.put_packet(text.to_ascii_buffer())

# Never deserialize objects supplied by the network. Reply only to a
# well-formed query for this room, echoing a nonce unique to this search.
func poll(dt:float,full:bool) -> String:
	if udp==null: return ""
	var prefix:=PREFIX+" "+code+" "
	if not challenge.is_empty():
		countdown-=dt
		retry-=dt
		if retry<=0.:
			retry=.42
			_send("255.255.255.255",PORT,prefix+challenge)
			_send("127.0.0.1",PORT,prefix+challenge)
	for i in mini(32,udp.get_available_packet_count()):
		var packet:=udp.get_packet()
		if packet.size()<24 or packet.size()>48: continue
		var text:=packet.get_string_from_ascii()
		var sender:=udp.get_packet_ip()
		var port:=udp.get_packet_port()
		if challenge.is_empty():
			if not text.begins_with(prefix): continue
			var nonce:=text.trim_prefix(prefix)
			if nonce.length()!=16 or not nonce.is_valid_hex_number(false): continue
			_send(sender,port,PREFIX+(" FULL " if full else " OK ")+nonce)
		elif port==PORT:
			if text==PREFIX+" FULL "+challenge: return "full"
			if text==PREFIX+" OK "+challenge: return sender
	if not challenge.is_empty() and countdown<=0.: return "timeout"
	return ""
