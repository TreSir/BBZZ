extends "res://scripts/unit_art.gd"

# Standalone viewer. All poses, effects, impacts and audio use the same clock.
const HIT=1.48
const END=3.15
const RAIL=Rect2(38,718,1524,34)
const SHOTS=[
	# Zoom, attack position, target position, target unit, skill cue.
	[4.9,-17.,41.,4,"scurry"],
	[2.95,-77.,73.,9,"frost_lance"],
	[3.,-163.,163.,5,"volley"],
	[3.55,61.,131.,6,"shade_cut"],
	[3.55,-89.,35.,4,"lily_bloom"],
	[2.48,-49.,72.,7,"glacier_quake"]
]
@onready var land=$Backdrop
@onready var stage=$Stage
@onready var actors=$Stage/Actors
@onready var ground=$Stage/Ground
@onready var front=$Stage/Foreground
@onready var fx=$Skills
@onready var sound=$Sound
var hero
var target
var extras=[]
var mode=0
var unit=4
var origin:Vector2
var goal:Vector2
var flight:float
var elapsed=0.
var clock=0.
var paused=false
var slow=false
var cycling=true
var dragging=false
var resume_after_seek=false
var buttons={}

func _ready():
	get_window().title="暴兵战争  ·  兵种技能鉴赏"
	Engine.max_fps=144
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	land.pan(1040.)
	land.reset_field(1)
	var config=ConfigFile.new()
	config.load("user://audio.cfg")
	var level=float(config.get_value("audio","volume",100))*.01
	sound.enabled=not config.get_value("audio","mute",false) and level>0.
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"),linear_to_db(level))
	ground.draw.connect(paint.bind(ground,true))
	front.draw.connect(paint.bind(front,false))
	restart(0)

func fighter(id:int,feet:Vector2,facing:int,tint:Color):
	var actor=Characters.SETS[id].model.instantiate()
	actors.add_child(actor)
	actor.position=feet
	actor.scale=Vector2(facing,1.)*float(Rules.UNITS[id].size)/600.
	actor.modulate=tint
	return actor

func restart(which:int):
	sound.stop_all()
	sound.freeze(false)
	dragging=false
	paused=false
	if which!=mode or not hero:
		mode=which
		unit=mode+4
		for actor in actors.get_children():actor.free()
		extras.clear()
		var shot=SHOTS[mode]
		stage.scale=Vector2.ONE*shot[0]
		origin=Vector2(shot[1],0.)
		goal=Vector2(shot[2],0.)
		flight=(goal.x-origin.x)/835.+.06
		var tint=Color(.78,.8,.88)
		match unit:
			4:
				extras.append(fighter(4,Vector2(-114,-15),1,tint))
				extras.append(fighter(4,Vector2(-66,11),1,tint))
			7:extras.append(fighter(4,Vector2(-36,-17),-1,tint))
			8:extras.append(fighter(5,Vector2(105,-18),1,tint))
			9:extras.append(fighter(4,Vector2(119,-18),-1,tint))
		target=fighter(shot[3],goal,1 if unit==8 else -1,tint)
		hero=fighter(unit,origin,1,Color.WHITE)
	pose(0.)

func cue(key:String,at:float,t:float):
	if elapsed<at and t>=at:sound.play(key)

func _process(delta):
	if paused or dragging:return
	var dt=minf(delta,.05)*(.35 if slow else 1.)
	clock+=dt
	var t=elapsed+dt
	if t>=END:
		restart((mode+1)%SHOTS.size() if cycling else mode)
		return
	cue("step",.28,t)
	cue(SHOTS[mode][4],HIT-.32 if unit==7 else HIT,t)
	if unit==6:
		for i in 3:cue("pierce",HIT+flight+i*.105,t)
	if unit==7:cue("knife",HIT,t)
	pose(t)

# Seek complete rigs so the display can be paused and scrubbed in either direction.
func animate(actor,clip:String,t:float):
	var player=actor.get_node("AnimationPlayer")
	if player.assigned_animation!=clip:player.play(clip)
	player.pause()
	player.seek(fposmod(t,player.current_animation_length),true)

func recoil(actor,feet:Vector2,t:float,push:float):
	actor.position=feet+Vector2(push*smoothstep(0.,.32,t),-push*.19*sin(PI*clampf(t/.32,0.,1.)))
	if t>=0. and t<.32:
		animate(actor,"hurt",t)
	else:animate(actor,"idle",elapsed+.55)
	actor.modulate=Color(.78,.8,.88).lerp(Color(1.6,1.2,1.),1.-smoothstep(0.,.14,t) if t>=0. else 0.)

func pose(t:float):
	elapsed=t
	RenderingServer.global_shader_parameter_set("battle_clock",clock)
	land.pose_crystals(clock)
	var age=t-HIT
	var wind=float(Rules.UNITS[unit].wind)
	var force=smoothstep(-wind-.15,0.,age)*(1.-smoothstep(.28,.94,age))
	land.modulate=Color(.82,.86,.96).lerp(Color(.51,.54,.68),force)
	stage.position=Vector2(782,535) if unit==9 else Vector2(800,598)
	if unit==9 and age>0.:
		stage.position+=Vector2(sin(age*81.),sin(age*98.))*9.*(1.-smoothstep(0.,.35,age))
	var start=Vector2(-118.,0.) if unit==7 else origin
	var stride=float(Rules.UNITS[unit].speed)*.38
	hero.position=start-Vector2(stride*(1.-smoothstep(.08,.78,t)),0.)
	if unit==7 and age>=-.32:
		hero.position=start.lerp(origin,smoothstep(-.32,-.19,age))
	if absf(age)<wind:
		var duration=hero.get_node("AnimationPlayer").get_animation("special").length
		animate(hero,"special",duration*(age+wind)/(wind*2.))
	elif t>.08 and t<.78:animate(hero,"walk",.38*smoothstep(.08,.78,t))
	else:animate(hero,"idle",t)
	for i in extras.size():animate(extras[i],"idle",t+.25+i*.49)
	match unit:
		6:
			var impact=age-flight
			var last=clampi(floori(impact/.105),0,2)
			recoil(target,goal+Vector2(last*3.,0.),impact-last*.105,4.)
		8:animate(target,"idle",t+.64)
		9:
			recoil(target,goal,age,54.)
			recoil(extras[0],Vector2(119,-18),age-.06,78.)
		_:recoil(target,goal,age,9.)
	# Return to the starting positions during the short intermission.
	var reset=smoothstep(END-.47,END,t)
	hero.position=hero.position.lerp(start-Vector2(stride,0.),reset)
	target.position=target.position.lerp(goal,reset)
	if unit==9:extras[0].position=extras[0].position.lerp(Vector2(119,-18),reset)
	ground.queue_redraw()
	front.queue_redraw()
	queue_redraw()

func paint(c,under:bool):
	var u=elapsed-HIT
	var h=Rules.UNITS[SHOTS[mode][3]].size
	if under:
		fx.feathers.clear_back()
		fx.vfx.clear_back()
		for actor in actors.get_children():
			var radius=actor.scale.y*210.
			c.draw_set_transform(actor.position,0.,Vector2(1.,.23))
			c.draw_circle(Vector2.ZERO,radius,Color("21163752"),true,-1.,true)
			c.draw_circle(Vector2.ZERO,radius*.63,Color("20163650"),true,-1.,true)
			c.draw_set_transform(Vector2.ZERO)
		if unit==6:
			fx.WindFeather.draw_bow(fx,c,hero.position,1,1.+u/Rules.UNITS[unit].wind,true,true)
	else:
		fx.feathers.clear_front()
		fx.vfx.clear_front()
		fx.windup(c,unit,hero.position,1,1.+u/Rules.UNITS[unit].wind,true)
	match unit:
		4:fx.paint_skill(c,"club",origin,goal,u,.28,1,2,h,under)
		5:fx.paint_skill(c,"lance",origin,goal,u,.4,1,1,h,under)
		6:
			for i in 3:
				var age=u-.105*i
				fx.paint_skill(c,"arrow",origin,goal,age,flight,1,i+1,h,under)
				fx.paint_skill(c,"feather",origin,goal,age-flight,.26,1,0,h,under)
				if i==2:fx.paint_skill(c,"pinions",origin,goal,age-flight,.43,1,0,h,under)
		7:
			fx.paint_skill(c,"blink",Vector2(-118,0),origin,u+.32,.45,1,1,h,under)
			fx.paint_skill(c,"knife",origin,goal,u,.36,1,1,h,under)
		8:
			fx.paint_skill(c,"bloom",origin,goal,u,.83,1,1,h,under)
			fx.paint_skill(c,"bloom",origin,extras[0].position,u-.06,.83,1,1,95.,under)
		9:fx.paint_skill(c,"stomp",origin,goal,u,fx.Mammoth.STOMP_TIME,1,1,h,under)

func button(key:String,r:Rect2,caption:String,active=false):
	buttons[key]=r
	plate(r,OCEAN if active else LEATHER,10.,3.,r.has_point(get_local_mouse_position()))
	label(r.get_center().x,r.get_center().y+8,caption,22,PEARL,true,true,3)

func _draw():
	var pt=get_local_mouse_position()
	art("skill_%d"%unit,Rect2(34,30,91,91))
	label(139,68,Rules.UNITS[unit].name+"   ·   "+Rules.SKILLS[unit],35,PEARL,false,true,8)
	label(141,107,Rules.UNITS[unit].desc,23,LIGHT,false,true,6)
	plate(Rect2(-10,715,1620,198),TIMBER)
	var knob=Vector2(RAIL.position.x+RAIL.size.x*elapsed/END,735.)
	draw_line(Vector2(38.,735.),Vector2(1562.,735.),COAL,10.)
	draw_line(Vector2(38.,735.),knob,AQUA,4.)
	jewel(knob,10.,PEARL)
	for i in 6:
		var slot=Rect2(391.+i*145,752,94,94)
		var area=slot.grow_individual(12.,0.,12.,45.)
		buttons[i]=area
		portrait_frame(slot,i==mode or area.has_point(pt),4+i)
		label(slot.get_center().x,879,Rules.UNITS[4+i].name,21,AQUA if mode==i else LIGHT,true,true,4)
	button("cycle",Rect2(41,765,240,47),"自动轮播" if cycling else "单招循环",cycling)
	button("weather",Rect2(41,828,240,47),land.backdrop_label(),land.terrain!="snow")
	button("speed",Rect2(1319,765,114,47),"0.35×" if slow else "1×",slow)
	button("pause",Rect2(1445,765,114,47),"继续" if paused else "暂停",paused)
	button("replay",Rect2(1319,828,240,47),"重播")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if at(pt)!=null or RAIL.has_point(pt) else Input.CURSOR_ARROW)

func at(point):
	for key in buttons:
		if buttons[key].has_point(point):return key
	return null

func handle(key):
	if key is int:
		cycling=false
		restart(key)
	match key:
		"replay":restart(mode)
		"pause":
			paused=not paused
			sound.freeze(paused)
		"speed":slow=not slow
		"cycle":cycling=not cycling
		"weather":
			land.next_backdrop()
			fx.spring=land.spring
			pose(elapsed)
	queue_redraw()

func _input(ev):
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode>=KEY_1 and ev.keycode<=KEY_6:handle(ev.keycode-KEY_1)
		if ev.keycode==KEY_SPACE:restart(mode)
		if ev.keycode==KEY_P:handle("pause")
		if ev.keycode==KEY_ESCAPE:get_tree().quit()
	var pt=get_local_mouse_position()
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT:
		if ev.pressed and RAIL.has_point(pt):
			dragging=true
			resume_after_seek=not paused
			sound.stop_all()
		elif ev.pressed:handle(at(pt))
		elif dragging:
			dragging=false
			paused=not resume_after_seek
			sound.freeze(paused)
	if dragging:pose(END*clampf((pt.x-RAIL.position.x)/RAIL.size.x,0.,1.))
	if ev is InputEventMouseMotion:queue_redraw()
