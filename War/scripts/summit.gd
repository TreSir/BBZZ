extends Node2D

# Title scene in the same 1600 x 900 design space as the menu.
const SETS=preload("res://scripts/character_catalog.gd").SETS
const START=Rect2(134,625,410,98)
const KEYS=[Vector2(1535,63),Vector2(1535,144)]
const PAPER=Color("fff3d5")
const ANCHOR=Vector2(928,272)
const LAND=.76
const FINAL=1.68
var camera=Node2D.new()
var pass_art=Sprite2D.new()
var logo=Sprite2D.new()
var stroke=ColorRect.new()
var ground=Node2D.new()
var wind=Node2D.new()
var coat=Node2D.new()
var yeti
var belly:Bone2D
var leap_pose:AnimationPlayer
var blade:ShaderMaterial
var fox
var owl
var age:=0.
var seen:=false
var aim=Vector2.ZERO
var focus:=0.
var shake:=true
var air:=true
var caption=Node2D.new()

func setup(ui):
	name="Summit"
	z_index=-240
	ui.add_child(self)
	hide()
	add_child(camera)
	pass_art.texture=preload("res://art/ui/brand/summit.png")
	pass_art.centered=false
	pass_art.scale=Vector2(1640,923)/pass_art.texture.get_size()
	pass_art.position=Vector2(-20,-12)
	pass_art.material=ShaderMaterial.new()
	pass_art.material.shader=preload("res://fx/title_palette.gdshader")
	camera.add_child(pass_art)
	camera.add_child(ground)
	ground.draw.connect(draw_ground)
	yeti=hero(3,6)
	owl=hero(2,45)
	fox=hero(1,78)
	belly=yeti.get_node("Skeleton2D/root/belly")
	leap_pose=yeti.get_node("AnimationPlayer")
	leap_pose.pause()
	fox.get_node("AnimationPlayer").callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	owl.get_node("AnimationPlayer").callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	owl.set_process(false)
	var sword=fox.get_node("Skeleton2D/root/hip/chest/bladeArm/bladeHand/blade/Art")
	blade=ShaderMaterial.new()
	blade.shader=preload("res://fx/title_steel.gdshader")
	sword.material=blade
	camera.add_child(wind)
	wind.z_index=115
	wind.draw.connect(draw_air)
	add_child(logo)
	logo.texture=preload("res://art/ui/brand/brush.png")
	logo.material=ShaderMaterial.new()
	logo.material.shader=preload("res://fx/title_ink.gdshader")
	logo.z_index=130
	add_child(coat)
	coat.z_index=131
	stroke.size=Vector2(481,130)
	stroke.position=-stroke.size*.5
	stroke.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stroke.material=ShaderMaterial.new()
	stroke.material.shader=preload("res://fx/title_stroke.gdshader")
	coat.add_child(stroke)
	coat.add_child(caption)
	caption.draw.connect(draw_caption.bind(ui))
	process_mode=Node.PROCESS_MODE_DISABLED

func hero(id:int,depth:int):
	var actor=SETS[id].model.instantiate()
	camera.add_child(actor)
	actor.z_index=depth
	var player=actor.get_node("AnimationPlayer")
	player.play("idle")
	player.advance(0.)
	return actor

func enter(replay:=false):
	show()
	process_mode=Node.PROCESS_MODE_INHERIT
	age=FINAL+1. if seen and not replay else 0.
	seen=true
	focus=0.
	aim=Vector2.ZERO
	fox.get_node("AnimationPlayer").play("walk" if age<LAND else "idle")
	fox.get_node("AnimationPlayer").seek(0.,true)
	owl.entrance=1.
	stage()

func leave():
	hide()
	process_mode=Node.PROCESS_MODE_DISABLED

func advance(ui,dt):
	if not visible:return
	var game=ui.game
	if game.settings_open:return
	air=game.land.ambience
	shake=game.shake
	var old=age
	age+=minf(dt,.05)
	if not game.transition.active:
		var target=Vector2.ZERO if ui.mouse==Vector2.ZERO else (ui.mouse/Vector2(800,450)-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)
		aim=aim.lerp(target,1.-exp(-dt*4.3))
		focus=move_toward(focus,1. if START.has_point(ui.mouse) else 0.,dt*6.5)
		if old<LAND and age>=LAND:game.sfx.play("stomp",-5.)
		if old<1.04 and age>=1.04:game.sfx.play("dash",-7.)
	stage(age-old)
	ui.queue_redraw()

func land_pose(t:float):
	# Evaluate the authored pose first so offsets never accumulate across frames.
	leap_pose.seek(fposmod(age,leap_pose.current_animation_length),true)
	if t>.79:return
	var reach=1.-smoothstep(-.09,.09,t)
	var dip=sin(19.*t)*exp(-7.3*t) if t>0. else 0.
	var follow=sin(15.*t)*exp(-5.2*t) if t>0. else 0.
	belly.position.y+=42.*dip
	belly.rotation+=.12*dip
	belly.get_node("head").rotation+=.19*follow-.07*reach
	belly.get_node("head").position.y+=14.*follow
	belly.get_node("other").rotation-=.59*reach-.16*follow
	belly.get_node("fist").rotation+=.38*reach-.31*follow
	belly.get_node("fist/nearElbow").rotation-=.32*reach+.25*dip
	belly.get_node("../left").rotation+=.31*reach
	belly.get_node("../right").rotation-=.13*reach

func stage(dt:=0.):
	var zoom=1.+.65*pow(1.-smoothstep(0.,1.16,age),2.)
	var impact=maxf(0.,age-LAND)
	var jolt=sin(impact*52.)*exp(-impact*12.) if shake else 0.
	camera.scale=Vector2.ONE*zoom
	camera.position=ANCHOR*(1.-zoom)-aim*Vector2(10,6)+Vector2(0,9.*jolt)
	pass_art.material.set_shader_parameter("seconds",age)
	# The leap accelerates into the powder. Both feet stay on the ledge during recoil.
	var leap=clampf((age-.14)/(LAND-.14),0.,1.)
	land_pose(age-LAND)
	yeti.position=Vector2(1263+255.*pow(1.-leap,2.),682.-1050.*(1.-leap*leap))-aim*Vector2(7,3)
	yeti.scale=Vector2(-1.,1.)*SETS[3].preview_scale*1.54
	yeti.rotation=-.21*(1.-leap)
	var dash=clampf((age-.54)/.60,0.,1.)
	var player=fox.get_node("AnimationPlayer")
	if dash>.77 and player.assigned_animation!="idle":player.play("idle",.14)
	player.advance(dt)
	blade.set_shader_parameter("seconds",age)
	fox.position=Vector2(1012.+1040.*pow(1.-dash,1.5),747.-48.*sin(PI*dash))-aim*Vector2(14,5)
	fox.rotation=-.19*sin(PI*dash)
	fox.scale=Vector2(-1.,1.)*SETS[1].preview_scale*1.035
	var flight=1.-smoothstep(.34,1.39,age)
	owl.player.seek(fposmod(age,owl.PERIOD),true)
	owl.update_magic(.57*sin(age*1.15)-.21,0.,0.)
	owl.staff.position.y+=88.
	owl.position=Vector2(1383.+453.*flight,803.-405.*flight+7.*sin(age*2.))-aim*Vector2(17,5)
	owl.scale=Vector2(-1.,1.)*SETS[2].preview_scale*.94
	owl.rotation=.3*flight
	var hit=1.-smoothstep(.73,1.32,age)
	logo.position=Vector2(335.-44.*hit,331.+20.*hit)-aim*Vector2(3,2)
	logo.scale=Vector2.ONE*(.381+.042*hit)
	logo.material.set_shader_parameter("seconds",age)
	var arrival=1.-smoothstep(1.06,1.49,age)
	coat.position=START.get_center()+Vector2(0.,26.*arrival-3.*focus)
	coat.scale=Vector2.ONE*(1.+.051*focus-.05*arrival)
	coat.modulate.a=1.-arrival
	stroke.material.set_shader_parameter("seconds",age)
	stroke.material.set_shader_parameter("focus",focus)
	caption.queue_redraw()
	ground.queue_redraw()
	wind.queue_redraw()

func shadow(at:Vector2,w:float,h:float,strength:float):
	if strength<=.01:return
	for i in 4:
		var f=1.-i*.19
		ground.draw_set_transform(at+Vector2(-w*.12*f,0),-.043,Vector2(1.,h/w))
		ground.draw_circle(Vector2.ZERO,w*f,Color("153360",strength*(.12+.048*i)),true,-1.,true)
	ground.draw_set_transform(Vector2.ZERO)

func draw_ground():
	shadow(Vector2(yeti.position.x,673.),209.,28.,smoothstep(.52,LAND,age))
	shadow(Vector2(fox.position.x,743.),145.,20.,smoothstep(.74,1.12,age))
	shadow(Vector2(owl.position.x,778.),103.,19.,smoothstep(.8,1.38,age)*.66)
	for i in 6:
		var t=fposmod(age*.054+.035*i,1.)
		var p=Vector2(628.+t*578.,172.+58.*sin(PI*t)+i*5.-absf(i-3)*19.)
		var span=6.+i%3*2.
		var wing=sin(age*5.6+i*1.3)*span*.55
		var col=Color("193549",smoothstep(.07,.25,t)*(1.-smoothstep(.59,.93,t)))
		for side in [-1,1]:
			ground.draw_colored_polygon([p+Vector2(0,1.6),p+Vector2(side*span*.42,wing*.62-2.),p+Vector2(side*span,wing),p+Vector2(side*span*.48,wing*.62+.35)],col)

func spray(center:Vector2,t:float,n:int,drift:float):
	if t<0. or t>.91:return
	for i in n:
		var life=.39+.5*fposmod(i*.618,1.)
		var u=t/life
		if u>=.94:continue
		var vx=sin(i*16.3)*347.+drift
		var p=center+Vector2(vx*(.24+t),-478.*t*(life-t)+sin(i)*11.)
		var a=Vector2(5.+i%9,0.).rotated(i*2.+t*6.)*(1.-u)
		var b=a.orthogonal()*.52
		wind.draw_primitive([p-a,p+b,p+a,p-b],[Color("f2fcff",1.-u*u)],[])

func draw_air():
	spray(Vector2(yeti.position.x,666),age-LAND,74,0.)
	spray(Vector2(fox.position.x,736),age-.98,46,210.)
	if not air:return
	for i in 111:
		var f=float(i%9)/8.
		var vx=48.+96.*f
		var p=Vector2(fposmod(i*548.3-age*vx+44.*sin(age*.8+i),1780.)-80.,fposmod(i*73.62+age*(25.+35.*f),980.)-45.)
		p-=aim*27.*f
		var a=Vector2(1.+f*f*4.,0.).rotated(.23*sin(age+i)-.38)
		var b=a.orthogonal()*.49
		var opacity=(.42+.29*sin(age*1.86+i))*(.7+.3*f)
		wind.draw_primitive([p-a,p+b,p+a,p-b],[Color("fffcf2",opacity)],[])

func draw_caption(ui):
	var f=ui.bold
	var text="开始游戏"
	var size=44
	var w=f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var at=Vector2(-w*.5-14,15)
	caption.draw_string_outline(f,at+Vector2(0,3),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color("8a2418"))
	caption.draw_string(f,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,PAPER)
	var x=114.+3.*sin(3.2*age)+9.*focus
	for i in 2:
		var p=Vector2(x-i*15.,-2)
		caption.draw_colored_polygon([p+Vector2(-9,-13),p+Vector2(10,0),p+Vector2(-9,13),p+Vector2(-2,0)],Color(PAPER,1.-i*.46))

func controls(ui):
	ui.boxes["play"]=START
	if age>=FINAL:ui.boxes["replay_title"]=Rect2(129,133,398,379)
	for i in 2:
		var key="settings" if i==0 else "exit"
		var p:Vector2=KEYS[i]
		ui.boxes[key]=Rect2(p-Vector2.ONE*34.,Vector2.ONE*68.)
		var h=ui.focus_amount(key) if not ui.game.settings_open else 0.
		ui.draw_set_transform(p,0.,Vector2.ONE*(1.+.085*h))
		ui.draw_circle(Vector2(0,2),30.,Color("13233466"),true,-1,true)
		ui.draw_circle(Vector2.ZERO,30.,Color("0d2233ed").lerp(Color("b03024"),h),true,-1,true)
		if i==0:
			for j in 8:
				var v=Vector2.from_angle(j*PI*.25+.41*h)
				ui.draw_line(v*10.,v*17.,PAPER,6.,true)
			ui.draw_arc(Vector2.ZERO,10.,0.,TAU,48,PAPER,6.,true)
		else:
			ui.draw_polyline([Vector2(3,-9),Vector2(3,-14),Vector2(-12,-14),Vector2(-12,14),Vector2(3,14),Vector2(3,9)],PAPER,3.6,true)
			ui.draw_line(Vector2(-5,0),Vector2(15,0),PAPER,4.,true)
			ui.draw_polyline([Vector2(8,-8),Vector2(16,0),Vector2(8,8)],PAPER,4.,true)
		ui.draw_set_transform(Vector2.ZERO)
