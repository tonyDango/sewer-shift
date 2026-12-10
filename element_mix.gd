extends RefCounted

const COLORS={"W":Color("#79def1"),"F":Color("#ff9956"),"I":Color("#b8eaff"),"L":Color("#d5abff"),"P":Color("#b3e876")}
# Check both orders so the sequence of the two players' packets cannot change the recipe.
const PAIRS={"FW":"蒸发","FI":"融化","FL":"超载","IW":"冻结","LW":"感电","IL":"超导","FP":"毒燃","IP":"脆化","LP":"离解","PW":"溶毒"}
const AOE=["超载","超导","毒燃","离解"]

static func strike(f,m,base:float,element:String,apply:bool) -> void:
	if m.hp<=0.: return
	var name:=""
	var bonus:=0.
	var trigger:=base if base>0. else 18.
	var previous:String=m.body.get_meta("mix_element","")
	if apply and f.clock>=float(m.body.get_meta("mix_lock",-1.)):
		if previous!="" and previous!=element and f.clock<float(m.body.get_meta("mix_until",-1.)):
			name=PAIRS.get(previous+element,PAIRS.get(element+previous,""))
		if name!="":
			m.body.set_meta("mix_element","")
			m.body.set_meta("mix_lock",f.clock+.68)
		else:
			m.body.set_meta("mix_element",element)
			m.body.set_meta("mix_until",f.clock+4.)
	match name:
		"蒸发": bonus=trigger*(1.0 if element=="W" else .50)
		"融化": bonus=trigger*(1.0 if element=="F" else .50)
		"冻结":
			f.stagger(m,.38 if m.kind==4 else 1.55)
			m.body.set_meta("shell",f.clock+(.38 if m.kind==4 else 1.55))
		"脆化","超导":
			m.body.set_meta("mix_brittle",f.clock+4.)
			bonus=trigger*.35
		"感电","离解","超载","毒燃","溶毒": bonus=12.+trigger*.6
	if element=="W" and f.clock<float(m.body.get_meta("mix_brittle",-1.)): base*=1.35
	if base<=0. and name=="": return
	if name=="溶毒" or name=="毒燃":
		m.body.set_meta("mix_ticks",3)
		m.body.set_meta("mix_tick_at",f.clock+.7)
		m.body.set_meta("mix_dot","P" if name=="溶毒" else "F")
	if name=="离解": f.stagger(m,.22 if m.kind==4 else .85)
	var at:Vector3=f.water.center(m)
	f.combat_text(at,base+bonus,element,name)
	if base+bonus>0.: f._hit(m,base+bonus,Vector3.ZERO,false)
	if name=="": return
	m.body.set_meta("last_mix",name)
	if name=="脆化": f.stagger(m,.2 if m.kind==4 else .75)
	if name=="感电" or name in AOE:
		var origin:=at
		var visited:=[m]
		for hop in 3:
			var pool:Array=f.water.nearby(origin,5.8 if name=="感电" else 3.6,visited)
			if pool.is_empty(): break
			var target=pool[0]
			visited.append(target)
			var impact:Vector3=f.water.center(target)
			if not f.water.solid(origin,impact).is_empty(): continue
			var splash:float=maxf(10.,(base+bonus)*(.60 if hop==0 else .40))
			f.combat_text(impact,splash,element,"")
			f._hit(target,splash,Vector3.ZERO,false)
			if name=="感电":
				f.water.fx.arc_link(origin,impact)
				origin=impact
			elif name=="超载": target.shove+=at.direction_to(impact)*6.

static func tick(f,m) -> void:
	var left:=int(m.body.get_meta("mix_ticks",0))
	if left<=0 or f.clock<float(m.body.get_meta("mix_tick_at",0.)): return
	m.body.set_meta("mix_ticks",left-1)
	m.body.set_meta("mix_tick_at",f.clock+.70)
	var school:String=m.body.get_meta("mix_dot")
	var damage:=14. if school=="F" else 11.
	f.combat_text(f.water.center(m),damage,school,"")
	f._hit(m,damage,Vector3.ZERO,false)
