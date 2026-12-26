extends Node2D
const Poses=preload("res://scripts/poses.gd")
const RULES=preload("res://scripts/battle.gd")
const OWL=preload("res://scripts/owl.gd")
const Characters=preload("res://scripts/character_catalog.gd")
var rig
var animator
# Blend on simulation time. The animation player is sampled by distance, even at 2x.
var wolf_joints:Array[Node]
var wolf_from:Array[Transform2D]
var wolf_blend=0.
const WOLF_HEIGHT=704.
const WOLF_STRIDE=960.
const COAT=preload("res://fx/coat.gdshader")
var s:RULES.Soldier
var body=Node2D.new()
var art=Sprite2D.new()
var shadow=Sprite2D.new()
var shadow_joint:Bone2D
var shadow_rest:Vector2
static var contact:GradientTexture2D
var h:float
var materials=[]
var mode=-1
var time=0.
var falling=false
var fall_time=.31
var flinch=0.
var transform_time=0.
var dashing=false
var bar=Node2D.new()
func present(alpha:float):
	var goal=Vector2(s.x,s.y)
	position=s.previous.lerp(goal,alpha) if s.previous.distance_squared_to(goal)<4096. else goal
	if dash_fx and dash_fx.visible:dash_fx.present(self,s.age+alpha*RULES.STEP)

var marker:Color
var grow=1.
var dash_fx
var rage_fx
var evolved_at=0.
var last_pose=-1
var last_hp=-1.
var last_barrier=-1.
var last_stun=false
var last_credit=-1
var last_boost=false
var last_grow=0.
var previous=[-1.,false]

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
	art.light_mask=2
	var pack=Characters.SETS[s.type]
	if s.type in [2,10]:
		rig=pack.model.instantiate()
		body.add_child(rig)
		rig.scale=Vector2.ONE*h/(OWL.HEIGHT if s.type==2 else WOLF_HEIGHT)
		animator=rig.get_node("AnimationPlayer")
		animator.pause()
		if s.type==2:
			rig.setup_battle(art.material)
			for part in rig.assembly+[rig.staff.get_node("Art")]:part.light_mask=2
		else:
			wolf_joints=rig.find_children("*","Bone2D")
			for layer in rig.get_children():
				if layer is Polygon2D:
					layer.material=art.material
					layer.light_mask=2
		fall_time=Poses.FALL_TIME
	elif s.type in [0,1,3]:
		# A shared pose atlas replaces a live skeleton in each crowd instance.
		art.texture=pack.battle
		art.hframes=Poses.COLS
		art.vframes=Poses.ROWS
		art.centered=false
		if s.type==0:
			art.offset=-Poses.GOAT_ORIGIN
			art.scale=Vector2.ONE*h/(Poses.GOAT_SCALE*Poses.GOAT_HEIGHT)
		else:
			art.offset=-(Poses.FOX_ORIGIN if s.type==1 else Poses.YETI_ORIGIN)
			art.scale=Vector2.ONE*h/(111. if s.type==1 else 137.7)
		fall_time=Poses.FALL_TIME
	else:
		art.texture=pack.battle
		art.scale=Vector2.ONE*h/art.texture.get_height()
		art.position.y=-h*.48
	setup_shadow(pack)
	sync(0,false)

func setup_shadow(pack):
	if not contact:
		contact=GradientTexture2D.new()
		contact.fill=GradientTexture2D.FILL_RADIAL
		contact.fill_from=Vector2(.5,.5)
		contact.fill_to=Vector2(1.,.5)
		contact.gradient=Gradient.new()
		contact.gradient.offsets=PackedFloat32Array([0.,.44,1.])
		contact.gradient.colors=PackedColorArray([Color("1d27518a"),Color("1723415a"),Color("14193400")])
	# Keep all shadows under the troops, even across neighbouring combat rows.
	body.add_child(shadow)
	shadow.z_as_relative=false
	shadow.z_index=4
	shadow.centered=false
	shadow.material=ShaderMaterial.new()
	shadow.material.shader=preload("res://fx/cast_shadow.gdshader")
	if rig:
		# A soft single silhouette avoids dark seams between overlapping skeletal pieces.
		shadow.texture=pack.illustration
		shadow.scale=Vector2.ONE*h/shadow.texture.get_height()
		shadow_rest=-shadow.texture.get_size()*Vector2(.5,1.12 if s.type==2 else 1.)
		shadow_joint=rig.root_bone if s.type==2 else rig.get_node("Skeleton2D/Spine")
		shadow.material.set_shader_parameter("softness",2.)
	else:
		shadow.texture=art.texture
		shadow.hframes=art.hframes
		shadow.vframes=art.vframes
		shadow.scale=art.scale
		shadow.offset=-art.texture.get_size()*Vector2(.5,.98) if art.centered else art.offset
		art.frame_changed.connect(func():shadow.frame=art.frame)
		shadow.frame=art.frame

func recycle():
	hide()
	if dash_fx:dash_fx.hide()
	if rage_fx:rage_fx.hide()
	s=null

func reuse(unit):
	art.material=materials[0]
	if dash_fx:
		dash_fx.hide()
		dash_fx.waiting=false
	if rage_fx:rage_fx.hide()
	wolf_blend=0.
	s=unit
	falling=false
	flinch=0.
	transform_time=0.
	evolved_at=0.
	dashing=false
	modulate=Color.WHITE
	rotation=0.
	grow=1.
	mode=-1
	last_pose=-1
	flinch=0.
	last_hp=-1.
	time=0.
	previous=[-1.,false]
	for m in materials:
		m.set_shader_parameter("fire",0.)
		m.set_shader_parameter("ice",0.)
		m.set_shader_parameter("flash",0.)
		m.set_shader_parameter("boost",0.)
	bar.show()
	show()
	sync(0.,false)

func launch_dash(victim):
	dashing=true
	if not victim:return
	if not dash_fx:
		dash_fx=preload("res://fx/skills/battle_dash.gd").new()
		add_child(dash_fx)
		dash_fx.setup(art)
	dash_fx.launch(s,victim)

func evolve():
	mode=s.evo
	if mode==0 or s.type!=3:return
	transform_time=.56
	if not rage_fx:
		rage_fx=preload("res://fx/skills/rage.gd").new()
		rage_fx.foot=Vector2.ZERO
		rage_fx.scale=Vector2.ONE*.39
		add_child(rage_fx)
	rage_fx.show()
	art.material=rage_fx.coat

func update_rage():
	var age=maxf(0.,s.age-evolved_at)
	var t=rage_fx.BURST+(age-.28)*2.34
	rage_fx.sample(t)
	rage_fx.coat.set_shader_parameter("flash",maxf(s.flash*6.,rage_fx.burst*.84))
	rage_fx.coat.set_shader_parameter("rally",float(s.buff>0.))
	rage_fx.coat.set_shader_parameter("tint",float(s.team))

func combat_frame(dt,attack):
	# Bake the impact marker onto the first frame where damage has landed.
	# The yeti connects 1/3 into its punch, the fox halfway through the slash.
	flinch=maxf(0.,flinch-dt)
	if last_hp>s.hp and flinch<=0. and s.action<=0.:flinch=Poses.HURT_TIME
	if transform_time>0.:
		transform_time=maxf(0.,.56-(s.age-evolved_at))
		if transform_time>0. and s.action<=0.:
			return Poses.sample(Poses.SPECIAL,Poses.END,1.-transform_time/.56)
	if s.action>0.:
		flinch=0.
		if s.type in [0,1]:
			if s.shield_bash or dashing:return Poses.sample(Poses.SPECIAL,Poses.END,attack)
			return Poses.sample(Poses.ATTACK,Poses.HURT,attack)
		if attack<.5:return Poses.sample(Poses.ATTACK,Poses.ATTACK+10,attack*2.)
		return Poses.sample(Poses.ATTACK+10,Poses.HURT,attack*2.-1.)
	if s.stun>0.:return Poses.HURT+2
	if flinch>0.:return Poses.sample(Poses.HURT,Poses.FALL,1.-flinch/Poses.HURT_TIME)
	if s.walk:
		# Track actual distance traveled, including changes in movement speed.
		var stride_length=72. if s.type==1 else 63.
		if s.type==0:stride_length=Poses.GOAT_STRIDE*h/Poses.GOAT_HEIGHT
		var cycle=fposmod(s.step/(stride_length*.057),1.)
		return Poses.sample(Poses.WALK,Poses.ATTACK,cycle)
	return Poses.sample(Poses.IDLE,Poses.WALK,fposmod(time+s.id*.22,2.4)/2.4)

func set_motion(clip:String,phase:float,dt:=0.):
	if s.type==2:
		rig.pose(clip,phase,s.age,s.id)
	else:
		if animator.assigned_animation!=clip:
			wolf_blend=.10 if dt>0. else 0.
			if wolf_blend>0.:
				wolf_from.clear()
				for joint in wolf_joints:wolf_from.append(joint.transform)
			animator.play(clip)
			animator.pause()
		animator.seek(animator.current_animation_length*phase,true)
		wolf_blend=maxf(0.,wolf_blend-dt)
		if wolf_blend>0.:
			var amount=smoothstep(0.,.10,wolf_blend)
			for i in wolf_joints.size():
				var joint=wolf_joints[i]
				joint.transform=joint.transform.interpolate_with(wolf_from[i],amount)

	# Project torso weight shifts, including the wolf's airborne stride and the owl's hover.
	var shift=shadow_joint.position-shadow_joint.rest.origin
	shadow.offset=shadow_rest+shift*rig.scale/shadow.scale
	if s.type==2:shadow.self_modulate.a=smoothstep(.14,.8,rig.entrance)*.68

func update_rig(dt,attack):
	body.scale=Vector2(s.dir,1.)
	flinch=maxf(0.,flinch-dt)
	if last_hp>s.hp and flinch<=0. and s.action<=0.:flinch=Poses.HURT_TIME
	if s.action>0.:
		flinch=0.
		set_motion("attack",attack,dt)
	elif s.stun>0.:set_motion("hurt",.34,dt)
	elif flinch>0.:set_motion("hurt",1.-flinch/Poses.HURT_TIME,dt)
	elif s.walk:
		set_motion("walk",fposmod(time/1.2 if s.type==2 else s.step/(WOLF_STRIDE*h/WOLF_HEIGHT*.057),1.),dt)
	else:
		set_motion("idle",fposmod((time+s.id*.24)/(OWL.PERIOD if s.type==2 else 2.67),1.),dt)

func sync(dt,boosted):
	if falling:return
	# A diagonal approach can finish several ticks before the attack starts.
	if dash_fx and dash_fx.waiting and s.pending and s.target:
		launch_dash(s.target.get_ref())
	if mode!=s.evo:evolve()
	if rage_fx and mode==1:update_rage()
	time+=dt
	position=Vector2(s.x,s.y)
	z_index=100+int(s.y)*2
	bar.z_index=1800+int(s.y*.2)
	var attack=clampf(1.-s.action/(RULES.UNITS[s.type].wind*2.),0,1)
	grow=move_toward(grow,1.20 if s.evo else (1.0+.06*minf(1.,s.credit) if s.type==3 else 1.),dt*.55)
	art.material.set_shader_parameter("feet",Vector3(s.x,s.y,h*grow))
	if rig:update_rig(dt,attack)
	elif s.type in [0,1,3]:
		# Foot placement, weight transfer and the weapon arc are already in the rig.
		body.scale=Vector2(s.dir,1.)*grow
		var pose=combat_frame(dt,attack)
		if dashing and s.action<=0. and not s.pending:dashing=false
		if pose!=last_pose:
			art.frame=pose
			last_pose=pose
	else:
		body.scale=Vector2(s.dir,1.)
	if s.flash!=previous[0] or boosted!=previous[1]:
		previous=[s.flash,boosted]
		for m in materials:
			m.set_shader_parameter("flash",s.flash*8)
			m.set_shader_parameter("boost",float(boosted))
	if last_hp!=s.hp or last_barrier!=s.barrier or boosted or last_boost or s.stun>0 or last_stun or last_grow!=grow or last_credit!=s.credit:
		bar.queue_redraw()
		last_hp=s.hp
		last_barrier=s.barrier
		last_stun=s.stun>0
		last_boost=boosted
		last_grow=grow
		last_credit=s.credit

func _draw():
	var width=h*(.71 if s.type==9 else .52)
	draw_texture_rect(contact,Rect2(-width,-h*.116,width*2,h*.232),false,Color(1,1,1,.4 if s.type==2 else 1.))
	draw_set_transform(Vector2.ZERO,0,Vector2(1,.21))
	draw_arc(Vector2.ZERO,h*.43,0,TAU,40,Color(marker,.57),2.3,true)
	draw_set_transform(Vector2.ZERO)
func draw_bar():
	var y=-h*grow-10
	if s.type==0:y-=5 # Keep the horn tips clear at the top of the stride.
	if s.type==2:y-=18
	bar.draw_rect(Rect2(-24,y,48,7),Color("1b243a"))
	var tip=-29 if not s.team else 29
	bar.draw_colored_polygon([Vector2(tip-5,y-1),Vector2(tip+5,y-1),Vector2(tip,y+8)],marker)
	bar.draw_rect(Rect2(-22,y+1.5,44*maxf(0.,s.hp/s.cap),4),marker)
	if s.barrier>0.:
		bar.draw_rect(Rect2(-23,y+7,46,4),Color("12345a"))
		bar.draw_rect(Rect2(-22,y+7,44*s.barrier/s.barrier_max,3),Color("99fbff"))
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
	if dash_fx:dash_fx.hide()
	if rage_fx:rage_fx.hide()
	if rig:
		art.material.set_shader_parameter("flash",0.)
		set_motion("fall",0.)
	elif s.type in [0,1,3]:
		art.material.set_shader_parameter("flash",0.)
		art.frame=Poses.FALL

func fade(progress):
	if rig:
		set_motion("fall",progress)
		modulate.a=1.-smoothstep(.62,1.,progress)
		return
	if s.type in [0,1,3]:
		art.frame=Poses.sample(Poses.FALL,Poses.SPECIAL,progress)
		modulate.a=1.-smoothstep(.64,1.,progress)
		return
	position=Vector2(s.x-s.dir*39*progress,s.y)
	rotation=-s.dir*.75*progress
	modulate.a=1.-progress
