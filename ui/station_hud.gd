extends RefCounted

const Engraving = preload("res://ui/hud_engraving.gd")
const RouteSeal = preload("res://ui/route_seal.gd")
const Motion = preload("res://melee_motion.gd")
const PAPER := Color("#f5e8c9")
const MUTED := Color("#c9bea3")
const GOLD := Color("#e9c386")
const COPPER := Color("#b99662")
const RED := Color("#ed7150")
const BLUE := Color("#8ad9ff")
const INK := Color("#171917")
const CLASH_TEXT := {
	"perfect_deflect":"我方 · 完美弹刀", "deflect":"我方 · 弹刀", "block":"我方 · 格挡",
	"boss_deflect":"首领 · 完美弹刀", "boss_block":"首领 · 格挡"
}
var u
var film_ink: Control
var number_font: SystemFont

func _init(owner_ui) -> void:
	u = owner_ui
	number_font = SystemFont.new()
	number_font.font_names = PackedStringArray(["Bahnschrift SemiCondensed","Bahnschrift","Cambria","Microsoft YaHei UI","sans-serif"])
	number_font.font_weight = 650

class Sight extends Control:
	var on_target := false
	var blue := false
	var scoped := false
	var focus := 0.0
	var melee := false
	var hit_pulse := 0.0
	var kill_pulse := 0.0
	var tell := -1.0
	var danger := Vector2.ZERO
	var guard_bearing := Vector2.ZERO

	func stroke(a: Vector2,b: Vector2,c: Color,weight: float=1.4) -> void:
		draw_line(a,b,Color(0.04,0.06,0.05,c.a*0.96),weight+2.2,true)
		draw_line(a,b,c,weight,true)

	func _draw() -> void:
		var center:=size*.5
		var ivory:=Color("#fff2ce") if on_target else Color("#f2eddb")
		var ink:=Color("#151a18")
		if not melee or on_target:
			var gap:=4.1 if scoped else 5.5
			if melee:
				gap=3.0
			for d in [Vector2.LEFT,Vector2.RIGHT]:
				stroke(center+d*gap,center+d*(gap+(3.8 if melee else 6.0)),ivory)
			if not melee:
				stroke(center+Vector2.DOWN*(gap+1.0),center+Vector2.DOWN*(gap+6.5),ivory)
				if scoped:
					for side in [-1,1]:
						var x:=float(side)
						stroke(center+Vector2(15*x,-3),center+Vector2(15*x,3),Color("#aedfd2"),1.1)
					for quadrant in [0,1]:
						var a := -PI * 0.72 + float(quadrant) * PI
						draw_arc(center,21,a,a+1.38,22,ink,3.2,true)
						if focus > 0.015:
							draw_arc(center,21,a,a+1.38*focus,22,Color("#ffcc79") if focus>=0.99 else Color("#9edfd6"),2.1,true)
			draw_circle(center,2.45,ink,true,-1,true)
			draw_circle(center,1.25,ivory,true,-1,true)
		elif tell<0:
			draw_circle(center,1.75,Color("#1d201bd0"),true,-1,true)
			draw_circle(center,0.8,Color("#e2ddc7d2"),true,-1,true)
		if hit_pulse>0.0 or kill_pulse>0.0:
			var killed:=kill_pulse>0.0
			var p:=maxf(hit_pulse,kill_pulse)
			var tint:=Color("#ffd084") if killed else Color("#bdffe6")
			tint.a=smoothstep(0.0,0.4,p)
			var start:=5.3+4.0*p
			for i in 4:
				var d:=Vector2.ONE.normalized().rotated(PI*.5*i)
				stroke(center+d*start,center+d*(start+(10.0 if killed else 6.5)),tint,2.0)
				if killed:
					var tip:=center+d*(start+12.8)
					draw_circle(tip,1.9,tint,true,-1,true)
		if tell>=0:
			var color:=Color("#89d9ff") if blue else Color("#ff805f")
			var distance:=21.0+10.0*tell
			for side in [-1,1]:
				var x:=float(side)
				var mark:=center+Vector2(x*distance,0)
				if blue:
					# Twin chevrons read as a sidestep even without colour.
					for j in 2:
						var tip:=mark+Vector2(x*j*6.0,0)
						stroke(tip+Vector2(-x*4.1,-6.7),tip,color,2.1)
						stroke(tip,tip+Vector2(-x*4.1,6.7),color,2.1)
				else:
					# Red steel staples close toward the point of contact.
					stroke(mark+Vector2(x*3,-9),mark+Vector2(-x*2,1),color,2.9)
					stroke(mark+Vector2(-x*2,1),mark+Vector2(x*4,7),color,1.9)
		var pointer:=guard_bearing if tell>=0 and guard_bearing.y>-.68 else danger
		if pointer.length_squared()>.02:
			var dir:=pointer.normalized()
			var tip:=center+dir*61.0
			var back:=tip-dir*9
			var col:=Color("#efbc74")
			if tell>=0: col=Color("#89d9ff") if blue else Color("#ff805f")
			draw_colored_polygon(PackedVector2Array([tip,back+dir.orthogonal()*5.4,back-dir.orthogonal()*5.4]),ink)
			draw_colored_polygon(PackedVector2Array([tip-dir*.9,back+dir.orthogonal()*3.4,back-dir.orthogonal()*3.4]),col)

func _art(parent: Control,piece: String,box: Rect2):
	var item=Engraving.new()
	item.part=piece
	item.accent=u._tone()
	u._place(item,parent,box)
	return item

func _text(parent: Control,box: Rect2,value: String,px: int,tint: Color=PAPER,style: String="",align: HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var text: Label = u._label(parent,box,value,px,tint,true,align)
	if style=="number":
		text.add_theme_font_override("font",number_font)
	elif style=="title":
		text.add_theme_font_override("font",u.display_font)
	text.add_theme_constant_override("outline_size",4 if px>=24 else 3)
	text.add_theme_color_override("font_outline_color",Color("#151613de"))
	text.add_theme_constant_override("shadow_offset_x",1)
	text.add_theme_constant_override("shadow_offset_y",2)
	text.add_theme_color_override("font_shadow_color",Color("#0c100f9c"))
	return text

func fit_edges(extra: Vector2) -> void:
	if u.page != "hud" or not u.widgets.has("damage_edge"):
		return
	var edge: Control = u.widgets.damage_edge
	edge.position = -extra
	edge.size = u.DESIGN + extra*2.0
	for group in u.stage.get_children():
		if group.has_meta("dock"):
			group.position = Vector2(group.get_meta("design_origin")) + extra*Vector2(group.get_meta("dock"))

func _panel_group(at: Rect2, dock: Vector2) -> Control:
	var group:=Control.new()
	group.mouse_filter=Control.MOUSE_FILTER_IGNORE
	group.set_meta("design_origin",at.position)
	group.set_meta("dock",dock)
	u._place(group,u.stage,at)
	return group

func show_hud() -> void:
	u._clear("hud")
	var w: Dictionary = u.widgets
	var rush: bool = u.mode=="boss_rush"
	var edge:=ColorRect.new()
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://damage_edge.gdshader")
	edge.material=mat
	u._place(edge,u.stage,Rect2(0,0,1280,720))
	w.damage_edge=edge
	var sight:=Sight.new()
	sight.melee=rush
	sight.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u._place(sight,u.stage,Rect2(545,265,190,190))
	w.sight=sight
	if rush:
		var pin:=TargetPin.new()
		pin.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u._place(pin,u.stage,Rect2(0,0,30,30))
		pin.hide()
		w.lock_pin=pin
		w.deathblow_prompt=_text(u.stage,Rect2(420,407,440,48),"",24,GOLD,"title",HORIZONTAL_ALIGNMENT_CENTER)
		w.deathblow_prompt.hide()
		w.deathblow_timer=_text(u.stage,Rect2(420,453,440,26),"",16,PAPER,"",HORIZONTAL_ALIGNMENT_CENTER)
		w.deathblow_timer.hide()
	w.target_name=_text(u.stage,Rect2(485,381,310,25),"",15,PAPER,"",HORIZONTAL_ALIGNMENT_CENTER)
	w.guard_plate=_art(u.stage,"warning",Rect2(470,417,340,40))
	w.guard_plate.hide()
	w.guard_alert=_text(u.stage,Rect2(491,417,302,37),"",21,PAPER,"",HORIZONTAL_ALIGNMENT_CENTER)
	w.guard_alert.hide()
	w.guard_move=w.guard_alert
	var vital:=_panel_group(Rect2(20,17,290,96),Vector2(-1,-1))
	_art(vital,"seal",Rect2(0,4,63,65))
	w.vital_title=_text(vital,Rect2(66,0,96,27),"生命",17,PAPER,"title")
	w.hp=_text(vital,Rect2(192,-4,75,33),"120",27,PAPER,"number",HORIZONTAL_ALIGNMENT_RIGHT)
	w.health_fill=_art(vital,"health_pipe",Rect2(60,27,212,16))
	if rush:
		w.lock_note=_text(vital,Rect2(65,78,287,23),"中键　锁定目标",15,MUTED)
		w.posture_label=_text(vital,Rect2(67,43,154,24),"自身架势",15,GOLD)
		w.posture_readout=_text(vital,Rect2(192,43,75,24),"0%",16,GOLD,"number",HORIZONTAL_ALIGNMENT_RIGHT)
		w.posture_fill=_art(vital,"posture",Rect2(62,69,207,7))
	else:
		w.route_marks={}
		for id in RouteSeal.NAMES:
			var mark: Control=u.route_seal(vital,Rect2(64,72,23,23),id,true)
			mark.hide()
			w.route_marks[id]=mark
		w.build_state=_text(vital,Rect2(65,71,385,27),"",15,COPPER)
		w.level=_text(vital,Rect2(68,46,82,23),"工阶 01",15,MUTED)
		w.exp_fill=_art(vital,"xp_pipe",Rect2(142,54,74,6))
		w.xp=_text(vital,Rect2(218,46,71,22),"",14,MUTED,"number",HORIZONTAL_ALIGNMENT_RIGHT)
	var status:=_panel_group(Rect2(945,13,311,91),Vector2(1,-1))
	if rush:
		w.clock=_text(status,Rect2(116,-1,194,37),"第一战",25,PAPER,"title",HORIZONTAL_ALIGNMENT_RIGHT)
		w.wave=_text(status,Rect2(1,36,309,24),"",16,GOLD,"",HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		w.watch=_art(status,"watch",Rect2(155,2,48,51))
		w.clock=_text(status,Rect2(196,-4,114,51),"12:00",38,PAPER,"number",HORIZONTAL_ALIGNMENT_RIGHT)
		w.wave=_text(status,Rect2(0,44,310,24),"",17,PAPER,"title",HORIZONTAL_ALIGNMENT_RIGHT)
	w.kills=_text(status,Rect2(4,70,306,19),"",14,MUTED,"",HORIZONTAL_ALIGNMENT_RIGHT)
	var boss:=_panel_group(Rect2(424,14,432,76),Vector2(0,-1))
	w.boss=boss
	w.boss_title=_text(boss,Rect2(12,0,408,43),"",27,PAPER,"title",HORIZONTAL_ALIGNMENT_CENTER)
	_art(boss,"boss_crest",Rect2(0,38,432,30))
	w.boss_fill=_art(boss,"boss_pipe",Rect2(26,47,380,9))
	if rush:
		w.life_seals=_art(boss,"life_seals",Rect2(27,18,85,18))
		w.boss_posture_label=_text(boss,Rect2(26,58,84,24),"首领架势",15,GOLD)
		w.boss_posture_fill=_art(boss,"posture",Rect2(113,67,236,7))
		w.boss_posture_readout=_text(boss,Rect2(350,58,55,24),"0%",15,GOLD,"number",HORIZONTAL_ALIGNMENT_RIGHT)
		w.beats=preload("res://ui/duel_score.gd").new()
		w.beats.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u._place(w.beats,boss,Rect2(19,82,394,33))
		w.opening=_text(boss,Rect2(-50,85,532,30),"",17,GOLD,"",HORIZONTAL_ALIGNMENT_CENTER)
	boss.hide()
	var weapon:=_panel_group(Rect2(20,594,397,112),Vector2(-1,1))
	if rush:
		w.combo_notches=_art(weapon,"combo",Rect2(0,30,91,38))
		w.combo_text=_text(weapon,Rect2(95,12,213,42),"双搋",26,PAPER,"title")
		w.guard_status=_text(weapon,Rect2(95,55,230,25),"右键  防御",16,GOLD)
		w.evade_status=_text(weapon,Rect2(0,81,340,23),"Shift  闪避　·　空格  跳跃",15,MUTED)
	else:
		_art(weapon,"receiver",Rect2(0,0,297,91))
		w.ammo_dial=_art(weapon,"gauge",Rect2(0,1,125,105))
		w.ammo=_text(weapon,Rect2(126,8,84,56),"24",45,PAPER,"number")
		w.capacity=_text(weapon,Rect2(204,27,99,27),"/ 24",19,MUTED,"number")
		w.ammo_fill=_art(weapon,"tank_window",Rect2(127,65,157,9))
		w.gun_state=_text(weapon,Rect2(131,77,162,24),"R  换水匣",16,PAPER)
		w.evade_status=_text(weapon,Rect2(306,77,101,24),"",15,MUTED)
	var glyphs: Array=[]
	var states: Array[Label]=[]
	w.skill_names=[]
	var names:=["破流钻击","翻潮剪","逆流断潮"] if rush else ["水压突进","凝流弹","超压光束"]
	var bindings:=["Q","E","R" if rush else "X"]
	for i in 3:
		var slot:=_panel_group(Rect2(849+i*137,633,138,66),Vector2(1,1))
		var icon=_art(slot,"skill",Rect2(0,3,47,47))
		icon.idx=i
		icon.melee=rush
		glyphs.append(icon)
		w.skill_names.append(_text(slot,Rect2(48,0,88,27),str(names[i]),17,PAPER,"title"))
		_text(slot,Rect2(50,28,20,24),bindings[i],18,GOLD,"number")
		states.append(_text(slot,Rect2(73,27,62,24),"",16,MUTED))
	w.skill_bars=glyphs
	w.charges=states
	var flag:=_panel_group(Rect2(862,586,391,39),Vector2(1,1))
	flag.hide()
	w.ready_flag=flag
	var stripe: ColorRect=u._rect(flag,Rect2(75,1,316,36),Color("#13231ef2"))
	u._rect(stripe,Rect2(0,0,316,2),GOLD)
	u._rect(stripe,Rect2(0,3,4,30),GOLD)
	w.ready_label=_text(flag,Rect2(85,0,298,38),"",20,GOLD,"title",HORIZONTAL_ALIGNMENT_CENTER)
	u.toast_text=_text(u.stage,Rect2(274,519,732,42),"",22,GOLD,"title",HORIZONTAL_ALIGNMENT_CENTER)
	if not u.latest.is_empty():
		update_hud(u.latest)

func update_hud(s: Dictionary) -> void:
	u.latest=s.duplicate()
	var w: Dictionary=u.widgets
	if u.page!="hud" or not w.has("hp"):
		return
	var hp:=float(s.get("hp",100))
	var maximum:=maxf(1,float(s.get("max_hp",100)))
	var deficit := 0.35 - hp/maximum
	var critical := smoothstep(0.0,0.035,deficit) * (0.45 + 0.55 * clampf(deficit/0.21,0.0,1.0))
	w.damage_edge.material.set_shader_parameter("critical",critical)
	w.damage_edge.visible = critical>0.0 or (u.damage_fade != null and u.damage_fade.is_running())
	w.hp.text=str(ceili(hp))
	w.vital_title.text="生命 · 盾" if s.get("shield",false) else "生命"
	w.vital_title.modulate=BLUE if s.get("shield",false) else Color.WHITE
	w.hp.tooltip_text="生命 %d / %d" % [ceili(hp),ceili(maximum)]
	w.health_fill.update_state(hp/maximum,Color("#ff9171") if hp/maximum<.3 else Color("#cb563a"),hp/maximum<.3)
	var rush:bool=u.mode=="boss_rush"
	var active_laser:=float(s.get("laser_time",0.0))
	var laser_duration:=maxf(.01,float(s.get("laser_duration",6.0)))
	var cd:=float(s.get("dodge_cd",0.0))
	var roll:="闪避中" if s.get("dodging",false) else ("闪避  %.1f秒" % cd if cd>.03 else "Shift  闪避　·　空格  跳跃")
	w.evade_status.text=roll if rush or cd>.03 else ""
	if rush:
		var round_no:=maxi(int(s.get("boss_index",1)),1)
		w.clock.text="第%s战" % u.ordinal(round_no)
		var move:=str(s.get("boss_move",""))
		var rest:=float(s.get("boss_rest",0.0))
		w.wave.text=("下场决斗　%.1f秒" % rest) if rest>0 else (move if not move.is_empty() else ("狂暴" if s.get("boss_enraged",false) else "首领连战"))
		w.kills.text="击破  %d / %d" % [int(s.get("boss_cleared",0)),int(s.get("boss_total",u.DuelBook.ROSTER.size()))]
		var stance:=str(s.get("boss_state","approach"))
		w.beats.show_beats(s.get("boss_pattern",[]) if stance in ["stance","combo"] else [],int(s.get("boss_beat",-1)))
		w.opening.text=""
		if stance=="opening":
			w.opening.text=("全招拆尽　·　反击 ×1.50" if s.get("boss_clean",false) else "收势　·　反击 ×1.25")
		elif stance=="phase":
			w.opening.text=str(s.get("boss_phase_name",""))
		if stance=="stance" or stance=="combo":
			w.wave.text=move
		elif stance=="approach" or stance=="phase":
			if rest<=0.0: w.wave.text=str(s.get("boss_phase_name",""))
		_update_posture(s,w)
		var steps:=clampi(int(s.get("combo",0)),0,4)
		var act:=str(s.get("field_action",""))
		var action:="双搋" if steps==0 else str(Motion.LIGHT_NAMES[steps-1])
		match act:
			"jump": action="腾空"
			"air_slam": action="双搋下砸"
		if s.get("executing",false): action="处决"
		w.combo_text.text=action
		var filled:=steps if act.is_empty() and not s.get("executing",false) else 0
		if w.combo_notches.steps!=filled:
			w.combo_notches.steps=filled
			w.combo_notches.queue_redraw()
	else:
		var remain:=maxf(0,float(s.get("duration",720.0))-float(s.get("time",0)))
		w.clock.text=u._time(remain)
		w.watch.update_state(fmod(remain,60.0)/60.0,COPPER)
		w.wave.text=str(s.get("wave","初段 · 支渠渗漏"))
		w.kills.text="已清除  %d" % int(s.get("kills",0))
		w.level.text="工阶 %02d" % int(s.get("level",1))
		var xp:=float(s.get("xp",0.0))
		var target:=maxf(1,float(s.get("xp_next",8.0)))
		w.exp_fill.update_state(xp/target,GOLD if xp/target >= 0.82 else u._tone(),xp/target >= 0.82)
		w.xp.text="%d/%d" % [floori(xp),ceili(target)]
		var rig: Dictionary=s.get("build",{})
		w.skill_names[0].text=str(s.get("water_skill_q","水压突进"))
		w.skill_names[1].text=str(s.get("water_skill_e","凝流弹"))
		w.skill_names[2].text=str(s.get("water_skill_x","超压光束"))
		var primary:=str(s.get("water_primary",""))
		var status_text:=str(s.get("water_status",""))
		var offset:=64
		var ink: Color=COPPER
		for id: String in w.route_marks:
			var mark: Control=w.route_marks[id]
			mark.visible=rig.has(id+"_core")
			if mark.visible:
				mark.position.x=offset
				offset+=26
			if RouteSeal.NAMES[id]==primary: ink=RouteSeal.ink(id,true)
		w.build_state.position.x=offset+2
		w.build_state.add_theme_color_override("font_color",ink)
		w.build_state.text=primary+("　·　" if not primary.is_empty() and not status_text.is_empty() else "")+status_text
		var ammo:=int(s.get("ammo",24))
		var capacity:=maxi(1,int(s.get("capacity",24)))
		var reload:=float(s.get("reload_progress",-1.0))
		var ads:=bool(s.get("aiming",false))
		var focus:=clampf(float(s.get("water_focus",0)),0,1)
		if w.sight.scoped!=ads or not is_equal_approx(w.sight.focus,focus):
			w.sight.scoped=ads
			w.sight.focus=focus
			w.sight.queue_redraw()
		w.ammo.text="∞" if active_laser>0 else "%02d" % ammo
		w.capacity.text="无限水量" if active_laser>0 else "/ %d" % capacity
		w.gun_state.text=str(w.skill_names[2].text) if active_laser>0 else ("换匣  %d%%" % roundi(reload*100) if reload>=0 else (("聚焦就绪" if focus>=0.99 else "稳住准星") if ads else "R  换水匣"))
		var amount:=active_laser/laser_duration if active_laser>0 else (reload if reload>=0 else float(ammo)/capacity)
		w.ammo_fill.update_state(amount,GOLD if reload>=0 or active_laser>0 else u._tone())
		w.ammo_dial.update_state(amount,u._tone(),active_laser>0.0)
	for i in 2:
		var remaining:=maxf(0,float(s.get("q_cd" if i==0 else "e_cd",0.0)))
		w.skill_bars[i].update_state(1.0-remaining/10.0,u._tone())
		w.charges[i].text="%.1f秒" % remaining if remaining>.02 else "可用"
	var pressure:=float(s.get("ult",0.0))
	var ult_meter:=active_laser/laser_duration if active_laser>0.0 else pressure/100.0
	w.skill_bars[2].update_state(ult_meter,GOLD,active_laser>0.0 or pressure>=99.99)
	w.charges[2].text="%.1f秒" % active_laser if active_laser>0.0 else ("满压" if pressure>=99.99 else "%d%%" % floori(pressure))
	w.charges[2].modulate=GOLD if pressure>=99.99 or active_laser>0.0 else Color.WHITE
	var boss_max:=float(s.get("boss_max",0.0))
	var boss_hp:=float(s.get("boss_hp",0.0))
	w.boss.visible=boss_max>0.0 and (boss_hp>0.0 or s.get("deathblow_open",false) or s.get("executing",false))
	if w.boss.visible:
		w.boss_title.text=str(s.get("boss_name","高危污染源")) if rush else "冠冕污王"
		w.boss_fill.update_state(boss_hp/maxf(1,boss_max),RED)

func _update_posture(s: Dictionary,w: Dictionary) -> void:
	var own:=clampf(float(s.get("posture",0.0))/maxf(1.0,float(s.get("max_posture",1.0))),0.0,1.0)
	var enemy:=clampf(float(s.get("boss_posture",0.0))/maxf(1.0,float(s.get("boss_max_posture",1.0))),0.0,1.0)
	var stagger:=float(s.get("player_stagger",0.0))
	var broken:=stagger>0.0 or str(s.get("guard_state",""))=="broken"
	var opened:=bool(s.get("deathblow_open",false))
	var in_reach:=bool(s.get("deathblow_ready",false))
	var executing:=bool(s.get("executing",false))
	w.posture_fill.update_state(own,RED if broken or own>=.8 else GOLD,own>=.8)
	w.posture_label.text="崩势 · 硬直" if broken else "自身架势"
	w.posture_readout.text=("%.1f s" % stagger) if broken else ("%d%%" % roundi(own*100.0))
	w.boss_posture_fill.update_state(enemy,RED if opened else GOLD,opened or enemy>=.8)
	w.boss_posture_label.text="首领崩势" if opened else "首领架势"
	w.boss_posture_readout.text="%d%%" % roundi(enemy*100.0)
	var seals: Engraving=w.life_seals
	var total:=int(s.get("boss_max_lives",0))
	var left:=clampi(int(s.get("boss_lives",0)),0,total)
	if seals.idx!=total or seals.steps!=left:
		seals.idx=total
		seals.steps=left
		seals.tooltip_text="剩余血条　%d / %d" % [left,total]
		seals.queue_redraw()
	var guard:=str(s.get("guard_state",""))
	var result:=str(s.get("clash_result",""))
	var message:=str({"open":"弹刀窗口","hold":"持续防御","riposte":"弹刀成功"}.get(guard,"右键  防御"))
	if broken: message="架势崩溃"
	elif CLASH_TEXT.has(result): message=CLASH_TEXT[result]
	w.guard_status.text=message
	var color:=RED if broken or result=="boss_deflect" else (BLUE if result=="perfect_deflect" else GOLD)
	w.guard_status.add_theme_color_override("font_color",color)
	w.deathblow_prompt.visible=opened and not executing
	w.deathblow_timer.visible=w.deathblow_prompt.visible
	if opened or executing:
		w.beats.hide()
		w.opening.text="处决中" if executing else ""
		w.guard_alert.hide()
		w.guard_plate.hide()
	if w.deathblow_prompt.visible:
		w.deathblow_prompt.text="左键　处决" if in_reach else "首领崩势　·　靠近处决"
		w.deathblow_timer.text="%.1f 秒" % float(s.get("deathblow_time",0.0))
	var pin: TargetPin=w.lock_pin
	if pin.opened!=opened or pin.in_reach!=in_reach:
		pin.opened=opened
		pin.in_reach=in_reach
		pin.queue_redraw()

func signal_ready() -> void:
	if u.page != "hud" or not u.widgets.has("ready_flag"):
		return
	var flag: Control = u.widgets.ready_flag
	var key := "R" if u.mode=="boss_rush" else "X"
	u.widgets.ready_label.text = "%s 满压   ·   %s" % [u.widgets.skill_names[2].text,key]
	flag.modulate.a = 0.2
	flag.show()
	var ink := flag.create_tween()
	ink.tween_property(flag,"modulate:a",1.0,0.14)
	ink.tween_interval(2.05)
	ink.tween_property(flag,"modulate:a",0.0,0.40)
	ink.tween_callback(flag.hide)

func set_water_impact(hit: float,killed: float) -> void:
	if u.page!="hud" or not u.widgets.has("sight"): return
	var sight: Sight=u.widgets.sight
	var h:=clampf(hit/.16,0,1)
	var k:=clampf(killed/.24,0,1)
	if sight.hit_pulse!=h or sight.kill_pulse!=k:
		sight.hit_pulse=h
		sight.kill_pulse=k
		sight.queue_redraw()

func set_aim_state(hot: bool,danger: Vector2,target_name: String="") -> void:
	if u.page!="hud" or not u.widgets.has("sight"): return
	var sight: Sight=u.widgets.sight
	# The boss' title already occupies the upper health bar.
	u.widgets.target_name.text="" if u.mode=="boss_rush" else target_name
	if sight.on_target!=hot or not sight.danger.is_equal_approx(danger):
		sight.on_target=hot
		sight.danger=danger
		sight.queue_redraw()

func set_guard_state(threat: Dictionary,bearing:=Vector2.ZERO) -> void:
	if u.page!="hud" or not u.widgets.has("guard_status"): return
	var sight: Sight=u.widgets.sight
	var key:=str(threat.get("cue",""))
	var blue:=key=="blue"
	var value:=-1.0
	var label:Label=u.widgets.guard_alert
	label.visible=not key.is_empty() and not u.latest.get("deathblow_open",false) and not u.latest.get("executing",false)
	u.widgets.guard_plate.visible=label.visible
	if label.visible:
		value=clampf(float(threat.get("remaining",.10))/maxf(.001,float(threat.get("window",.30))),0,1)
		label.text=("Shift 闪避" if blue else "右键弹刀")+"  ·  "+str(threat.get("name",""))
		u.widgets.guard_plate.update_state(1.0,BLUE if blue else RED,blue)
	if sight.tell!=value or sight.blue!=blue or not sight.guard_bearing.is_equal_approx(bearing):
		sight.blue=blue
		sight.guard_bearing=bearing
		sight.tell=value
		sight.queue_redraw()

func build_burst_frame() -> void:
	u.cinema=Control.new()
	u.cinema.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u.cinema.size=Vector2(1280,720)
	u.add_child(u.cinema)
	u.cinema_plate=u._rect(u.cinema,Rect2(0,0,1280,720),Color.WHITE)
	u.cinema_grade.shader=preload("res://burst_grade.gdshader")
	u.cinema_plate.material=u.cinema_grade
	u.cinema_top=u._rect(u.cinema,Rect2(0,0,1280,36),INK)
	u.cinema_bottom=u._rect(u.cinema,Rect2(0,665,1280,55),INK)
	film_ink=Control.new()
	film_ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u._place(film_ink,u.cinema,Rect2(51,635,310,70))
	_art(film_ink,"burstroke",Rect2(-3,16,272,42))
	var title:=_text(film_ink,Rect2(12,0,292,69),"逆 流 断 潮",36,PAPER,"title")
	title.rotation=-.035
	u.cinema.visible=false

func set_burst_progress(p: float, deathblow: bool = false) -> void:
	if u.page!="hud": return
	var active:=p>=0.0
	u.stage.visible=not active
	u.cinema.visible=active
	if not active: return
	u.cinema_plate.visible = not deathblow
	film_ink.visible = not deathblow
	if deathblow:
		var bars := smoothstep(0.0, 0.13, p) * (1.0 - smoothstep(0.80, 1.0, p))
		u.cinema_top.position.y = u.cinema_plate.position.y - 36.0 + 28.0 * bars
		u.cinema_bottom.position.y = u.cinema_plate.position.y + u.cinema_plate.size.y - 28.0 * bars
		return
	u.cinema_grade.set_shader_parameter("phase",p)
	var weight:=(1.0-smoothstep(.89,1.0,p))*(.58+.42*smoothstep(0,.055,p))
	u.cinema_top.position.y=u.cinema_plate.position.y-36.0*(1.0-weight)
	u.cinema_bottom.position.y=u.cinema_plate.position.y+u.cinema_plate.size.y-55.0*weight
	film_ink.position=Vector2(42+18.0*smoothstep(0,.105,p),642.0)
	film_ink.modulate.a=smoothstep(.015,.10,p)*(1.0-smoothstep(.62,.90,p))

class TargetPin extends Control:
	var opened:=false
	var in_reach:=false

	func _draw() -> void:
		var p:=size*0.5
		var dark:=Color("#182320")
		var bone:=Color("#fff3ce")
		if opened:
			# A broken red seal identifies the boss even when target lock is off.
			draw_circle(p,13,dark,true,-1,true)
			draw_circle(p,9.4,Color("#dd4f30") if in_reach else Color("#a25c44"),true,-1,true)
			for part in 2:
				var angle:float=part*PI+.22
				draw_arc(p,12,angle,angle+2.68,18,bone if in_reach else Color("#d4ab8f"),1.8,true)
			draw_polyline(PackedVector2Array([p+Vector2(5,-8),p+Vector2(-1,-1),p+Vector2(2,0),p+Vector2(-5,8)]),bone,2.2,true)
			return
		for i in 4:
			var d:=Vector2.RIGHT.rotated(PI*0.5*i)
			var wing:=d.orthogonal()
			var line:=PackedVector2Array([p+d*5.8+wing*3.5,p+d*9.3,p+d*5.8-wing*3.5])
			draw_polyline(line,dark,3.8,true)
			draw_polyline(line,bone,1.7,true)
		draw_circle(p,2.6,dark,true,-1,true)
		draw_circle(p,1.5,Color("#8ff4dd"),true,-1,true)

func set_target_lock(locked: bool, screen_uv: Vector2, has_boss_projection:=false) -> void:
	if u.page!="hud" or not u.widgets.has("lock_pin"): return
	var pin: Control=u.widgets.lock_pin
	pin.visible=(locked or (has_boss_projection and u.latest.get("deathblow_open",false))) and Rect2(0,0,1,1).has_point(screen_uv)
	if pin.visible:
		var area: Rect2=u.get_viewport().get_visible_rect()
		var center:=area.position+area.size*screen_uv
		pin.position=(center-u.stage.position)/u.stage.scale-pin.size*0.5
	u.widgets.lock_note.text="已锁定　·　中键解除" if locked else "中键　锁定目标"
