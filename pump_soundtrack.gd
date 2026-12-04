extends Node

const TRACKS := {
	"station": "res://music/station.ogg",
	"current": "res://music/current.ogg",
	"iron": "res://music/iron.ogg",
}
# Keep the fight below the clearest part of a hit or a weapon bind.
const MIX_DB := {"station": -4.0, "current": -7.0, "iron": -7.0}
const CROSSFADE := 1.12
const MUSIC_BUS := &"Music"

var voices := {}
var weights := {}
var theme := ""
var level := 0.78
var page_gain := 1.0
var bed_gain := 1.0
var duck_gain := 1.0
var duck_time := 0.0
var duck_target := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(MUSIC_BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, MUSIC_BUS)
	for key: String in TRACKS:
		var voice := AudioStreamPlayer.new()
		var track := load(TRACKS[key]) as AudioStreamOggVorbis
		track.loop = true
		voice.stream = track
		voice.bus = MUSIC_BUS
		voice.volume_db = -80.0
		add_child(voice)
		voices[key] = voice
		weights[key] = 0.0

func scene_changed(state: String, mode: String) -> void:
	var in_fight := state in ["play", "pause", "upgrade"]
	theme = ("iron" if mode == "boss_rush" else "current") if in_fight else "station"
	page_gain = 0.44 if state in ["pause", "upgrade"] else (0.72 if state == "result" else 1.0)
	var incoming: AudioStreamPlayer = voices[theme]
	if not incoming.playing and _has_output():
		incoming.volume_db = -80.0
		incoming.play()

func _has_output() -> bool:
	if AudioServer.get_driver_name() != "Dummy" or not Engine.get_write_movie_path().is_empty():
		return true
	# Offline captures still need the score. A silent server has no audio sink.
	for bus in AudioServer.bus_count:
		for slot in AudioServer.get_bus_effect_count(bus):
			if not AudioServer.is_bus_effect_enabled(bus, slot):
				continue
			var effect := AudioServer.get_bus_effect(bus, slot)
			if effect is AudioEffectCapture or effect is AudioEffectRecord:
				return true
	return false

func set_level(value: float) -> void:
	level = clampf(value, 0.0, 1.0)
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	AudioServer.set_bus_mute(bus, level == 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, level)))

func accent(strength: float, duration: float) -> void:
	duck_target = minf(duck_target, strength)
	duck_time = maxf(duck_time, duration)

func _process(dt: float) -> void:
	_mix(dt)

func _exit_tree() -> void:
	for voice: AudioStreamPlayer in voices.values():
		voice.stop()
		voice.stream = null
	voices.clear()

func _mix(dt: float) -> void:
	bed_gain = lerpf(bed_gain, page_gain, 1.0 - exp(-5.0 * dt))
	duck_time = maxf(0.0, duck_time - dt)
	if duck_time <= 0.0:
		duck_target = 1.0
	var speed := 31.0 if duck_target < duck_gain else 4.8
	duck_gain = lerpf(duck_gain, duck_target, 1.0 - exp(-speed * dt))
	for key: String in voices:
		var voice: AudioStreamPlayer = voices[key]
		var weight := move_toward(float(weights[key]), float(theme == key), dt / CROSSFADE)
		weights[key] = weight
		if key != theme and weight == 0.0:
			if voice.playing:
				voice.stop()
			continue
		var gain := sin(weight * PI * 0.5) * bed_gain * duck_gain
		voice.volume_db = linear_to_db(gain) + float(MIX_DB[key]) if gain > 0.0 else -80.0
