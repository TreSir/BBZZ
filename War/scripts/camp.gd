extends RefCounted

var age=0.
var pulse=0.
var panel=Rect2()
var last=-1

const SKILL=Rect2(1086,589,335,92)
var spot=ColorRect.new()
var hover:=0.
var sample_time:=-1.
var showing:=-1
var ignition=ShaderMaterial.new()

func setup(ui):
	ignition.shader=preload("res://fx/skills/ignition.gdshader")
	ignition.set_shader_parameter("ground",541.)
	ignition.set_shader_parameter("height",318.)
	spot.name="StageLight"
	spot.z_index=-29
	spot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	spot.size=Vector2(580,382)
	spot.position=Vector2(963,178)
	spot.material=ShaderMaterial.new()
	spot.material.shader=preload("res://fx/showcase.gdshader")
	spot.hide()
	ui.add_child(spot)

func demonstrate(ui,dt):
	sample_time=-1.
	var id=ui.preview
	var available=id>=0 and ui.models.has(id) and ui.displayed==id
	var hot=available and SKILL.has_point(ui.mouse) and not (ui.presets_open or ui.legion.opened or ui.lineup_drag.dragging or ui.game.transition.active)
	hover=move_toward(hover,1. if hot else 0.,dt/.14)
	if not hot:showing=-1
	spot.visible=available
	if not available:return
	var actor=ui.models[id]
	var player=actor.get_node("AnimationPlayer")
	if hot and showing!=id:
		var clip="bash" if player.has_animation("bash") else ("special" if player.has_animation("special") else "attack")
		if player.has_animation(clip):
			player.clear_queue()
			player.play(clip,.085)
			player.queue("idle")
		showing=id
	elif not hot and player.assigned_animation!="idle":
		player.clear_queue()
		player.play("idle",.16)
	var strike=0.
	if player.is_playing() and player.assigned_animation!="idle":
		var pose=player.current_animation_position/player.current_animation_length
		strike=1.-smoothstep(.0,.23,absf(.5-pose))
		sample_time=(pose-.40)/.58
	var data=ui.Characters.SETS[id]
	var slide=clampf(strike*.8,0.,1.)
	if id in [1,3,9,10]:
		actor.position=data.preview_position-Vector2((56. if id==1 else 21.)*slide,0.)
		actor.scale=Vector2.ONE*data.preview_scale*(1.-slide*(.11 if id==1 else .053))
	if id==3:
		ignition.set_shader_parameter("clock",age)
		ignition.set_shader_parameter("progress",smoothstep(.02,.42,sample_time*.58+.40)*(1.-smoothstep(.54,1.,sample_time)) if sample_time>-.7 and hot else 0.)
	spot.material.set_shader_parameter("hero",id)
	spot.material.set_shader_parameter("pigment",ui.accent(id))
	spot.material.set_shader_parameter("clock",age)
	spot.material.set_shader_parameter("opening",1.-pulse/.68)
	spot.material.set_shader_parameter("strike",strike)

func enter():
	showing=-1
	hover=0.
	age=0.
	last=-1

func advance(dt,unit):
	age+=dt
	pulse=maxf(0.,pulse-dt)
	if last!=unit:
		pulse=.68
		last=unit

# Reuse the real combat sprites, cropped to the space around the showcase.
const Melee=preload("res://fx/skills/melee_field.gd")
const Skills=preload("res://fx/skills/warband_field.gd")
func show_contact(ui):
	if showing!=ui.preview or showing<0 or sample_time<0. or sample_time>=1.:return
	var t=sample_time
	var at=Vector2(1435,410)
	match showing:
		0,3,10:
			var key="bash" if showing==0 else ("fury" if showing==3 else "rend")
			if showing==10:at=Vector2(1460,474)
			if showing==3:at=Vector2(1415,457)
			Melee.Atlas.paint(ui,Melee.Sheet,key,at,1,t,Vector2.ONE*(1.33 if showing==0 else 1.04))
		1:Skills.IMPACTS.paint(ui,Skills.SHEET,"dash_cut",Vector2(1410,471),1,t,Vector2.ONE*.96)
		2:
			var start=Vector2(1350,319)
			var target=Vector2(1487,391)
			var span=target-start
			Skills.IMPACTS.paint(ui,Skills.SHEET,"arc_beam1",start+span*.5,1,t,Vector2(1.15,1.),span.angle())
			Skills.IMPACTS.paint(ui,Skills.SHEET,"arc_1",target,1,t,Vector2.ONE*1.25)
		4:Skills.IMPACTS.paint(ui,Skills.SHEET,"pack",at,1,t,Vector2.ONE*1.6)
		5:
			ui.game.warband.paint_skill(ui,"lance",Vector2(1320,439),Vector2(1516,388),t*.4,.4,1,1,0.)
		6:
			for j in 3:
				var u=(t-j*.12)/.74
				if u<0. or u>=1.:continue
				var tip=Vector2(1407.+136.*u,418.-j*15.-u*26.)
				Skills.IMPACTS.paint(ui,Skills.SHEET,"volley",tip,1,u,Vector2.ONE*1.12,-.18)
		7:Skills.IMPACTS.paint(ui,Skills.SHEET,"cross",at,1,t,Vector2.ONE*1.76)
		8:Skills.IMPACTS.paint(ui,Skills.SHEET,"petals",Vector2(1253,524),1,t,Vector2.ONE*2.45)
		9:
			Skills.IMPACTS.paint(ui,Skills.SHEET,"ice_floor",Vector2(1380,481),1,t)
			Skills.IMPACTS.paint(ui,Skills.SHEET,"ice_front",Vector2(1380,481),1,t)

func glint(ui,p,k):
	if k<.02:return
	ui.draw_circle(p,k*9,Color("ffcd6944"),true,-1,true)
	for v in [Vector2(7,0),Vector2(0,11)]:
		ui.draw_line(p-v*k,p+v*k,Color("fff6bd",k),1.9,true)

func scenery(ui,terrain):
	# Light drifts around the showcase, away from the card labels.
	for i in 26:
		var life=fmod(age*(.087+.013*(i%6))+i*.618,1.)
		var x=980+i*157%590+20*sin(i+age*1.5)
		var p=Vector2(x,188+life*441.)
		var col=Color("ffd1d0" if terrain=="meadow" else "fffaff",sin(life*PI)*.75)
		if terrain=="forge":
			p.y=625.-life*435.
			ui.draw_line(p,p+Vector2(2,-5),Color("ffad46",col.a),2.2,true)
		elif terrain=="aerie":glint(ui,p,.62*sin(life*PI))
		elif terrain=="meadow":
			var v=Vector2.from_angle(i+age*2.2)*4.
			ui.draw_line(p-v,p+v,col,4.,true)
		else:ui.draw_circle(p,1.+i%3,col,true,-1,true)
	if last<0:return
	for i in 15:
		var t=fmod(age*.46+i*.419,1.)
		var x=1253+sin(i*3.72+age*.5)*200
		var p=Vector2(x,545.-t*(95.+i%6*28.))
		glint(ui,p,sin(t*PI)*(.21+pulse*.49))
	glint(ui,Vector2(1158,609),pow(maxf(0.,cos(age*2.5)),9))

func briefing(ui,data,level):
	var enemies=[]
	for k in data.plan:
		if not enemies.has(k):enemies.append(k)
	var t=minf(1.,age/.46)-1.
	var dy=roundf(-104.*t*t*(2.5*-t-1.5))
	panel=Rect2(985,25+dy,442,158)
	ui.draw_set_transform(Vector2(0,dy))
	for x in [1022,1390]:
		ui.draw_line(Vector2(x,-14),Vector2(x,43),ui.COAL,14,true)
		ui.draw_line(Vector2(x,-14),Vector2(x,43),ui.BRONZE,10,true)
		for i in 7:ui.draw_line(Vector2(x-5,i*8-3),Vector2(x+5,i*8-9),ui.COPPER,3,true)
	ui.plate(Rect2(985,25,442,158),ui.LEATHER,19.,5.)
	ui.recess(Rect2(995,35,422,138),13.)
	ui.sheet(Rect2(997,36,418,55),10.)
	ui.label(1263,75,data.title,31,ui.SEPIA,true)
	for d in [-1,1]:
		var p=Vector2(1263+99*d,64)
		ui.draw_line(p,p+Vector2(d*29,0),ui.BRONZE,2.,true)
		ui.draw_colored_polygon([p+Vector2(-5,0),p+Vector2(0,-5),p+Vector2(5,0),p+Vector2(0,5)],ui.BRONZE)
	# A red pennant is pinned across the top rail.
	var flag=[Vector2(1008,24),Vector2(1120,24),Vector2(1120,96),Vector2(1064,110),Vector2(1008,96)]
	ui.draw_polyline(flag+[flag[0]],ui.COAL,7.,true)
	ui.draw_polygon(flag,[Color("bc3925"),Color("dc5b3b"),Color("992517"),Color("b33c24"),Color("8e211b")])
	ui.draw_polyline([Vector2(1013,30),Vector2(1013,92),Vector2(1064,104),Vector2(1115,92),Vector2(1115,30)],ui.GOLD,2,true)
	ui.label(1064,73,"第 %d 关"%level,23 if level<100 else 19,ui.PEARL,true,true,3)
	ui.tack(Vector2(1022,32),6.)
	ui.tack(Vector2(1106,32),6.)
	ui.tack(Vector2(1399,63),5.)
	glint(ui,Vector2(1104,30),pow(maxf(0.,cos(age*2.)),10))
	ui.art("role",Rect2(1018,116,33,33))
	ui.label(1083,144,"敌军",23,ui.PAPER,true)
	ui.draw_line(Vector2(1129,107),Vector2(1129,160),ui.BRONZE,1.6)
	var step=minf(78.,268./enemies.size())
	for j in enemies.size():
		var id=enemies[j]
		var size=minf(63.,step-6.)*(.66+.34*smoothstep(.12+j*.06,.36+j*.06,age))
		var center=Vector2(1271+(j-(enemies.size()-1)*.5)*step,133)
		var r=Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size)
		var hit=Rect2(r.position+Vector2(0,dy),r.size)
		ui.boxes["intel_%d"%id]=hit
		ui.portrait_frame(r,hit.has_point(ui.mouse) and not ui.game.settings_open,id)
	ui.draw_set_transform(Vector2.ZERO)
