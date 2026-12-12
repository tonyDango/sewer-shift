extends Node3D

signal mutation_reached(id:String)
var pending_mutation:=""
signal upgrades_offered(options: Array)
signal finished(won: bool)
signal duel_contact(at: Vector3, incoming: Vector3, kind: String)
signal feedback(cue: String, power: float)
signal struck(toward_source: Vector3, strength: float, absorbed: bool)
signal hazard_sounded(cue: String, at: Vector3)
signal impacted(at: Vector3, direction: Vector3, lethal: bool, tint: Color, heavy: bool)

const BossDuels = preload("res://boss_duels.gd")
var rush := BossDuels.new()
var duel := preload("res://duel_posture.gd").new()
var water = preload("res://water_combat.gd").new()
var mode := "shooter"

const SurvivalTarget = preload("res://survival_target.gd")
const SurvivalAttacks = preload("res://survival_attacks.gd")
const SurvivalTide = preload("res://survival_tide.gd")
const SludgeRupture = preload("res://sludge_rupture.gd")
var hazards := SurvivalAttacks.new()
var tide := SurvivalTide.new()
var ruptures: SludgeRupture
const EnemyMoves = preload("res://enemy_moves.gd")
const EnemyVisual = preload("res://enemy_visual.gd")
const EnemyWarning = preload("res://enemy_warning.gd")
const Cast = preload("res://cast.gd")
const ParryAction = preload("res://parry_action.gd")
var guard := ParryAction.new()
var evade := preload("res://dodge_action.gd").new()
const FieldMelee = preload("res://field_melee.gd")
var field := FieldMelee.new()
const Motion = preload("res://melee_motion.gd")
const SkillMotion = preload("res://skill_motion.gd")
const SkillStrikes = preload("res://skill_strikes.gd")
const LIMIT := 21.0
const DURATION := 720.0
const COLORS := [Color("#75e4ca"), Color("#ffcb72"), Color("#f1a7cd")]
const UPGRADE_DATA := {
	"counter_tide":["乘势追击","反击命中后，Q 和 E 的冷却各缩短 4 秒。","反击"],
	"counter_flow":["借力回压","每次打出反击都能为大招蓄力 18 点。","反击"],
	"counter_edge":["破阵","反击伤害从普通攻击的 1.75 倍升至 2.35 倍。","反击"],
	"counter_shell":["稳住阵脚","受伤时只失去一格反击蓄力。","反击"],
	"force": ["重锤手柄", "全部攻击伤害提高 20%。", "强袭"],
	"reach": ["伸缩长柄", "近战攻击距离提高 15%。", "强袭"],
	"tempo": ["滚珠握把", "普攻间隔缩短，攻速提高 8%。", "连击"],
	"vital": ["铆钉护衣", "生命上限 +24，并恢复 36 生命。", "生存"],
	"speed": ["防滑胶靴", "移动速度提高 10%。", "机动"],
	"magnet": ["回流水泵", "经验吸取半径 +1.8 米，经验收益 +10%。", "成长"],
	"charge": ["蓄压阀芯", "大招充能效率提高 25%。", "蓄压"],
	"skill": ["加压喷嘴", "Q、E 伤害 +28%，搋击触及范围 +8%。", "水力"],
	"crush": ["双层吸盘", "跳跃砸击伤害 +35%，额外击退敌人。", "终结"],
	"repair": ["应急补给", "恢复 55% 最大生命，护盾抵挡下次伤害。", "补给"],
	"blades": ["双岔水刃", "第四段轻击额外甩出两道穿透水刃，每道 22 伤害。", "质变 · 连击"],
	"blast": ["爆浆吸盘", "跳跃砸击可以击碎周围敌人的架势。", "质变 · 终结"],
	"capacitor": ["回压护瓣", "施放 Q 或 E 后，下一次跳跃砸击获得护盾并回复 12 压力。", "质变 · 水力"],
	"patch": ["加焊护片", "最大生命 +8，恢复 16 生命。", "储备"],
	"rim": ["加固钢圈", "全部攻击伤害提高 3%。", "储备"]
}
const WaterBuilds = preload("res://water_builds.gd")
const UNIQUE_UPGRADES := ["counter_tide","counter_flow","counter_edge","counter_shell","blades","blast","capacitor"]
const RESERVE_UPGRADES := ["patch","rim"]
const SPEED_BASE := [2.55, 4.13, 1.60, 2.16, 1.90, 3.06, 2.22, 2.52]
const XP_BASE := [2.0, 2.0, 7.0, 4.0, 60.0, 4.0, 6.0, 5.0]
const BODY_SIZE := [0.47, 0.38, 0.79, 0.52, 1.15, 0.53, 0.74, 0.58]
const DAMAGE_BASE := [11.0, 9.0, 22.0, 12.0, 29.0, 14.0, 19.0, 15.0]

const Fauna=preload("res://sewer_fauna.gd")
const Network=preload("res://sewer_network.gd")
var pressure_weapons:=preload("res://pressure_weapons.gd").new()
var station
var network: Network

func close_network() -> void:
	if is_instance_valid(network):
		remove_child(network)
		network.queue_free()
		network=null
	if station!=null: station.use_network(false)

func walk_step(from:Vector3,to:Vector3,radius:float) -> Vector3:
	return network.slide(from,to,radius) if network!=null else _bound(to,LIMIT-radius)

class Mob:
	var breed: int
	var nav_update:=0.0
	var occluded:=false
	var detour:=Vector3.ZERO
	var altitude:=0.0
	var flight_y:=-1.0
	var flight_stamp:=-1.0
	var lift:=0.0
	var vortex_until:=-1.0
	var vortex_center:=Vector3.ZERO
	var takeoff_at:=-10.0
	var body: Node3D
	var kind: int
	var hp: float
	var max_posture := 1.0
	var posture := 0.0
	var posture_delay := 0.0
	var lives := 1
	var max_lives := 1
	var defense_streak := 0
	var break_left := 0.0
	var life: float
	var speed: float
	var phase: float
	var timer := 0.0
	var tell := 0.0
	var target := Vector3.ZERO
	var shove := Vector3.ZERO
	var size: float
	var anim_clock := 0.0
	var move: Dictionary = {}
	var attack_elapsed := 0.0
	var beat_index := 0
	var pattern := 0
	var stun := 0.0
	var origin := Vector3.ZERO
	var landing := Vector3.ZERO
	var attack_dir := Vector3.FORWARD

var hero: Node3D
var locked_mob: Mob
var aim_pos := Vector3.ZERO
var view_forward := Vector3.FORWARD
var has_view_aim := false
var running := false
var clock := 0.0
var hp := 120.0
var max_hp := 120.0
var xp := 0.0
var xp_next := 8.0
var last_med_offer := -3
var level := 1
var kills := 0
var combo := 0
var q_cd := 0.0
var e_cd := 0.0
var ult := 20.0:
	set(value):
		var filled := ult < 100.0 and value >= 100.0
		ult = clampf(value, 0.0, 100.0)
		if filled:
			feedback.emit("ult_ready", 1.0)
var settings := {}
var stacks := {}
var mobs: Array[Mob] = []
var drops: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var blades: Array[Dictionary] = []
var burst_available := false
var capacitor_ready := false
var chosen_ids: Array = []
var arena_content: Node3D
var accent := Color("#35e0cc")
var invuln := 0.0
var shield := false
var next_enemy_commit := 0.0
var boss_count := 0
var wave := 0
var phase := 0.0
var facing := Vector3(0,0,1)
var atk_dir := Vector3(0,0,1)
var attack_timer := 0.0
var attack_length := 0.3
var attack_stage := 1
var attack_heavy := false
var attack_connected := false
var link_next := 0
var link_at := 1.0
var linked_start := false
var chain_timer := 0.0
var light_buffer := 0.0
var skill_id := ""
var skill_elapsed := 0.0
var skill_origin := Vector3.ZERO
var skill_direction := Vector3.FORWARD
var skill_side := Vector3.RIGHT
var skill_side_sign := 1.0
var skill_finisher_travel := 5.8
var skill_last_contact := Vector3.ZERO
var skill_hit_index := 0
var skill_path_t := 0.0
var skill_steered := false
var burst_stride := 1.0
var grace_time := 0.0
var deck := WaterBuilds.new()
var deck_rng := RandomNumberGenerator.new()
var run_seed := 0
var spawn_serial := 0
var practice := false
var rng := RandomNumberGenerator.new()
var material_cache := {}
var drop_mesh: SphereMesh
var shot_mesh: SphereMesh

var coop
const mix=preload("res://element_mix.gd")
var floats:Node3D
var drop_serial:=0

func linked() -> bool: return coop!=null and coop.active
func guest() -> bool: return linked() and not coop.hosting

func combat_text(at:Vector3,value:float,element:String,reaction:String) -> void:
	draw_combat_text(at,value,element,reaction)
	if linked() and coop.hosting: coop.impact.rpc(tide.stage,at,value,element,reaction)

func draw_combat_text(at:Vector3,value:float,element:String,reaction:String) -> void:
	if not is_instance_valid(floats) or floats.get_parent()!=arena_content:
		floats=preload("res://combat_float.gd").new()
		arena_content.add_child(floats)
	floats.show_hit(at,value,element,reaction)
	match reaction:
		"冻结","脆化": water.viz.ice_fan(at,1.05)
		"超载","超导","离解": water.viz.nova(at,2.15,mix.COLORS[element])
		"毒燃": water.viz.burning(at)
		"蒸发","融化","溶毒","感电": water.viz.splash(at,1.8,mix.COLORS[element])

func fallen() -> void:
	if linked(): coop.knockout()
	else: _end(false)

func _ready() -> void:
	rng.randomize()

func _rank(id: String) -> int:
	return int(stacks.get(id,0))

func set_settings(value: Dictionary) -> void:
	settings = value.duplicate()
	accent = COLORS[clampi(int(settings.get("accent",0)),0,2)]

func is_shooter() -> bool:
	return mode == "shooter"

func lock_target() -> Mob:
	if locked_mob != null and (is_shooter() or locked_mob.hp <= 0.0 or not is_instance_valid(locked_mob.body) or not mobs.has(locked_mob)):
		locked_mob = null
	return locked_mob

func toggle_target_lock() -> bool:
	if not running or is_shooter():
		return false
	if lock_target() != null:
		locked_mob = null
		return false
	for mob in mobs:
		if mob.hp > 0.0 and is_instance_valid(mob.body):
			locked_mob = mob
			return true
	return false

func lock_focus(mob: Mob) -> Vector3:
	return mob.body.global_position + Vector3.UP * clampf(mob.size*1.55,0.86,2.45)

func _lock_direction(mob: Mob) -> Vector3:
	var flat := (mob.body.position-hero.position).slide(Vector3.UP)
	return flat.normalized() if flat.length_squared()>0.0025 else facing

func upgrade_title(id: String) -> String:
	if is_shooter():
		if id in water.cores.DATA: return water.cores.DATA[id][0]
		return str(water.works.Relic.data(id)[0]) if id.begins_with("boss_") else WaterBuilds.title(id)
	return str(UPGRADE_DATA[id][0]) if UPGRADE_DATA.has(id) else id

func start_run(value: Dictionary, selected_mode: String = "shooter") -> void:
	locked_mob = null
	water.stop()
	hazards.reset()
	close_network()
	pressure_weapons.reset()
	mode = "boss_rush" if selected_mode == "boss_rush" else "shooter"
	rush.reset()
	duel.reset()
	guard.reset()
	evade.reset()
	field.reset()
	if is_instance_valid(arena_content):
		remove_child(arena_content)
		arena_content.queue_free()
	arena_content = Node3D.new()
	add_child(arena_content)
	ruptures = SludgeRupture.new()
	arena_content.add_child(ruptures)
	set_settings(value)
	mobs.clear()
	drops.clear()
	shots.clear()
	blades.clear()
	burst_available = false
	capacitor_ready = false
	stacks.clear()
	pending_mutation=""
	chosen_ids.clear()
	max_hp = 120.0
	hp = max_hp
	clock = 0.0
	kills = 0
	level = 1
	xp = 0.0
	last_med_offer = -3
	xp_next = SurvivalTide.xp_cost(level) if is_shooter() else 8.0
	combo = 0
	q_cd = 0.0
	e_cd = 0.0
	ult = 20.0
	wave = 0
	next_enemy_commit = 0.0
	boss_count = 0
	phase = 0.0
	shield = false
	invuln = 0.0
	_clear_skill()
	attack_timer = 0.0
	attack_length = 0.3
	attack_stage = 1
	attack_heavy = false
	attack_connected = false
	link_next = 0
	link_at = 1.0
	linked_start = false
	light_buffer = 0.0
	chain_timer = 0.0
	facing = _view_direction()
	atk_dir = facing
	aim_pos = Vector3.ZERO
	has_view_aim = false
	grace_time = 0.0
	tide.reset()
	hero = Cast.make_hero(accent, str(settings.get("outfit", Cast.Catalog.DEFAULT_ID)))
	arena_content.add_child(hero)
	_sync_melee_pose()
	hero.rotation.y = atan2(facing.x,facing.z)
	running = true
	if not is_shooter():
		rush.summon(self)
		return
	deck=WaterBuilds.new()
	run_seed=int(value.get("run_seed",Time.get_ticks_usec()))
	rng.seed=run_seed
	deck_rng.seed=run_seed
	spawn_serial=0
	if is_shooter() and not practice and station!=null:
		station.use_network(true)
		network=Network.new()
		network.configure(station,run_seed)
		add_child(network)
		network.stream(hero.position)
	# A normal sortie starts with the stock water pistol and no drafted cards.
	var fixture:=str(value.get("nozzle","W")) if practice else ""
	if fixture in WaterBuilds.NOZZLES: stacks[fixture+"0"]=1
	water=preload("res://water_combat.gd").new()
	water.start(self)
	drop_serial=0
	if guest(): return
	if practice:
		for offset_x in [-3,0,3]:
			var dummy:=_spawn_at(0,facing*7+facing.cross(Vector3.UP)*offset_x)
			dummy.life=999999
			dummy.hp=dummy.life
		ult=100
		return
	# Start with a visible firing lane and an open side for the first dodge.
	var opening: Array=[[21,21,22],[22,21,21],[21,22,21]][rng.randi_range(0,2)]
	var offset := [-0.48,0.12,0.68]
	for i in opening.size():
		_spawn_at(opening[i],facing.rotated(Vector3.UP,offset[i])*rng.randf_range(8.5,11.0))

func change_stage(stage:int) -> void:
	# Carry the same hero, inventory, health and clocks through the blackout.
	for drop in drops:
		xp+=float(drop.value)
	hazards.reset()
	pressure_weapons.reset()
	evade.reset()
	field.reset()
	water.works.stop()
	for child in arena_content.get_children():
		if child!=hero:
			arena_content.remove_child(child)
			child.queue_free()
	mobs.clear()
	shots.clear()
	drops.clear()
	blades.clear()
	locked_mob=null
	ruptures=SludgeRupture.new()
	arena_content.add_child(ruptures)
	water.enter_map()
	if network!=null: network.change_stage(stage,run_seed+stage*104729)
	hero.position=Vector3((coop.roster[coop.local_id()].slot-1)*1.3,0,0) if linked() else Vector3.ZERO
	if network!=null: network.stream(hero.position)
	wave=tide.chapter_at(clock)
	next_enemy_commit=clock+.8
	has_view_aim=false
	feedback.emit("chapter_swapped",1.)

func scatter_night_pack(keep:int) -> void:
	var pack:=mobs.filter(func(m:Mob): return m.hp>0 and m.kind!=4)
	pack.sort_custom(func(a:Mob,b:Mob): return hero.position.distance_squared_to(a.body.position)<hero.position.distance_squared_to(b.body.position))
	for i in range(keep,pack.size()):
		var mob:Mob=pack[i]
		mob.hp=0.
		EnemyWarning.clear(mob.body)
		mobs.erase(mob)
		var retreat:=mob.body.create_tween()
		retreat.set_parallel(true)
		retreat.tween_property(mob.body,"scale",mob.body.scale*.16,.52)
		var away:=hero.position.direction_to(mob.body.position).slide(Vector3.UP)
		retreat.tween_property(mob.body,"position",mob.body.position+away*1.85+Vector3.DOWN*.75,.52)
		retreat.chain().tween_callback(mob.body.queue_free)

func night_damage(amount:float,direction:Vector3) -> void:
	if linked() and coop.down.has(coop.local_id()): return
	if not running or tide.crossing>=0.: return
	hp=maxf(0.,hp-amount)
	water.hurt(amount,false)
	for i in 3:
		var slash:=direction.rotated(Vector3.UP,(i-1)*.82)
		_arc(hero.position+Vector3.UP*(.5+i*.39),slash,1.45,82.,Color("#ab81e3"),.27,.14)
	struck.emit(direction,.32,false)
	feedback.emit("hurt",.32)
	if hp<=0: fallen()

func snapshot() -> Dictionary:
	var boss_hp := 0.0
	var boss_max := 0.0
	for mob in mobs:
		if mob.kind == 4:
			boss_hp += maxf(mob.hp,0.0)
			boss_max += mob.life
	var out := {"mode":mode,"hp":hp,"max_hp":max_hp,"xp":xp,"xp_next":xp_next,"level":level,"kills":kills,
		"skill_id":skill_id,"skill_progress":skill_progress(),
		"dodge_cd":evade.cooldown,"dodging":evade.busy(),"perfect_dodges":evade.count,
		"field_action":field_action(),"field_progress":field_progress(),
		"time":clock,"duration":DURATION,"combo":combo,"parries":guard.count,"q_cd":q_cd,"e_cd":e_cd,"ult":ult,
		"wave":"汛段 %d/%d · %s" % [wave+1,SurvivalTide.CHAPTERS.size(),SurvivalTide.CHAPTERS[wave].name],
		"boss_hp":boss_hp,"boss_max":boss_max,"shield":shield,
		"build":stacks.duplicate(),"charged":capacitor_ready}
	out.lan=linked()
	out.downed=linked() and coop.down.has(coop.local_id())
	if is_shooter():
		out.merge(water.snapshot(),true)
		out.overtime=tide.night()
		out.stage=tide.stage
		out.map_name=SurvivalTide.MAPS[tide.stage]
		out.day_left=tide.remaining(clock)
		out.day_age=clock-tide.started_at
		out.night_age=clock-tide.night_at if tide.night() else -1.
		out.mist=tide.mist()
		out.outside=tide.night() and tide.outside
		out.night_circle=tide.radius
		out.passage=tide.crossing>=0.
		out.training=practice
		out.boss_name=tide.boss_title()
		out.district=network.district(hero.position) if network!=null else ""
		out.boss_stage=tide.crown_slot
		var contacts:=[]
		var flat:=Vector3(sin(hero.rotation.y),0,cos(hero.rotation.y))
		var right:=flat.cross(Vector3.UP)
		var offset:=tide.center-hero.position
		out.night_offset=Vector2(offset.dot(right),-offset.dot(flat))
		for m in mobs:
			if m.hp<=0: continue
			var relative:=m.body.position-hero.position
			contacts.append([Vector2(relative.dot(right),-relative.dot(flat)),m.kind,m.altitude>0.01])
		out.radar=contacts
		out.contract=water.contract.describe(self,flat,right)
		if linked():
			var allies:=[]
			for id in coop.poses:
				if id==coop.local_id() or not coop.roster.has(id): continue
				var delta:Vector3=coop.poses[id][0]-hero.position
				allies.append([Vector2(delta.dot(right),-delta.dot(flat)),coop.TINTS[coop.roster[id].slot-1],coop.down.has(id)])
			out.allies=allies
	else:
		out.merge(rush.describe(self),true)
		out.target_locked = lock_target()!=null
		out.lock_name = str(out.boss_name) if out.target_locked else ""
		out.merge(duel.describe(self),true)
		if duel.execution_target != null and duel.landed:
			out.boss_hp = 0.0
	return out

func choose_upgrade(id: String) -> void:
	if running or not chosen_ids.has(id):
		return
	chosen_ids.clear()
	if is_shooter() and id in water.cores.DATA:
		water.cores.owned.append(id)
		water.cores.pending=false
		running=true
		grace_time=.35
		_offer_if_ready()
		return
	if is_shooter() and id.begins_with("boss_"):
		water.works.relic.choose(id)
		running=true
		grace_time=.35
		_offer_if_ready()
		return
	var prior_x:=WaterBuilds.element_x(stacks) if is_shooter() else ""
	if not is_shooter() or not id.begins_with("supply_"):
		stacks[id] = _rank(id) + 1
	if is_shooter():
		water.log_event("pick",{"level":level,"id":id})
		water.grant(self, id)
		var current_x:=WaterBuilds.element_x(stacks)
		if prior_x=="" and current_x!="":
			pending_mutation=current_x+"X"
			water.suspend()
			mutation_reached.emit(pending_mutation)
			return
	if id == "vital":
		max_hp += 24.0
		hp = minf(max_hp,hp+36.0)
	if id == "patch":
		max_hp += 8.0
		hp = minf(max_hp,hp+16.0)
	if id == "repair":
		hp = minf(max_hp,hp+max_hp*0.55)
		shield = true
	running = true
	grace_time = 0.22
	_offer_if_ready()

func acknowledge_mutation() -> void:
	if pending_mutation.is_empty(): return
	pending_mutation=""
	running=true
	grace_time=.35
	_offer_if_ready()

func _offer_if_ready() -> void:
	if linked() and (guest() or coop.draft or coop.paused): return
	if is_shooter() and tide.crossing>=0.: return
	if is_shooter() and running and water.works.relic.queue>0 and not tide.final_down:
		var offers:Array=water.works.relic.hand(deck_rng)
		for c in offers: chosen_ids.append(c.id)
		running=false
		water.suspend()
		upgrades_offered.emit(offers)
		return
	if is_shooter() and running and water.cores.pending and not tide.final_down:
		var offers:Array=water.cores.hand(stacks,deck_rng)
		for c in offers: chosen_ids.append(c.id)
		running=false
		water.suspend()
		upgrades_offered.emit(offers)
		return
	if xp < xp_next or not running or skill_id == "r" or (is_shooter() and tide.final_down):
		return
	xp -= xp_next
	level += 1
	var cards: Array
	if is_shooter():
		xp_next = SurvivalTide.xp_cost(level)
		cards=_deal(false)
	else:
		xp_next = floorf(8.0 + level * 4.0 + pow(level, 1.4))
		cards = _melee_cards()
	if cards.is_empty(): return
	for card in cards:
		chosen_ids.append(card.id)
	running = false
	if is_shooter(): water.suspend()
	feedback.emit("level",0.8)
	upgrades_offered.emit(cards)

func _deal(redraw: bool, keep: String="") -> Array:
	var ids:=deck.draw(stacks,level,deck_rng,hp/max_hp,chosen_ids if redraw else [],clock,{"keep":keep,"missing_water":water.capacity-water.ammo,"capacity":water.capacity,"reload_left":water.reload_length-water.reload_elapsed if water.reload_elapsed>=0. else -1.,"pressure_room":0. if water.no_charge_until>clock else 100.-ult,"q":q_cd,"e":e_cd})
	water.log_event("offer",{"level":level,"hp":hp,"water":water.ammo,"hand":ids,"redraw":redraw,"build":stacks.keys()})
	return ids.map(func(id): return WaterBuilds.card(id,stacks))

func redraw_hand(keep: String="") -> void:
	if running or not is_shooter() or chosen_ids.is_empty() or deck.rerolls<=0 or water.works.relic.queue>0: return
	if chosen_ids[0].begins_with("core_") or chosen_ids[0].begins_with("boss_"): return
	var cards:=_deal(true,keep)
	chosen_ids.clear()
	for c in cards: chosen_ids.append(c.id)
	upgrades_offered.emit(cards)

func _melee_cards() -> Array:
	var pool: Array = []
	var table := UPGRADE_DATA
	for id: String in table:
		if id in RESERVE_UPGRADES or id in ["magnet","blast"]:
			continue
		if id == "repair":
			if hp < max_hp * 0.92 or not shield:
				pool.append(id)
		elif _rank(id) < (1 if id in UNIQUE_UPGRADES else 6):
			pool.append(id)
	if pool.size() < 3:
		if not pool.has("repair"):
			pool.append("repair")
		pool.append_array(RESERVE_UPGRADES)
	pool.shuffle()
	var cards: Array = []
	for id in pool.slice(0,3):
		var data: Array = table[id]
		cards.append({"id":id,"title":data[0],"desc":data[1],"tag":data[2]})
	return cards

func _physics_process(dt: float) -> void:
	if not running or not is_instance_valid(hero):
		return
	if not is_shooter():
		# The marker is visible on the very frame that a perfect deflect starts hitstop.
		if duel.execution_target == null and Input.is_action_just_pressed("light"):
			duel.try_execute(self)
		if guard.freeze > 0.0:
			guard.freeze = maxf(0.0,guard.freeze-dt)
			return
	if linked() and (coop.paused or coop.draft): return
	if is_shooter() and tide.crossing>=0.:
		if guest(): return
		tide.passage(self,dt)
		return
	clock += dt
	phase += dt
	wave = tide.chapter_at(clock) if is_shooter() else 0
	if network!=null:
		if linked() and coop.hosting: network.stream_team(coop.positions())
		else: network.stream(hero.position)
	if is_shooter() and not practice:
		if tide.crossing>=0.: return
		if tide.final_down:
			_end(true)
			return
	invuln = maxf(0,invuln-dt)
	grace_time = maxf(0,grace_time-dt)
	q_cd = maxf(0,q_cd-dt)
	e_cd = maxf(0,e_cd-dt)
	chain_timer = maxf(0,chain_timer-dt)
	if chain_timer <= 0:
		combo = 0
	if not is_shooter():
		duel.counter_flash=maxf(0.,duel.counter_flash-dt)
		duel.result_left = maxf(0.0,duel.result_left-dt)
		if duel.execution_target != null:
			duel.tick_execution(self,dt)
			return
	evade.tick(self,dt)
	if is_shooter():
		if not linked() or not coop.down.has(coop.local_id()): water.tick(self,dt)
		else:
			water.fx.tick(dt)
			water.viz.tick(dt)
		if tide.crossing>=0.: return
		if tide.final_down:
			_end(true)
			return
	else:
		guard.tick(self,dt)
		_advance_attack(dt)
		_tick_input(dt)
		_tick_skills(dt)
		_tick_blades(dt)
	if practice and is_shooter(): return
	if is_shooter() and not guest(): water.contract.tick(self,dt)
	if not guest(): _tick_mobs(dt)
	if not running:
		return
	if is_shooter():
		hazards.tick(self,dt)
		if running: pressure_weapons.tick(self,dt)
		if not running: return
	_tick_shots(dt)
	if not running:
		return
	_tick_drops(dt)
	if guest():
		if tide.night() and is_instance_valid(tide.border): tide.boundary(self,dt)
		return
	_tick_spawning(dt)
	_offer_if_ready()

func _end(won: bool) -> void:
	locked_mob = null
	running = false
	if is_shooter():
		water.log_event("end",{"win":won,"kills":kills,"level":level,"damage":water.damage_totals})
		water.finish()
	_clear_skill()
	link_next = 0
	link_at = 1.0
	linked_start = false
	_sync_melee_pose()
	chosen_ids.clear()
	finished.emit(won)

func parry_busy() -> bool:
	return not is_shooter() and guard.busy()

func try_parry(mob: Mob, contact_pos: Vector3) -> bool:
	return not is_shooter() and guard.contact(self,mob,contact_pos)

func attack_progress() -> float:
	if attack_timer <= 0.0:
		return 0.0
	return clampf(1.0 - attack_timer / attack_length, 0.0, 1.0)

func jump_height() -> float:
	if skill_id == "r":
		return SkillMotion.burst_height(skill_progress())
	return field.height()

func _view_direction() -> Vector3:
	var target := lock_target()
	if target != null:
		return _lock_direction(target)
	var flat := Vector3(view_forward.x, 0, view_forward.z)
	return Vector3.FORWARD if flat.length_squared() < 0.001 else flat.normalized()

func set_view_aim(forward: Vector3, world_target: Vector3) -> void:
	if forward.is_finite() and Vector2(forward.x,forward.z).length_squared() > 0.001:
		view_forward = Vector3(forward.x,0,forward.z).normalized()
	has_view_aim = world_target.is_finite()
	if has_view_aim:
		aim_pos = world_target

func _aim_direction(forward: Vector3) -> Vector3:
	var target := lock_target()
	if target != null:
		return _lock_direction(target)
	if has_view_aim:
		var towards := Vector3(aim_pos.x-hero.position.x, 0, aim_pos.z-hero.position.z)
		if towards.dot(forward) > 0.06 and towards.length_squared() > 0.01:
			return towards.normalized()
	return forward

func _tick_input(dt: float) -> void:
	if evade.busy():
		if lock_target()!=null:
			facing = _lock_direction(locked_mob)
			hero.rotation.y = lerp_angle(hero.rotation.y,atan2(facing.x,facing.z),1.0-exp(-24.0*dt))
		return
	if parry_busy():
		guard.move_guard(self,dt)
		_sync_melee_pose()
		Cast.animate_hero(hero,phase,0.0,0.0,1,false)
		return
	if not skill_id.is_empty():
		return
	if not Input.is_action_pressed("light"):
		field.suppress_light = false
	var stick := Input.get_vector("move_left","move_right","move_up","move_down")
	var forward := _view_direction()
	var walk := forward.cross(Vector3.UP)*stick.x-forward*stick.y
	facing = _aim_direction(forward)
	if not field_busy() and grace_time<=0.0 and Input.is_action_just_pressed("jump"):
		interrupt_melee()
		field.start_jump()
		feedback.emit("jump",0.48)
	if field.jump_active():
		_tick_jump(dt,walk)
		return
	if Input.is_action_just_pressed("ultimate") and cast_skill("r"):
		return
	if Input.is_action_just_pressed("skill_q") and cast_skill("q"):
		return
	if Input.is_action_just_pressed("skill_e") and cast_skill("e"):
		return
	var pace := 4.8*(1.0+0.1*_rank("speed"))
	if attack_timer>0.0:
		pace *= 0.74
	hero.position = _bound(hero.position+walk*pace*dt,LIMIT-0.5)
	var light_allowed := grace_time<=0.0 and not field.suppress_light
	light_buffer = maxf(0.0,light_buffer-dt)
	if light_allowed:
		if Input.is_action_just_pressed("light") and attack_timer>0.0:
			light_buffer = maxf(light_buffer,attack_timer+0.075)
		elif Input.is_action_pressed("light") or Input.is_action_just_pressed("light"):
			light_buffer = maxf(light_buffer,0.17)
	var progress := attack_progress()
	var can_link := progress>=Motion.LIGHT_LINK_OPEN
	var auto_light: bool = light_allowed and settings.get("auto",false) and ((can_link and link_next==0) or attack_timer<=0.0) and _auto_target(facing)
	if can_link and link_next==0 and light_allowed and (Input.is_action_pressed("light") or light_buffer>attack_timer or auto_light):
		link_next = attack_stage%4+1
		link_at = progress
	if attack_timer<=0.0:
		if link_next>0 or (light_allowed and (light_buffer>0.0 or auto_light)):
			_begin_attack(facing)
			light_buffer = 0.0
		else:
			linked_start = false
	_present_melee(dt,stick.length())

func _present_melee(dt: float, walking: float) -> void:
	var orientation := atk_dir if attack_timer>0.0 or field.id=="air_slam" else facing
	var target := lock_target()
	if target!=null:
		orientation = _lock_direction(target)
	hero.rotation.y = lerp_angle(hero.rotation.y,atan2(orientation.x,orientation.z),minf(1.0,24.0*dt))
	_sync_melee_pose()
	var t := maxf(0.001,attack_progress()) if attack_timer>0.0 else 0.0
	if field.id=="air_slam":
		Cast.animate_hero(hero,phase,0.0,field.phase(),1,true)
	else:
		Cast.animate_hero(hero,phase,walking,t,attack_stage,attack_heavy)

func _tick_jump(dt: float, walk: Vector3) -> void:
	if field.id=="jump" and not field.grounded and Input.is_action_just_pressed("light"):
		field.dive()
		atk_dir = facing
		burst_available = _rank("blast")>0
	var diving := field.id=="air_slam"
	var old := field.phase()
	var advance := dt
	if diving and not field.grounded:
		field.dive_age += dt
		if old>=Motion.APEX:
			# Late taps still show a short downswing. Resample the remaining
			# descent without lifting the model again or dealing early damage.
			var remaining := maxf(0.00001,FieldMelee.FLIGHT-field.dive_enter)
			advance = dt*minf(1.72,remaining/0.12)
	field.elapsed += advance
	if diving and lock_target()!=null:
		atk_dir = _lock_direction(locked_mob)
	var t := field.phase()
	if not field.grounded:
		var motion := walk*(1.7 if diving else 4.4)*(1.0+0.1*_rank("speed"))*dt
		if diving:
			motion += atk_dir*(Motion.jump_travel(t)-Motion.jump_travel(old))
		hero.position = _bound(hero.position+motion,LIMIT-0.5)
		if field.elapsed>=FieldMelee.FLIGHT:
			field.grounded = true
			if diving:
				_land_slam()
	if t>=1.0:
		field.id = ""
		field.elapsed = 0.0
	_present_melee(dt,0.0)

func field_busy() -> bool:
	return field.jump_active() or duel.execution_target != null

func field_action() -> String:
	return field.id

func field_progress() -> float:
	return field.phase()

func interrupt_melee() -> void:
	attack_timer = 0.0
	attack_heavy = false
	attack_connected = false
	light_buffer = 0.0
	chain_timer = 0.0
	combo = 0
	link_next = 0
	link_at = 1.0
	linked_start = false

func _sync_melee_pose() -> void:
	hero.set_meta("field_action",field_action())
	hero.set_meta("field_progress",field_progress())
	hero.set_meta("field_height",field.height())
	hero.set_meta("dive_blend",smoothstep(0.0,0.10,field.dive_age))
	hero.set_meta("link_next",link_next)
	hero.set_meta("link_at",link_at)
	hero.set_meta("linked_start",linked_start)

func _bound(pos: Vector3, radius: float) -> Vector3:
	return Vector3(pos.x,0,pos.z) if network!=null else Vector3(pos.x,0,pos.z).limit_length(radius)

const REACHES := [2.65, 2.70, 3.14, 2.90]
const HALF_ANGLES := [69.0, 63.0, 19.0, 83.0]
const LIGHT_DAMAGE := [14.0, 16.0, 19.0, 23.0]

func _auto_target(direction: Vector3) -> bool:
	var next := combo % 4
	var radius: float = REACHES[next] * (1.0+0.15*_rank("reach"))
	var min_dot := cos(deg_to_rad(minf(55.0, HALF_ANGLES[next])))
	for mob in mobs:
		var delta := mob.body.position - hero.position
		if mob.hp > 0.0 and delta.length_squared() <= radius*radius:
			if delta.length_squared() <= 0.01 or (delta.dot(_view_direction()) > 0.0 and delta.normalized().dot(direction) >= min_dot):
				return true
	return false

func _begin_attack(direction: Vector3) -> void:
	atk_dir = Vector3(direction.x,0,direction.z).normalized()
	if atk_dir.length_squared() < 0.01:
		atk_dir = _view_direction()
	attack_stage = combo % 4 + 1
	linked_start = link_next == attack_stage
	link_next = 0
	link_at = 1.0
	attack_length = Motion.LIGHT_SECONDS[attack_stage-1] * 1.31 / (1.0 + 0.08 * _rank("tempo"))
	attack_timer = attack_length
	attack_connected = false
	combo = attack_stage
	chain_timer = attack_length + 0.57
	hero.rotation.y = atan2(atk_dir.x,atk_dir.z)

func _advance_attack(dt: float) -> void:
	if attack_timer <= 0.0:
		return
	if not attack_connected and (lock_target()!=null or settings.get("first_person",false)):
		atk_dir = _aim_direction(_view_direction())
	attack_timer = maxf(0.0,attack_timer-dt)
	if not attack_connected and 1.0-attack_timer/attack_length >= float(Motion.LIGHT_HIT[attack_stage-1]):
		attack_connected = true
		_light_contact()

func _use_capacitor(point: Vector3) -> void:
	if capacitor_ready:
		capacitor_ready = false
		shield = true
		_gain_pressure(12.0)
		_arc(point,atk_dir,1.5,180,Color("#eefba0"),0.36,0.32)

var resolving_light:=false

func _light_contact() -> void:
	resolving_light=true
	var index := attack_stage-1
	var reach: float = REACHES[index] * (1.0+0.15*_rank("reach"))
	var origin := hero.position
	if attack_stage == 3:
		var end := origin + atk_dir*reach
		_line_hit(origin,end,0.67*(1.0+0.15*_rank("reach")),LIGHT_DAMAGE[index],2.65)
		_streak(origin+Vector3.UP*0.87,end+Vector3.UP*1.06,accent,0.14,0.12)
	else:
		_sector(origin,atk_dir,reach,HALF_ANGLES[index],LIGHT_DAMAGE[index],0.77+0.23*index)
		_blade_ribbon(origin, reach, true)
		if attack_stage == 4:
			_blade_ribbon(origin, reach, false)
			if _rank("blades") > 0:
				for spread in [-0.17,0.17]:
					_spawn_blade(origin,atk_dir.rotated(Vector3.UP,spread))
	resolving_light=false
	feedback.emit("light",0.30+0.065*index)

func _land_slam() -> void:
	var reach := 1.0+0.15*_rank("reach")
	var radius := 3.85*reach
	var ground := _bound(hero.position+atk_dir*0.72, LIMIT-0.04)
	_use_capacitor(ground)
	var multiplier := 1.0+0.35*_rank("crush")
	var push := 1.0+0.14*_rank("crush")
	_sector(ground,atk_dir,radius,180,48.0*multiplier,8.5*push,true)
	for sign_x in [-1.0, 1.0]:
		var tool_at: Vector3 = ground + atk_dir.cross(Vector3.UP)*sign_x*0.35
		_arc(tool_at,atk_dir,1.05,180,Color("#fff1c1"),0.10,0.18)
	_arc(ground,atk_dir,radius,180,Color("#ffba68"),0.11,0.30)
	_arc(ground,atk_dir,radius*0.64,180,accent,0.17,0.24)
	feedback.emit("heavy",1.0)

func _blade_ribbon(origin: Vector3, reach: float, primary: bool) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,_mat(accent if primary else Color("#ffe1a3")))
	var angle: float = deg_to_rad(HALF_ANGLES[attack_stage-1])
	var backwards := attack_stage == 2 or not primary
	for i in 21:
		var t := i/20.0
		var sweep := lerpf(-angle,angle,1.0-t if backwards else t)
		var direction := atk_dir.rotated(Vector3.UP,sweep)
		var rise := lerpf(1.38,0.76,t)
		if attack_stage == 1:
			rise = lerpf(1.10,0.94,t)
		elif attack_stage == 2:
			rise = lerpf(0.63,1.36,t)
		var radius := reach*(0.65+0.25*sin(PI*t))
		var point := direction*radius+Vector3.UP*rise
		mesh.surface_add_vertex(point)
		mesh.surface_add_vertex(point-direction*(0.006+0.11*sin(PI*t))+Vector3.UP*(0.035*sin(PI*t)))
	mesh.surface_end()
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = mesh
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_content.add_child(ribbon)
	ribbon.position = origin
	var tween := ribbon.create_tween()
	tween.tween_property(ribbon,"scale",Vector3(1.15,1,1.15),0.12)
	tween.tween_callback(ribbon.queue_free)

func _sector(center: Vector3, direction: Vector3, radius: float, angle: float, damage: float, force: float, heavy_strike := false) -> void:
	var threshold := cos(deg_to_rad(angle))
	for mob in mobs:
		if mob.hp <= 0:
			continue
		var offset := mob.body.position-center
		var distance := offset.length()
		if distance > radius+mob.size*0.45:
			continue
		if distance > 0.60 and angle < 179.0 and offset.normalized().dot(direction) < threshold:
			continue
		_hit(mob,damage,offset.normalized()*force,true,heavy_strike)

func _line_hit(start: Vector3, end: Vector3, width: float, damage: float, force: float, heavy_strike := false) -> void:
	var diff := end-start
	if diff.length_squared() < 0.001:
		return
	for mob in mobs:
		if mob.hp <= 0:
			continue
		var nearest := Geometry3D.get_closest_point_to_segment(mob.body.position,start,end)
		if mob.body.position.distance_to(nearest) <= width+mob.size*0.5:
			_hit(mob,damage,diff.normalized()*force,true,heavy_strike)

func _hit(mob: Mob, damage: float, impulse: Vector3, charge := true, heavy_strike := false) -> void:
	if mob.hp <= 0:
		return
	damage *= 1.0+0.20*_rank("force")+0.03*_rank("rim")
	if not is_shooter():
		if duel.execution_target != null or mob.break_left > 0.0 or rush.transition_left > 0.0:
			return
		if duel.beats==3 and resolving_light:
			damage*=duel.spend(self,mob)
		elif duel.defends(self,mob,damage):
			return
		damage *= rush.punish_scale(mob)
		mob.defense_streak = 0
		mob.body.set_meta("counter_ready", false)
		# The final point of vitality yields an execution even if posture is still low.
		var exhausted: bool = damage >= mob.hp
		mob.hp = maxf(0.001,mob.hp-damage)
		duel.add_pressure(self,mob,mob.max_posture if exhausted else clampf(0.55*damage+3.0,6.0,36.0))
	else:
		mob.hp -= damage
	mob.shove += impulse*(0.25 if not is_shooter() or mob.kind == 4 else (0.55 if mob.kind == 2 else 1.0))
	var hit_dir := impulse.normalized()
	if hit_dir.length_squared() < 0.001:
		hit_dir = hero.position.direction_to(mob.body.position)
	var at := mob.body.position + Vector3.UP * (0.30 + 0.67 * mob.size)
	impacted.emit(at,hit_dir,mob.hp <= 0,Color("#ffba68") if heavy_strike else accent,heavy_strike)
	if charge:
		_gain_pressure(0.68)
	if mob.hp <= 0:
		_finish_mob(mob,hit_dir,charge,heavy_strike)

func _finish_mob(mob: Mob, hit_dir: Vector3, charge: bool, heavy_strike: bool) -> void:
	kills += 1
	if linked() and coop.hosting: coop.death.rpc(tide.stage,mob.body.get_meta("spawn_id"),mob.body.position,mob.kind,mob.size,hit_dir)
	var boss := not is_shooter() or mob.kind == 4
	mob.body.hide()
	EnemyWarning.clear(mob.body)
	ruptures.burst(mob.body.position,float(mob.body.get_meta("size")),mob.kind,hit_dir,boss)
	feedback.emit("kill",1.0 if boss else (0.60 if mob.kind in [2,6] else 0.30))
	if not is_shooter():
		_arc(mob.body.position,Vector3.FORWARD,2.9,180,accent,0.5,0.48)
		return
	if charge:
		_gain_pressure(18.0 if mob.kind == 4 else 1.6)
	_drop(Vector3(mob.body.position.x,0,mob.body.position.z),XP_BASE[mob.kind])
	water.contract.defeated(self,mob)
	tide.boss_felled(self,mob)
	if mob.kind == 4:
		_arc(mob.body.position,Vector3.FORWARD,3,180,Color("#ffb369"),0.6,0.5)
	if heavy_strike and burst_available:
		burst_available = false
		var center := mob.body.position
		_arc(center,Vector3.FORWARD,3.0,180,Color("#ff9560"),0.45,0.32)
		_sector(center,Vector3.FORWARD,3.0,180,26.0,3.6)

func _gain_pressure(amount: float) -> void:
	if is_shooter(): return
	ult = minf(100.0,ult+amount*(1.0+0.25*_rank("charge")))

func skill_progress() -> float:
	if skill_id.is_empty():
		return 0.0
	return clampf(skill_elapsed / SkillMotion.duration(skill_id),0.0,1.0)

func _clear_skill() -> void:
	skill_id = ""
	skill_elapsed = 0.0
	skill_hit_index = 0
	if is_instance_valid(hero):
		hero.set_meta("skill_id","")
		hero.set_meta("skill_progress",0.0)

func cast_skill(id: String) -> bool:
	if is_shooter():
		return water.cast(self,id)
	if not SkillMotion.NAMES.has(id) or not running or not is_instance_valid(hero):
		return false
	if not skill_id.is_empty() or parry_busy() or field_busy() or evade.busy() or grace_time > 0.0:
		return false
	if (id=="q" and q_cd>0) or (id=="e" and e_cd>0) or (id=="r" and ult<99.99):
		return false
	skill_id = id
	skill_elapsed = 0.0
	skill_hit_index = 0
	skill_path_t = 0.0
	skill_steered = lock_target()!=null
	burst_stride = 1.0
	skill_origin = hero.position
	skill_last_contact = skill_origin
	skill_direction = _aim_direction(_view_direction())
	skill_finisher_travel = 5.8
	if id == "r":
		_aim_finisher()
	skill_side_sign = -1.0 if id=="e" and Input.get_axis("move_left","move_right") < -0.1 else 1.0
	skill_side = skill_direction.cross(Vector3.UP) * skill_side_sign
	facing = skill_direction
	atk_dir = skill_direction
	hero.rotation.y = atan2(skill_direction.x,skill_direction.z)
	attack_timer = 0.0
	attack_connected = false
	attack_heavy = false
	light_buffer = 0.0
	link_next = 0
	link_at = 1.0
	linked_start = false
	chain_timer = 0.0
	combo = 0
	burst_available = false
	_sync_melee_pose()
	if id == "r":
		ult = 0.0
	else:
		if id == "q":
			q_cd = SkillMotion.COOLDOWN
		else:
			e_cd = SkillMotion.COOLDOWN
		if _rank("capacitor") > 0:
			capacitor_ready = true
	_sync_skill_pose(0.0)
	feedback.emit("ult" if id=="r" else id,0.75 if id!="r" else 1.0)
	return true

func _aim_finisher() -> void:
	var locked := lock_target()
	if locked!=null:
		skill_direction = _lock_direction(locked)
		skill_finisher_travel = clampf(hero.position.distance_to(locked.body.position)-1.45,0.0,5.8)
		return
	var best := INF
	var target: Mob = null
	for mob in mobs:
		if mob.hp <= 0:
			continue
		var delta := mob.body.position-skill_origin
		var distance := delta.length()
		if distance < 0.12 or distance > 7.5 or delta.normalized().dot(skill_direction) < 0.87:
			continue
		var score := delta.cross(skill_direction).length()*1.7 + distance*0.20
		if score < best:
			best = score
			target = mob
	if target:
		var delta := target.body.position-skill_origin
		skill_direction = delta.normalized()
		skill_finisher_travel = clampf(delta.length()-1.45,0.0,5.8)

func _move_skill_to(t: float) -> void:
	var target := lock_target()
	skill_steered = skill_steered or target != null
	var offset := SkillMotion.displacement(skill_id,t,skill_finisher_travel)
	if skill_steered:
		# Integrate the authored root motion on the live bearing. Rotating the
		# whole path around the cast origin would teleport a fighter mid-dash.
		var previous := SkillMotion.displacement(skill_id,skill_path_t,skill_finisher_travel)
		var advance := offset.x-previous.x
		if target != null:
			skill_direction = _lock_direction(target)
			skill_side = skill_direction.cross(Vector3.UP)*skill_side_sign
		if skill_id == "r":
			var full := SkillMotion.displacement(skill_id,t,5.8).x
			var old := SkillMotion.displacement(skill_id,skill_path_t,5.8).x
			if target != null:
				var gap := hero.position.distance_to(target.body.position)-1.45
				burst_stride = clampf(gap/maxf(5.8-old,0.001),0.0,1.0)
			advance = (full-old)*burst_stride
		elif target!=null:
			advance = minf(advance,maxf(0.0,hero.position.distance_to(target.body.position)-1.05))
		var step := skill_direction*advance + skill_side*(offset.y-previous.y)
		hero.position = _bound(hero.position+step,LIMIT-0.5)
		if target != null:
			skill_direction = _lock_direction(target)
			skill_side = skill_direction.cross(Vector3.UP)*skill_side_sign
		facing = skill_direction
		atk_dir = skill_direction
	else:
		hero.position = _bound(skill_origin+skill_direction*offset.x+skill_side*offset.y,LIMIT-0.5)
	skill_path_t = t
	hero.rotation.y = atan2(skill_direction.x,skill_direction.z)

func _sync_skill_pose(t: float) -> void:
	hero.set_meta("skill_id",skill_id)
	hero.set_meta("skill_progress",t)
	hero.set_meta("skill_side_sign",skill_side_sign)
	Cast.animate_hero(hero,phase,0.0,0.0,1,false)

func _tick_skills(dt: float) -> void:
	if skill_id.is_empty():
		return
	var seconds := SkillMotion.duration(skill_id)
	skill_elapsed = minf(seconds, skill_elapsed+dt)
	var p := skill_progress()
	var beats := SkillMotion.contacts(skill_id)
	# Resolve crossed contacts at their exact positions, even if one tick covers multiple beats.
	while skill_hit_index < beats.size() and float(beats[skill_hit_index]) <= p:
		_move_skill_to(float(beats[skill_hit_index]))
		if skill_id == "r" and skill_hit_index == 3:
			_sync_skill_pose(float(beats[skill_hit_index]))
		SkillStrikes.contact(self,skill_hit_index)
		if skill_id.is_empty(): return
		if skill_id=="r" and skill_hit_index==3:
			feedback.emit("heavy",1.0)
		else:
			feedback.emit("light",0.36 if skill_id=="q" else 0.52)
		skill_hit_index += 1
	_move_skill_to(p)
	_sync_skill_pose(p)
	if skill_elapsed >= seconds:
		_clear_skill()

func skill_evades() -> bool:
	var p := skill_progress()
	return skill_id=="r" or (skill_id=="q" and p>=0.13 and p<=0.73) or (skill_id=="e" and p>=0.1 and p<=0.39)

func _take_damage(amount: float, pierce_dodge: bool = false, toward_source := Vector3.ZERO, source=null) -> void:
	if linked() and coop.down.has(coop.local_id()): return
	if (is_shooter() and (tide.crossing>=0. or tide.final_down)) or duel.execution_target != null or invuln > 0 or grace_time > 0 or not running or skill_evades() or (evade.invincible() and not pierce_dodge):
		return
	invuln = 1.05 if is_shooter() else .72
	var absorbed := shield
	if is_shooter():
		if water.guard_buffer>0 and water.guard_end>clock:
			var blocked:=minf(water.guard_buffer,amount)
			water.guard_buffer-=blocked
			amount-=blocked
			absorbed=blocked>0 or shield
		if shield: amount=maxf(0,amount-20)
		shield=false
		hp=maxf(0,hp-amount)
		water.hurt(amount,absorbed)
		var event:Dictionary=water.injury_details(toward_source,source)
		event.merge({"hp":hp,"amount":amount,"shield":absorbed})
		water.log_event("hurt",event)
	elif shield:
		shield = false
		_arc(hero.position,Vector3.FORWARD,1.4,180,accent,0.8,0.4)
	else:
		hp = maxf(0,hp-amount)
		if not is_shooter():
			duel.beats=maxi(0,duel.beats-1) if _rank("counter_shell")>0 else 0
			guard.strain(self,amount*.54,hero.position+Vector3.UP*1.1,toward_source.normalized())
	var strength := clampf(0.28 + amount / max_hp * 2.8, 0.28, 1.0)
	struck.emit(toward_source, strength, absorbed)
	feedback.emit("shield_hit" if absorbed else "hurt", strength)
	if hp <= 0:
		fallen()

func _tick_spawning(dt: float) -> void:
	if not is_shooter():
		rush.tick(self,dt)
		return
	tide.tick(self,dt)

func _spawn_at(breed: int, pos: Vector3) -> Mob:
	var mob := Mob.new()
	var spec:Array=Fauna.SPEC.get(breed,[])
	var kind:=int(spec[0]) if not spec.is_empty() else breed
	mob.breed=breed
	mob.kind = kind
	mob.phase = rng.randf_range(0,TAU)
	mob.speed = SPEED_BASE[kind] * rng.randf_range(0.94,1.06) * (1.0+minf(1.0,clock/DURATION)*0.20)
	mob.size = BODY_SIZE[kind]
	mob.timer = rng.randf_range(0.7,1.8)
	mob.body = Cast.make_enemy(int(spec[1]),Fauna.COATS.get(breed,Color.TRANSPARENT)) if not spec.is_empty() else Cast.make_enemy(kind)
	if is_shooter():
		mob.life = SurvivalTide.spawn_health(kind,(tide.stage*240.+minf(240.,clock-tide.started_at))/DURATION)
		if not spec.is_empty():
			mob.life*=float(spec[3])
			mob.speed*=float(spec[4])
			mob.altitude=float(spec[5])
			Fauna.decorate(mob,breed)
		mob.body.set_meta("solo_life",mob.life)
		if linked(): mob.life*=coop.factor(kind==4)
		mob.hp = mob.life
		mob.size = SurvivalTarget.fit(mob.body,kind,.88 if mob.altitude>0 else 1.0)
		spawn_serial+=1
		mob.body.set_meta("spawn_id",spawn_serial)
		var spot:=Marker3D.new()
		spot.name="WeakPoint"
		var skin:=mob.body.get_meta("skin_mesh") as Node3D
		skin.add_child(spot)
		spot.position=Vector3(0,.58,.52)
		mob.body.set_meta("weak_spot",spot)
	for visual: VisualInstance3D in mob.body.find_children("*","VisualInstance3D",true,false):
		visual.layers = 8
	arena_content.add_child(mob.body)
	mob.body.position = network.clearance(pos,mob.size*.72) if network!=null else _bound(pos,LIMIT-mob.size*0.5)
	Fauna.fly(mob,clock)
	mobs.append(mob)
	return mob

func _tick_mobs(dt: float) -> void:
	var grid := {}
	for mob in mobs:
		if mob.hp > 0:
			var p := mob.body.position
			var cell := Vector2i(floori(p.x/4.2),floori(p.z/4.2))
			if not grid.has(cell):
				grid[cell] = []
			grid[cell].append(mob)
	for i in range(mobs.size()-1,-1,-1):
		var mob := mobs[i]
		if mob.hp <= 0:
			mob.body.queue_free()
			mobs.remove_at(i)
			if not is_shooter(): rush.cleared_boss(self)
			continue
		if is_shooter():
			mix.tick(self,mob)
			if mob.hp<=0.: continue
		var previous:=mob.body.position
		var prey:Vector3=coop.nearest(mob.body.position) if linked() else hero.position
		var delta := prey-mob.body.position
		if is_shooter(): delta.y=0
		var distance := delta.length()
		if network!=null and distance>54 and mob!=water.contract.target and not (tide.night() and mob==tide.active_crown):
			EnemyWarning.clear(mob.body)
			if mob.kind!=4:
				mob.body.queue_free()
				mobs.remove_at(i)
				continue
			mob.move={}
			mob.shove=Vector3.ZERO
			mob.body.position=network.clearance(hero.position+_view_direction().rotated(Vector3.UP,1.1 if mob.pattern%2 else -1.1)*34.,mob.size)
			mob.timer=2.0
			Fauna.fly(mob,clock)
			continue
		var direction := delta / maxf(distance,0.001)
		if is_shooter() and mob==tide.active_crown and tide.night():
			var flat:=Vector3(mob.body.position.x,0,mob.body.position.z)
			if flat.distance_to(tide.center)>tide.radius-2. and mob.move.is_empty():
				var inward:=flat.move_toward(tide.center,dt*4.2)
				var safe:=walk_step(flat,inward,.72)
				mob.body.position.x=safe.x
				mob.body.position.z=safe.z
		if network!=null and clock>=mob.nav_update and mob.move.is_empty():
			mob.nav_update=clock+.24+mob.phase*.025
			var enemy_eye:=mob.body.position+Vector3.UP*1.1
			mob.occluded=not water.solid(enemy_eye,prey+Vector3.UP*1.1).is_empty()
			if mob.occluded: mob.detour=network.detour(mob.body.position,prey)
		mob.timer -= dt
		if not is_shooter() and (duel.tick_opponent(self,mob,dt) or rush.observe(self,mob,dt)):
			continue
		if mob.stun > 0.0:
			mob.stun = maxf(0.0,mob.stun-dt)
			if mob.stun > 0.0:
				EnemyVisual.pose(mob.body,{},0.0,0,mob.stun)
			else:
				EnemyVisual.neutral(mob.body)
		elif not mob.move.is_empty():
			if is_shooter() and _view_direction().dot(hero.position.direction_to(mob.body.position))>.55:
				mob.body.set_meta("seen_windup",float(mob.body.get_meta("seen_windup",0.0))+dt)
			_advance_enemy(mob,dt)
			if not running:
				return
		elif _wants_attack(mob,distance):
			_begin_enemy_attack(mob)
		else:
			var velocity := EnemyMoves.approach(mob.kind,distance,phase+mob.phase,direction,mob.timer>0.0) if is_shooter() else rush.approach(mob,direction,distance)
			if network!=null and mob.occluded: velocity=mob.detour
			mob.body.position += (velocity*mob.speed+_separate(mob,grid))*dt*(water.slow(mob) if is_shooter() else 1.0)
			mob.body.rotation.y = lerp_angle(mob.body.rotation.y,atan2(direction.x,direction.z),minf(1.0,7.0*dt))
			mob.anim_clock -= dt
			if mob.anim_clock <= 0.0:
				mob.anim_clock = 0.05 if distance < 10.0 else 0.105
				Cast.animate_enemy(mob.body,phase+mob.phase,velocity.length())
		# Committed dashes preserve their marked landing point. A stagger releases their movement.
		if mob.move.is_empty():
			mob.body.position += mob.shove*dt
			if is_shooter():
				var away := mob.body.position-hero.position
				var clearance := mob.size*0.87+0.23
				if away.length_squared()<clearance*clearance:
					if away.length_squared()<0.00001: away=-mob.attack_dir
					mob.body.position=mob.body.position.move_toward(hero.position+away.normalized()*clearance,4.2*dt)
		mob.shove = mob.shove.move_toward(Vector3.ZERO,20.0*dt)
		if network!=null:
			var wanted:=mob.body.position
			var moved:=network.slide(previous,wanted,minf(1.12,mob.size*.53))
			if moved.is_equal_approx(previous) and wanted.distance_squared_to(previous)>.00001 and mob.move.is_empty():
				var tangent:=Vector3(-direction.z,0,direction.x)*(1 if int(mob.body.get_meta("spawn_id"))%2 else -1)
				moved=network.slide(previous,previous+tangent*mob.speed*dt,.57)
			mob.body.position=moved
		mob.body.position = _bound(mob.body.position,LIMIT-mob.size*0.48)
		if mob.altitude>0.0: Fauna.fly(mob,clock)
		if clock<mob.vortex_until:
			var angle:float=clock*1.65+mob.phase
			var orbit:=Vector3(cos(angle),0,sin(angle))*(2.9+.45*sin(mob.phase))
			var feet:=Vector3(mob.body.position.x,0,mob.body.position.z)
			var dest:=feet.move_toward(mob.vortex_center+orbit,dt*(2.2 if mob.kind==4 else 10.5))
			var safe:=walk_step(feet,dest,.58)
			mob.body.position.x=safe.x
			mob.body.position.z=safe.z
			mob.lift=move_toward(mob.lift,1.05 if mob.kind==4 else 3.15+.76*sin(angle+mob.phase),dt*8.)
		else: mob.lift=move_toward(mob.lift,0.,dt*3.3)
		mob.body.position.y+=mob.lift

func _separate(mob: Mob, grid: Dictionary) -> Vector3:
	var p := mob.body.position
	var cell := Vector2i(floori(p.x/4.2),floori(p.z/4.2))
	var steer := Vector3.ZERO
	for x in range(-1,2):
		for z in range(-1,2):
			var near: Array = grid.get(cell+Vector2i(x,z),[])
			for other: Mob in near:
				if other == mob or other.hp <= 0.0:
					continue
				var diff := p-other.body.position
				var space := (mob.size+other.size)*0.88
				var sq := diff.length_squared()
				if sq > 0.0001 and sq < space*space:
					var distance := sqrt(sq)
					steer += diff * (space-distance)/distance
	return steer.limit_length(1.3)*6.5

func _wants_attack(mob: Mob, distance: float) -> bool:
	if not is_shooter():
		return rush.ready(mob,distance)
	if mob.occluded or mob.timer > 0.0 or distance > (float(Fauna.SPEC[mob.breed][6]) if Fauna.SPEC.has(mob.breed) else float(EnemyMoves.START_RANGE[mob.kind])):
		return false
	if mob.kind == 4:
		return true
	if clock < next_enemy_commit:
		return false
	var busy := 0
	for other in mobs:
		if other.hp > 0.0 and not other.move.is_empty():
			busy += 1
	var slots:=2 if wave<2 else 3
	if hp<max_hp*.35 or tide.active_crown!=null: slots=2
	# A lingering wave or a volley already in flight still needs a dodge lane.
	var live_pressure:=mini(2,hazards.waves.size()+hazards.jets.size()+int(shots.size()>=3))
	return busy+live_pressure<slots+(coop.roster.size()-1 if linked() else 0)

func _begin_enemy_attack(mob: Mob) -> void:
	mob.body.set_meta("seen_windup",0.0)
	mob.origin = mob.body.position
	if is_shooter(): mob.origin.y=0
	mob.target = coop.nearest(mob.body.position) if linked() else hero.position
	var distance := mob.origin.distance_to(mob.target)
	mob.attack_dir = mob.origin.direction_to(mob.target) if distance > 0.002 else Vector3.FORWARD
	if is_shooter():
		var enraged:=mob.hp<mob.life*.5
		if mob.breed in Fauna.BOSSES and enraged and not mob.body.has_meta("second_wind"):
			mob.body.set_meta("second_wind",true)
			mob.pattern=0
			water.viz.nova(water.center(mob),4.,Color("#ff794b"))
			hazard_sounded.emit("seismic_windup",mob.body.position)
		mob.move = Fauna.select(mob.breed,mob.pattern,enraged) if Fauna.SPEC.has(mob.breed) else EnemyMoves.choose(mob.kind,mob.pattern,distance,enraged,wave)
		if mob==water.contract.target and mob.pattern%3==0:
			var tech:String=["spill","vespers","caldera"][tide.stage]
			var item:Array=Fauna.MOVES[tech]
			mob.move={"name":item[0],"style":item[1],"wait":item[2],"rest":item[3],"beats":item[4],"tech":item[5],"duration":1.30}
	else:
		mob.move = rush.commit(distance)
	mob.pattern += 1
	mob.beat_index = 0
	mob.attack_elapsed = 0.0
	if not is_shooter():
		rush.lock_step(self,mob)
		_show_enemy_beat(mob)
		EnemyVisual.pose(mob.body,mob.move,0.0,0,0.0)
		return
	mob.landing = mob.origin
	if (mob.kind==5 or (mob.kind==4 and mob.move.style=="royal")):
		var contact_distance := 1.58 if mob.kind==5 else 2.30
		mob.landing += mob.attack_dir*maxf(0.0,distance-contact_distance)
	match String(mob.move.style):
		"dash","bore":
			mob.landing += mob.attack_dir*maxf(0.0,distance-0.72)
		"vault":
			mob.landing = mob.target
		"lunge":
			mob.landing += mob.attack_dir*clampf(distance-0.65,0.0,1.10)
	if is_shooter() and mob.move.style in ["dash","bore","vault","lunge","royal","cut","hook"]:
		var space := minf(distance,mob.size*0.81+0.20)
		if mob.landing.distance_to(mob.target)<space:
			mob.landing=mob.target-mob.attack_dir*space
	mob.landing = _bound(mob.landing,LIMIT-mob.size*0.48)
	mob.body.rotation.y = atan2(mob.attack_dir.x,mob.attack_dir.z)
	next_enemy_commit = clock + (.90 if hp<max_hp*.35 else (.67 if wave<2 else .48))
	_show_enemy_beat(mob)
	EnemyVisual.pose(mob.body,mob.move,0.0,0,0.0)

func _body_reach(mob: Mob, beat: Array) -> float:
	var reach := float(beat[EnemyMoves.REACH])
	if is_shooter() and beat[EnemyMoves.FORM] in [EnemyMoves.Form.CONE,EnemyMoves.Form.LANE,EnemyMoves.Form.RING,EnemyMoves.Form.GEYSER]:
		reach+=maxf(0.0,mob.size-BODY_SIZE[mob.kind])*0.75
	return reach

func _show_enemy_beat(mob: Mob) -> void:
	var beat: Array = mob.move.beats[mob.beat_index]
	var form := int(beat[EnemyMoves.FORM])
	var center := mob.origin if form == EnemyMoves.Form.LANE else mob.landing
	var travel := mob.origin.distance_to(mob.landing)
	if form == EnemyMoves.Form.BOLT or form == EnemyMoves.Form.FAN:
		travel = mob.origin.distance_to(mob.target)
	mob.tell = float(beat[EnemyMoves.AT])-mob.attack_elapsed
	if is_shooter():
		if mob.beat_index==0:
			if form==EnemyMoves.Form.STREAM:
				hazard_sounded.emit("sludge_inhale",SurvivalTarget.mouth(mob.body))
			elif form==EnemyMoves.Form.SHOCKWAVE:
				hazard_sounded.emit("seismic_windup",mob.body.global_position)
		beat=beat.duplicate()
		beat[EnemyMoves.REACH]=_body_reach(mob,beat)
	EnemyWarning.show(mob.body,arena_content,center,mob.attack_dir,beat,travel)
	if linked() and coop.hosting: coop.hostile.rpc(tide.stage,coop.world.beat_data(mob),false)

func _advance_enemy(mob: Mob, dt: float) -> void:
	var beats: Array = mob.move.beats
	mob.attack_elapsed += dt
	var first := float(beats[0][EnemyMoves.AT])
	if is_shooter() and beats[0][EnemyMoves.FORM]==EnemyMoves.Form.STREAM and mob.attack_elapsed<first:
		var sweep := float(beats[0][EnemyMoves.WIDTH])
		mob.body.rotation.y=atan2(mob.attack_dir.x,mob.attack_dir.z)-sweep*smoothstep(0.12,0.74,mob.attack_elapsed/first)
	if is_shooter():
		var start := 0.30 if mob.move.style == "vault" else 0.63
		var travel := smoothstep(start,1.0,clampf(mob.attack_elapsed/first,0.0,1.0))
		mob.body.position = mob.origin.lerp(mob.landing,travel)
		if mob.altitude>0: Fauna.fly(mob,clock)
	else:
		rush.advance_step(self,mob)
	while mob.beat_index < beats.size() and mob.attack_elapsed+0.00001 >= float(beats[mob.beat_index][EnemyMoves.AT]):
		var beat: Array = beats[mob.beat_index]
		EnemyWarning.clear(mob.body)
		EnemyVisual.set_red(mob.body,false)
		if linked() and coop.hosting: coop.hostile.rpc(tide.stage,coop.world.beat_data(mob),true)
		var parried := _enemy_contact(mob,beat)
		if not running or mob.move.is_empty(): return
		mob.beat_index += 1
		if is_shooter() and mob.beat_index < beats.size():
			_show_enemy_beat(mob)
		if parried: return
	if mob.attack_elapsed >= float(beats[-1][EnemyMoves.AT])+float(mob.move.rest):
		if mob.altitude>0 and mob.move.style=="vault": mob.takeoff_at=clock+1.25
		mob.timer = float(mob.move.wait)
		mob.move = {}
		mob.tell = 0.0
		EnemyVisual.neutral(mob.body)
		return
	mob.tell = maxf(0.0,float(beats[mini(mob.beat_index,beats.size()-1)][EnemyMoves.AT])-mob.attack_elapsed)
	EnemyVisual.pose(mob.body,mob.move,mob.attack_elapsed,mob.beat_index,0.0)

func _enemy_reaches(mob: Mob, beat: Array) -> bool:
	return _enemy_reaches_at(mob,beat,hero.position,jump_height())

func _enemy_reaches_at(mob: Mob, beat: Array, at: Vector3, height: float) -> bool:
	var shape := int(beat[EnemyMoves.FORM])
	var radius := _body_reach(mob,beat)
	var width := float(beat[EnemyMoves.WIDTH])
	if shape in [EnemyMoves.Form.RING,EnemyMoves.Form.GEYSER]:
		return height < 0.53 and at.distance_to(mob.landing) <= radius
	if height > (1.02 if mob.kind == 4 else 0.83):
		return false
	if shape == EnemyMoves.Form.LANE:
		var from_start := at-mob.origin
		var along := from_start.dot(mob.attack_dir)
		var side := absf(from_start.dot(Vector3(-mob.attack_dir.z,0,mob.attack_dir.x)))
		return along >= -0.03 and along <= mob.origin.distance_to(mob.landing)+radius and side <= width
	var offset := at-mob.landing
	if shape != EnemyMoves.Form.CONE or offset.length_squared() > radius*radius:
		return false
	if offset.length_squared()>=0.12 and mob.attack_dir.dot(offset.normalized())<cos(deg_to_rad(width)):
		return false
	if not is_shooter() and beat[EnemyMoves.GUARD]==EnemyMoves.Guard.RED:
		return EnemyVisual.Bind.safe_distance(mob.body,mob.landing,at,mob.beat_index)
	return true

func parry_threat() -> Dictionary:
	if is_shooter(): return {}
	var result := {}
	var soonest := EnemyMoves.RED_WINDOW+0.00001
	var nearest := INF
	for mob in mobs:
		if mob.hp<=0.0 or mob.move.is_empty() or mob.beat_index>=mob.move.beats.size():
			continue
		var beat: Array = mob.move.beats[mob.beat_index]
		if beat[EnemyMoves.GUARD] != EnemyMoves.Guard.RED or EnemyVisual.Blade.grip(mob.body,mob.beat_index)==null:
			continue
		var remaining := float(beat[EnemyMoves.AT])-mob.attack_elapsed
		if remaining<=0.0 or remaining>EnemyMoves.RED_WINDOW or remaining>soonest or not _enemy_reaches(mob,beat):
			continue
		var distance := hero.position.distance_squared_to(mob.body.position)
		if is_equal_approx(remaining,soonest) and distance >= nearest:
			continue
		soonest = remaining
		nearest = distance
		result = {"mob":mob,"name":mob.move.name,"kind":mob.kind,"remaining":remaining,"window":EnemyMoves.RED_WINDOW,"position":mob.body.position,"direction":hero.position.direction_to(mob.body.position)}
	return result

func stagger(mob: Mob, seconds: float) -> void:
	if mob == null or not is_instance_valid(mob.body):
		return
	mob.move = {}
	mob.tell = 0.0
	mob.beat_index = 0
	if guest(): coop.control("stun",mob,Vector3.ZERO,seconds)
	mob.stun = maxf(mob.stun,seconds)
	mob.timer = maxf(mob.timer,seconds+0.22)
	EnemyWarning.clear(mob.body)
	EnemyVisual.neutral(mob.body)
	EnemyVisual.pose(mob.body,{},0.0,0,mob.stun)

func _enemy_contact(mob: Mob, beat: Array) -> bool:
	var shape := int(beat[EnemyMoves.FORM])
	var power := float(beat[EnemyMoves.POWER])
	var damage: float = DAMAGE_BASE[mob.kind]*(1.0+minf(1.0,clock/DURATION)*0.28)*power
	if is_shooter(): damage*=1.+.13*tide.stage+(.17 if mob.breed==Fauna.HEART else 0.)
	if is_shooter() and pressure_weapons.launch(self,mob,beat,damage): return false
	if not is_shooter():
		damage = float(BossDuels.ROSTER[rush.index].power) * power
		EnemyVisual.pose(mob.body,mob.move,float(beat[EnemyMoves.AT]),mob.beat_index,0.0)
	var dir := mob.attack_dir
	var p := mob.body.position
	if is_shooter() and shape in [EnemyMoves.Form.STREAM,EnemyMoves.Form.SHOCKWAVE]:
		hazards.release(self,mob,beat,damage)
		return false
	if shape in [EnemyMoves.Form.BOLT,EnemyMoves.Form.FAN]:
		var mouth := SurvivalTarget.mouth(mob.body) if is_shooter() else p+Vector3.UP*0.65
		var aimed := mouth.direction_to(mob.target+Vector3.UP*1.08)
		p=mouth
		dir=aimed
	if shape == EnemyMoves.Form.BOLT:
		_spawn_shot(p,dir,float(beat[EnemyMoves.REACH]),damage,mob)
		return false
	if shape == EnemyMoves.Form.FAN:
		for step in [-1.0,0.0,1.0]:
			_spawn_shot(p,dir.rotated(Vector3.UP,float(beat[EnemyMoves.WIDTH])*step),float(beat[EnemyMoves.REACH]),damage,mob)
		return false
	if network!=null and not water.solid(mob.body.position+Vector3.UP,hero.position+Vector3.UP).is_empty(): return false
	var connects := _enemy_reaches(mob,beat)
	var blue := not is_shooter() and int(beat[EnemyMoves.GUARD])==EnemyMoves.Guard.EVADE
	var perfect := false
	if (is_shooter() or blue) and evade.perfect_open() and (connects or _enemy_reaches_at(mob,beat,evade.origin,0.0)):
		evade.perfect(self,blue)
		perfect = evade.rewarded
		if blue and perfect:
			rush.defended(mob)
			duel.add_pressure(self,mob,8.0)
	if not is_shooter() and connects and beat[EnemyMoves.GUARD]!=EnemyMoves.Guard.EVADE and try_parry(mob,p):
		if guard.last_perfect and not mob.move.is_empty() and beat[EnemyMoves.GUARD]==EnemyMoves.Guard.RED: rush.defended(mob)
		return true
	var ring := shape in [EnemyMoves.Form.RING,EnemyMoves.Form.GEYSER]
	var color := EnemyWarning.VIOLET if ring else EnemyWarning.AMBER
	if not is_shooter():
		if blue: color=EnemyWarning.AZURE
		elif beat[EnemyMoves.GUARD]==EnemyMoves.Guard.RED: color=EnemyWarning.CRIMSON
	if shape == EnemyMoves.Form.LANE:
		_streak(mob.origin+Vector3.UP*0.26,mob.landing+dir*float(beat[EnemyMoves.REACH])+Vector3.UP*0.26,color,float(beat[EnemyMoves.WIDTH])*0.6,0.12)
	else:
		_arc(mob.landing,dir,_body_reach(mob,beat),180.0 if ring else float(beat[EnemyMoves.WIDTH]),color,0.22,0.17)
	if connects and not perfect:
		if is_shooter() or not guard.absorb(self,mob,beat,damage):
			_take_damage(damage,blue,mob.body.position-hero.position,mob)
	if shape == EnemyMoves.Form.GEYSER:
		for i in 8:
			_spawn_shot(mob.landing+Vector3.UP*0.65,dir.rotated(Vector3.UP,TAU*i/8.0),4.3,damage*0.45)
	return false

func _spawn_shot(pos: Vector3, direction: Vector3, speed: float, damage: float, source=null) -> void:
	if shots.size() >= 50:
		return
	if not shot_mesh:
		shot_mesh = SphereMesh.new()
		shot_mesh.radius = 0.21
		shot_mesh.height = 0.42
		shot_mesh.radial_segments = 8
		shot_mesh.rings = 4
		shot_mesh.material = _mat(Color("#dced65"))
	var body := MeshInstance3D.new()
	body.mesh = shot_mesh
	if is_shooter() and tide.stage>0:
		body.material_override=_mat(Color("#dcb3ff") if tide.stage==1 else Color("#ff963b"))
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_content.add_child(body)
	body.position = pos
	shots.append({"owner":source,"body":body,"velocity":direction*speed,"life":3.6,"damage":damage})

func _shot_passes(start: Vector3, end: Vector3, point: Vector3, height: float) -> bool:
	if maxf(start.y,end.y)+0.15 < height or minf(start.y,end.y)-0.15 > height+2.20:
		return false
	var a := Vector2(start.x,start.z)
	var b := Vector2(end.x,end.z)
	var target := Vector2(point.x,point.z)
	var nearest := a if a.is_equal_approx(b) else Geometry2D.get_closest_point_to_segment(target,a,b)
	return target.distance_squared_to(nearest)<0.58

func _tick_shots(dt: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var shot := shots[i]
		var body: Node3D = shot.body
		if shot.get("intercepted",false):
			body.queue_free()
			shots.remove_at(i)
			continue
		var previous := body.position
		body.position += (shot.velocity as Vector3)*dt
		shot.life -= dt
		var obstruction:Dictionary=water.solid(previous,body.position) if network!=null else {}
		if not obstruction.is_empty(): body.position=obstruction.position
		var hit := _shot_passes(previous,body.position,hero.position,jump_height())
		if evade.perfect_open() and (hit or _shot_passes(previous,body.position,evade.origin,0.0)):
			evade.perfect(self)
		if hit and not shot.get("intercepted",false):
			_take_damage(float(shot.damage),false,-Vector3(shot.velocity),shot.get("owner"))
		if hit or float(shot.life) <= 0 or body.position.y<0.08 or not obstruction.is_empty() or body.position.distance_squared_to(hero.position)>2500:
			body.queue_free()
			shots.remove_at(i)
		if not running:
			return

func _drop(pos: Vector3, value: float) -> void:
	if drops.size() >= 70 and not guest():
		var best_index := -1
		var best_dist := INF
		for i in drops.size():
			var at: Node3D = drops[i].body
			if is_shooter() and not water.accessible(pos,Vector3(at.position.x,drops[i].floor_y,at.position.z)): continue
			var dist := pos.distance_squared_to(at.position)
			if dist < best_dist:
				best_dist = dist
				best_index = i
		if best_index>=0:
			drops[best_index].value += value
			return
	if not drop_mesh:
		drop_mesh = SphereMesh.new()
		drop_mesh.radius = 0.16
		drop_mesh.height = 0.40
		drop_mesh.radial_segments = 4
		drop_mesh.rings = 1
		drop_mesh.material = _mat(Color("#71ffcd"))
	var body := MeshInstance3D.new()
	body.mesh = drop_mesh
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_content.add_child(body)
	body.position = pos+Vector3.UP*0.42
	if value >= 6:
		body.scale = Vector3.ONE*1.45
	drop_serial+=1
	drops.append({"uid":drop_serial,"body":body,"value":value,"phase":rng.randf_range(0,TAU),"magnet":false,"floor_y":pos.y})

func _tick_drops(dt: float) -> void:
	if linked() and coop.down.has(coop.local_id()): return
	var radius := (5.2 if stacks.has("G0") else 3.8) if is_shooter() else 3.8 + 1.8*_rank("magnet")
	var aim := hero.position+Vector3.UP*0.55
	var before := xp
	for i in range(drops.size()-1,-1,-1):
		var drop := drops[i]
		var body: Node3D = drop.body
		if not guest() and network!=null and body.position.distance_squared_to(coop.nearest(body.position) if linked() else aim)>78*78:
			body.queue_free()
			drops.remove_at(i)
			continue
		var distance := body.position.distance_squared_to(aim)
		if distance <= radius*radius and (not is_shooter() or water.accessible(hero.position,Vector3(body.position.x,drop.floor_y,body.position.z))):
			drop.magnet = true
		if drop.magnet:
			body.position = body.position.move_toward(aim,dt*12.8)
		else:
			body.position.y = drop.floor_y + 0.43 + 0.08*sin(phase*4.0+float(drop.phase))
			body.rotation.y += dt*1.9
		if body.position.distance_squared_to(aim) < 0.56 and (not is_shooter() or water.accessible(hero.position,Vector3(body.position.x,drop.floor_y,body.position.z))):
			if guest():
				coop.collect.rpc_id(1,tide.stage,drop.uid)
				body.queue_free()
				drops.remove_at(i)
				continue
			if is_shooter(): water.pickup(int(drop.value))
			xp += float(drop.value)*(1.0 if is_shooter() else 1.0+0.10*_rank("magnet"))
			body.queue_free()
			drops.remove_at(i)
	if xp > before:
		feedback.emit("xp_pickup", clampf(xp / xp_next, 0.0, 1.0))

func _mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if material_cache.has(key):
		return material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	material_cache[key] = mat
	return mat

func _arc(center: Vector3, direction: Vector3, radius: float, angle: float, color: Color, height: float, duration: float, warning := false) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,_mat(color))
	var yaw := atan2(direction.x,direction.z)
	var steps := maxi(9,int(angle/5))
	for i in range(steps+1):
		var t := float(i)/steps
		var heading := yaw+deg_to_rad(lerpf(-angle,angle,t))
		var outward := Vector3(sin(heading),0,cos(heading))
		var thickness := maxf(0.045,0.025*radius) if warning else (0.07+0.16*sin(t*PI))
		mesh.surface_add_vertex(outward*(radius-thickness))
		mesh.surface_add_vertex(outward*radius)
	mesh.surface_end()
	var vis := MeshInstance3D.new()
	vis.mesh = mesh
	vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_content.add_child(vis)
	vis.position = center+Vector3.UP*height
	var tween := vis.create_tween()
	if warning:
		vis.scale = Vector3.ONE
		tween.tween_interval(duration)
	else:
		vis.scale = Vector3.ONE*(0.10 if radius>=10.0 else 0.72)
		tween.tween_property(vis,"scale",Vector3.ONE,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(vis.queue_free)

func _streak(start: Vector3, end: Vector3, color: Color, width: float, duration: float) -> void:
	var along := end-start
	if along.length_squared() < 0.001:
		return
	var across := Vector3(-along.z,0,along.x).normalized()*width*0.5
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,_mat(color))
	mesh.surface_add_vertex(start-across)
	mesh.surface_add_vertex(start+across)
	mesh.surface_add_vertex(end-across*0.55)
	mesh.surface_add_vertex(end+across*0.55)
	mesh.surface_end()
	var vis := MeshInstance3D.new()
	vis.mesh = mesh
	vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_content.add_child(vis)
	var tween := vis.create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(vis.queue_free)

func _spawn_blade(origin: Vector3, direction: Vector3) -> void:
	var vis := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,_mat(Color("#acfff1")))
	for j in range(9):
		var t := float(j)/8.0
		var x := lerpf(-0.86,0.86,t)
		var z := sin(t*PI)*0.56
		mesh.surface_add_vertex(Vector3(x,0,z))
		mesh.surface_add_vertex(Vector3(x,0,z-0.17*sin(t*PI)))
	mesh.surface_end()
	vis.mesh = mesh
	vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_content.add_child(vis)
	vis.position = origin + Vector3.UP*0.81
	vis.rotation.y = atan2(direction.x,direction.z)
	blades.append({"mesh":vis,"direction":direction,"life":0.64,"hits":{}})

func _tick_blades(dt: float) -> void:
	for i in range(blades.size()-1,-1,-1):
		var blade := blades[i]
		var vis: Node3D = blade.mesh
		var direction: Vector3 = blade.direction
		var old := Vector3(vis.position.x,0,vis.position.z)
		var end := old+direction*15.0*dt
		var hits: Dictionary = blade.hits
		for mob in mobs:
			if mob.hp <= 0 or hits.has(mob.body.get_instance_id()):
				continue
			var near := Geometry3D.get_closest_point_to_segment(mob.body.position,old,end)
			if near.distance_squared_to(mob.body.position) <= pow(0.62+mob.size*0.5,2):
				hits[mob.body.get_instance_id()] = true
				_hit(mob,22.0,direction*2.0)
		vis.position = end + Vector3.UP*0.81
		blade.life -= dt
		if float(blade.life) <= 0 or end.length() > LIMIT:
			vis.queue_free()
			blades.remove_at(i)
