extends Node2D
const RULES=preload("res://scripts/battle.gd")
const FOX=preload("res://art/Fox_poses.png")
const YETI=preload("res://art/Yeti_poses.png")
const ATLAS=preload("res://art/army.png")
const COAT=preload("res://fx/coat.gdshader")
const NEW_ART=[preload("res://art/mouse.png"),preload("res://art/stag.png"),preload("res://art/rabbit.png"),preload("res://art/ferret.png"),preload("res://art/sheep.png"),preload("res://art/mammoth.png")]
var s:RULES.Soldier
var body=Node2D.new()
var art=Sprite2D.new()
var h:float
var materials=[]
var mode=-1
var time=0.
var walk_blend=0.
var falling=false
var bar=Node2D.new()
func present(alpha:float):
	var goal=Vector2(s.x,s.y)
	position=s.previous.lerp(goal,alpha) if s.previous.distance_squared_to(goal)<4096. else goal

var marker:Color
var grow=1.
var halo
var sparks
var last_pose=-1
var last_hp=-1.
var last_stun=false
var last_credit=-1
var last_boost=false
var last_grow=0.
var previous=[-1.,false]

static func crop(kind):
	return Rect2(10,78,756,828) if kind==0 else Rect2(790,145,740,756)
func material_for(head):
	var m=ShaderMaterial.new()
	m.shader=COAT
	m.set_shader_parameter("tint",float(s.team))
	m.set_shader_parameter("tuft",float(head))
	m.set_shader_parameter("offset",s.id*.63)
	materials.append(m)
	return m

func setup(unit):
	s=unit
	marker=Color("ff514b") if s.team else Color("27aaff")
	z_index=100+int(s.y)*2
	h=RULES.UNITS[s.type].size
	add_child(body)
	add_child(bar)
	bar.z_as_relative=false
	bar.z_index=1800+int(s.y*.2)
	bar.draw.connect(draw_bar)
	body.add_child(art)
	art.material=material_for(false)
	if s.type==0 or s.type==2:
		art.texture=ATLAS
		art.region_enabled=true
		art.region_rect=crop(s.type)
		art.region_filter_clip_enabled=true
		art.scale=Vector2.ONE*h/art.region_rect.size.y
		art.position.y=-h*.5
	elif s.type==1 or s.type==3:
		# A shared pose atlas replaces a live skeleton in each crowd instance.
		art.texture=FOX if s.type==1 else YETI
		art.hframes=10
		art.vframes=11
		art.centered=false
		art.offset=Vector2(-118 if s.type==1 else -151,-205)
		art.scale=Vector2.ONE*h/(126. if s.type==1 else 137.7)
	else:
		art.texture=NEW_ART[s.type-4]
		art.scale=Vector2.ONE*h/art.texture.get_height()
		art.position.y=-h*.48
	sync(0,false)

func recycle():
	hide()
	if halo:
		halo.hide()
		sparks.emitting=false
		sparks.hide()
	s=null

func reuse(unit):
	s=unit
	falling=false
	modulate=Color.WHITE
	rotation=0.
	grow=1.
	mode=-1
	last_pose=-1
	last_hp=-1.
	time=0.
	walk_blend=0.
	previous=[-1.,false]
	for m in materials:
		m.set_shader_parameter("fire",0.)
	bar.show()
	show()
	sync(0.,false)

func evolve():
	mode=s.evo
	if mode==0:return
	for m in materials:
		m.set_shader_parameter("fire" if mode==1 else "ice",1.)
	if halo:
		halo.show()
		sparks.show()
		sparks.restart()
		sparks.emitting=true
		return
	halo=ColorRect.new()
	halo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	halo.size=Vector2(188,207)
	halo.position=Vector2(-94,-188)
	halo.z_as_relative=false
	halo.z_index=5
	halo.material=ShaderMaterial.new()
	halo.material.shader=preload("res://fx/aura.gdshader")
	halo.material.set_shader_parameter("cold",float(mode==2))
	halo.material.set_shader_parameter("shift",float(s.id))
	add_child(halo)
	sparks=CPUParticles2D.new()
	add_child(sparks)
	sparks.z_index=26
	sparks.position=Vector2(0,-30)
	sparks.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents=Vector2(60,28)
	sparks.amount=14
	sparks.lifetime=.87
	sparks.direction=Vector2.UP
	sparks.spread=18.
	sparks.gravity=Vector2(0,-45)
	sparks.initial_velocity_min=70.
	sparks.initial_velocity_max=202.
	sparks.scale_amount_min=2.
	sparks.scale_amount_max=6.
	sparks.angular_velocity_max=190.
	var ramp=Gradient.new()
	ramp.colors=PackedColorArray([Color("fff8be"),Color("ff6724") if mode==1 else Color("44dfff"),Color(1,1,1,0)])
	sparks.color_ramp=ramp
	sparks.emitting=true

func sync(dt,boosted):
	if falling:return
	if mode!=s.evo:evolve()
	time+=dt
	position=Vector2(s.x,s.y)
	z_index=100+int(s.y)*2
	bar.z_index=1800+int(s.y*.2)
	var attack=clampf(1.-s.action/(RULES.UNITS[s.type].wind*2.),0,1)
	var lunge=sin(attack*PI)
	walk_blend=move_toward(walk_blend,1. if s.walk else 0.,dt*9.)
	var stride=sin(s.step)*walk_blend if s.type<4 else 0.
	grow=move_toward(grow,1.20 if s.evo else (1.0+.06*minf(1.,s.credit) if s.type==3 else 1.),dt*.55)
	if s.type>=4:lunge=0.
	body.scale=Vector2(s.dir*(1.+lunge*.06),1.+.022*sin(time*4+s.id)-lunge*.05)*grow
	if s.type>=4:body.scale=Vector2(s.dir,1.)
	body.position=Vector2(s.dir*lunge*(14 if s.type==0 else 6),-absf(stride)*6)
	body.rotation=s.dir*(stride*.09+lunge*(.22 if s.type==0 else .07))
	if s.type==2:body.position.y+=-13+sin(time*4.+s.id)*6-14*lunge
	if s.type==1 or s.type==3:
		var pose=int(fposmod(time+s.id*.22,2.4)*25.)
		if s.action>0:
			pose=80+mini(29,int((.8*attack if attack<.5 else .4+(attack-.5)*1.6)*25.))
		elif walk_blend>.35 and s.type==3:pose=60+int(fposmod(s.step*.1273,.8)*25.)
		if pose!=last_pose:
			art.frame=pose
			last_pose=pose
	if s.flash!=previous[0] or boosted!=previous[1]:
		previous=[s.flash,boosted]
		for m in materials:
			m.set_shader_parameter("flash",s.flash*8)
			m.set_shader_parameter("boost",float(boosted))
	if last_hp!=s.hp or boosted or last_boost or s.stun>0 or last_stun or last_grow!=grow or last_credit!=s.credit:
		bar.queue_redraw()
		last_hp=s.hp
		last_stun=s.stun>0
		last_boost=boosted
		last_grow=grow
		last_credit=s.credit

func _draw():
	draw_set_transform(Vector2(0,0),0,Vector2(1,.21))
	draw_circle(Vector2.ZERO,h*.43,Color(.06,.12,.29,.31))
	draw_arc(Vector2.ZERO,h*.43,0,TAU,40,Color(marker,.85),4,true)
	draw_set_transform(Vector2.ZERO)
func draw_bar():
	var y=-h*grow-10
	if s.type==2:y-=18
	bar.draw_rect(Rect2(-24,y,48,7),Color("1b243a"))
	var tip=-29 if not s.team else 29
	bar.draw_colored_polygon([Vector2(tip-5,y-1),Vector2(tip+5,y-1),Vector2(tip,y+8)],marker)
	bar.draw_rect(Rect2(-22,y+1.5,44*maxf(0.,s.hp/s.cap),4),marker)
	if s.buff>0:bar.draw_rect(Rect2(-22,y-3,44*s.buff/5.,2.5),Color("ffcb56"))
	if s.type==3:
		for i in 2:
			bar.draw_circle(Vector2(-5+10*i,y-7),4.3,Color("392636"))
			bar.draw_circle(Vector2(-5+10*i,y-7),3.1,Color("ffb23d" if s.credit>i else "705568"))
	if s.stun>0:
		for i in 3:bar.draw_circle(Vector2(12*sin(time*8+i*2.1),y-9+3*cos(time*8+i*2.1)),3,Color.GOLD)
func fall():
	falling=true
	bar.hide()

func fade(progress):
	position=Vector2(s.x-s.dir*39*progress,s.y)
	rotation=-s.dir*.75*progress
	modulate.a=1.-progress