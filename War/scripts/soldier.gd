extends Node2D
const TowerDepth=preload("res://scripts/skywing.gd")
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
const TECH=200
const TECH_ATLAS={
	0:preload("res://art/characters/00_山羊盾卫/动画/战技.png"),
	4:preload("res://art/characters/04_雪球鼠/动画/战技.png"),
	9:preload("res://art/characters/09_冰川巨象/动画/战技.png")
}
var tech_active=false
var crest:ColorRect
var ghost:Sprite2D
var ailments:=-1
const WISP_SHADER=preload("res://fx/skills/lynx_wisp.gdshader")
const WISP_FLOW=preload("res://fx/skills/yeti/ice_flow.tres")
const WISP_ART=preload("res://art/characters/15_萤灯灵猫/晶光小偶.png")
var ghost_at:float
var s:RULES.Soldier
var body=Node2D.new()
var art=Sprite2D.new()
var shadow=Sprite2D.new()
var shadow_joint:Bone2D
var shadow_rest:Vector2
static var contact:GradientTexture2D
static var ground_ring:GradientTexture2D
static var cast_material:ShaderMaterial
var h:float
var materials=[]
var mode=-1
var time=0.
var falling=false
var fall_time:=.80
var defeat
const DEFEAT=preload("res://fx/defeat.gd")
var flinch=0.
var transform_time=0.
var dashing=false
var stride_length=63.
var idle_period=2.4
var bar=Node2D.new()
var damage_age:=10.
var trailing_hp:=0.
var inspected:=false
var priority:=0
var crowded_out:=false
var recoil:=0.
var incoming:=1.
var last_bar_alpha:=0.
var last_trail:=0.
var last_priority:=0
var density:=0.
func set_density(value:float):
	if absf(value-density)<.035 and not (value==0. and density>0.):return
	density=value
	for mat in materials:mat.set_shader_parameter("crowd",density)

func bar_y():
	return -h*grow-10.-(5. if s.type==0 else (18. if s.type==2 else (25. if s.type==9 else 0.)))

func inspect(active:bool):
	if inspected==active:return
	inspected=active
	if s and not falling:
		bar.visible=active or not crowded_out
		bar.self_modulate.a=1. if active else last_bar_alpha
		bar.queue_redraw()
		queue_redraw()

var hit_power:=0.

func take_impact(source,amount:float):
	incoming=signf(s.x-source.x) if source and source.x!=s.x else -s.dir
	hit_power=clampf(maxf(amount/70.,amount/maxf(1.,s.cap)*2.6),.12,1.)
	last_flash=-1.

# Independent from attack poses. A blow tips the shoulders; boots stay planted.
func settle_impact(age:float):
	var t=clampf(age/.235,0.,1.)
	var wave=sin(t*TAU)*pow(1.-t,2.)*recoil*(1.+hit_power*.35)
	body.skew=wave*incoming*.145
	var compression=wave*.076
	body.scale=Vector2(s.dir*(1.+compression*.55),1.-compression)*grow

func status(dt:float):
	var ratio=clampf(s.hp/maxf(1.,s.cap),0.,1.)
	if last_hp<0.:
		trailing_hp=s.hp
	if last_hp>s.hp:
		damage_age=0.
		recoil=clampf(.44+2.1*(last_hp-s.hp)/maxf(s.cap,1.),.46,1.)*(.49 if s.type==9 else .77 if s.type==0 else 1.)
		trailing_hp=maxf(trailing_hp,last_hp)
	elif damage_age<10.:damage_age+=dt
	if damage_age>.135:trailing_hp=move_toward(trailing_hp,s.hp,s.cap*dt*1.42)
	trailing_hp=maxf(s.hp,trailing_hp)
	if recoil>0.:
		settle_impact(damage_age)
		if damage_age>=.235:recoil=0.
	var marked=s.barrier>0. or s.stun>0. or s.buff>0. or (s.type==3 and s.credit>0 and not s.evo)
	priority=4 if s.stun>0. or ratio<.30 else (3 if damage_age<.55 else (2 if marked else (1 if ratio<.9999 or damage_age<1.25 else 0)))
	var alpha=1. if marked or ratio<=.30 else lerpf(1.,(.67-.21*density) if ratio<.9999 else 0.,smoothstep(.76,1.25,damage_age))
	if last_trail!=trailing_hp or priority!=last_priority:
		last_trail=trailing_hp
		last_priority=priority
		bar.queue_redraw()
	last_bar_alpha=alpha
	var opacity=1. if inspected else alpha
	if not is_equal_approx(bar.self_modulate.a,opacity):bar.self_modulate.a=opacity

# Special reactions run independently from normal attack cadence.
func reaction(t:float)->int:
	# A simultaneous summon still opens its gate, but never hides a shot.
	if s.type==RULES.LYNX and s.action>0.:return -1
	var duration=.46 if s.type==RULES.PORCUPINE else .66
	if t>=duration:return -1
	return Poses.sample(Poses.SPECIAL,Poses.END,t/duration)

# The simulation releases its target on impact. Keep only the world point
# for the visual follow-through, including when the target has just died.
var wisp_goal:=Vector2.INF
var wisp_hit_at:=-10.
var wisp_energy:=0.

func wisp_contact(point:Vector2):
	wisp_goal=point
	wisp_hit_at=s.age

func float_wisp(subtick:float):
	var t=s.age+subtick
	var phase=t*6.+s.id*1.61
	var launch=clampf(t/.32,0.,1.)
	var home=Vector2(3.*sin(phase*.5),-25.-5.*sin(phase)-17.*sin(PI*launch))
	var angle=.12*cos(phase)
	var stretch=0.
	var energy=0.
	var at=home
	if s.pending:wisp_hit_at=-10.
	var after=t-wisp_hit_at
	var missed=wisp_hit_at<0. and not s.pending and s.action>0.
	if s.pending or after<.36 or missed:
		var pace=1.35 if s.buff>0. else 1.
		var wind=RULES.Units.PERKS.summon_wind
		var offset=(wisp_goal-position)*Vector2(s.dir,1.) if wisp_goal.is_finite() else Vector2(44.,-30.)
		var arc=16.+3.*sin(s.id*1.71)
		var pitch=clampf((offset.y-home.y+arc)*.011,-.58,.64)
		# The bright face is ahead of the centre of the texture.
		var face_at=offset-Vector2(13.,3.).rotated(pitch)
		if s.pending:
			var u=clampf(1.-(s.wind-(subtick*pace if s.stun<=0. else 0.))/wind,0.,1.)
			var coil=smoothstep(0.,.36,u)
			var flight=smoothstep(.30,1.,u)
			var apex=home+Vector2(-10.,-arc)*coil
			at=apex.bezier_interpolate(apex+Vector2(7.,-9.),face_at-Vector2(16.,10.).rotated(pitch),face_at,flight)
			angle=lerpf(lerpf(angle,-.57,coil),pitch,smoothstep(.30,.88,u))
			energy=smoothstep(.28,.83,u)
			stretch=-.13*coil*(1.-flight)+.26*sin(flight*PI)
		else:
			# A missed strike has no hit event. In that case recover on the
			# remaining action clock instead of waiting for a hit that never comes.
			var r=clampf(1.-(s.action-subtick*pace)/wind if missed else after/.36,0.,1.)
			var u=1.-(1.-r)*(1.-r)
			var bank=sin(PI*r)
			at=face_at.bezier_interpolate(face_at+Vector2(15.,12.),home+Vector2(-25.,arc),home,u)
			angle=lerpf(pitch,angle,u)-.67*bank+.24*sin(TAU*r)
			stretch=-.21*sin(PI*minf(1.,r*5.))+.10*bank
			energy=1.-smoothstep(.0,.66,r)
	art.position=at
	art.rotation=angle
	art.scale=Vector2(1.+stretch,1.-stretch*.64)*(h*1.18/art.texture.get_width())*(.22+.78*smoothstep(.0,.63,launch))
	if wisp_energy!=energy:
		wisp_energy=energy
		art.material.set_shader_parameter("swoop",energy)
	art.modulate.a=.46+.36*sin(phase*4.) if s.orphaned else 1.
	shadow.visible=false

func present(alpha:float):
	var goal=Vector2(s.x,s.y)
	var at:Vector2=s.previous.lerp(goal,alpha) if s.previous.distance_squared_to(goal)<4096. else goal
	if position!=at:position=at
	# Keep crowd feet on the same interpolated ground as the sprite. Advance
	# the wind-up between ticks, without showing a hit before simulation impact.
	if recoil>0. and not falling:settle_impact(damage_age+alpha*RULES.STEP)
	if s.summoned:
		float_wisp(alpha*RULES.STEP)
		return
	if not falling and not rig and s.stun<=0. and transform_time<=0.:
		if s.rush_time>=0.:
			show_frame(rush_frame(s.rush_time+alpha*RULES.STEP))
		elif s.action>0.:
			var advance=alpha*RULES.STEP*(1.35 if s.buff>0. else 1.)*(1.15 if s.evo else 1.)
			var phase=1.-(s.action-advance)/(2.*RULES.UNITS[s.type].wind)
			phase=minf(.49999,phase) if s.pending else phase
			show_frame(attack_pose(phase))
		elif s.walk and flinch<=0. and not (s.type==8 and s.prayer>2.42):
			show_frame(walk_frame(lerpf(s.previous_step,s.step,alpha)))
	if not falling and s.age-s.tech_started<.66:
		var pose=reaction(s.age-s.tech_started+alpha*RULES.STEP)
		if pose>=0:show_frame(pose)
	if rage_fx and rage_fx.visible:rage_fx.follow_pose(self)
	if dash_fx and dash_fx.visible:dash_fx.present(self,s.age+alpha*RULES.STEP)
	if not falling and s.type in [0,9]:sample_crest(alpha*RULES.STEP)
	if ghost and ghost.visible:echo_pose(alpha*RULES.STEP)

# Replay the ally's own attack independently of its current animation.
# The two live skeletons use their painted silhouettes instead of a second rig.
func borrow_pose():
	if not ghost:
		ghost=Sprite2D.new()
		ghost.material=ShaderMaterial.new()
		ghost.material.shader=preload("res://fx/skills/borrowed.gdshader")
		ghost.centered=false
		ghost.z_index=1
		var pack=Characters.SETS[s.type]
		if rig:
			ghost.texture=pack.illustration
			ghost.offset=-ghost.texture.get_size()*Vector2(.5,1.)
			ghost.scale=Vector2.ONE*h/ghost.texture.get_height()
		else:
			ghost.texture=pack.battle
			ghost.hframes=Poses.columns(s.type)
			ghost.vframes=Poses.ROWS
			ghost.offset=art.offset
			ghost.scale=art.scale
		body.add_child(ghost)
	ghost_at=s.age
	ghost.show()
	echo_pose(0.)

func echo_pose(subtick:float):
	var t=(s.age-ghost_at+subtick)/.51
	if t>=1.:
		ghost.hide()
		return
	var drive=smoothstep(.18,.72,t)
	ghost.position=Vector2(lerpf(-h*.22,h*.36,drive),-h*(.12+.2*sin(t*PI)+.12*t))
	if not rig:ghost.frame=Poses.sample(Poses.ATTACK,Poses.HURT,.12+.76*t)
	ghost.material.set_shader_parameter("phase",t)

var marker:Color
var grow:=1.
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
var last_flash:float=-1.
var last_feet:=Vector3.INF

func material_for(head):
	var m=ShaderMaterial.new()
	m.shader=WISP_SHADER if s.summoned else COAT
	if s.summoned:m.set_shader_parameter("flow",WISP_FLOW)
	m.set_shader_parameter("tint",float(s.team))
	m.set_shader_parameter("tuft",float(head))
	m.set_shader_parameter("offset",s.id*.63)
	materials.append(m)
	return m

func setup(unit):
	s=unit
	incoming=-s.dir
	marker=Color("ff514b") if s.team else Color("27aaff")
	z_index=TowerDepth.lane_depth(s.y)
	h=RULES.Units.PERKS.summon_size if s.summoned else RULES.UNITS[s.type].size
	fall_time=.96 if s.type==9 else (.88 if s.type in [0,3] else .78)
	add_child(body)
	add_child(bar)
	bar.z_as_relative=false
	bar.z_index=1800+int(s.y*.2)
	bar.draw.connect(draw_bar)
	body.add_child(art)
	art.material=material_for(false)
	art.light_mask=2
	var pack=Characters.SETS[s.type]
	if s.summoned:
		art.texture=WISP_ART
	elif s.type in [2,10]:
		rig=pack.model.instantiate()
		body.add_child(rig)
		rig.scale=Vector2.ONE*h/(OWL.HEIGHT if s.type==2 else WOLF_HEIGHT)
		animator=rig.get_node("AnimationPlayer")
		animator.pause()
		if s.type==2:
			rig.setup_battle(art.material)
			for part in rig.assembly+[rig.staff.get_node("Art")]:
				part.light_mask=2
				if part.material and part.material!=art.material and not part.material in materials:
					materials.append(part.material)
		else:
			wolf_joints=rig.find_children("*","Bone2D")
			for layer in rig.get_children():
				if layer is Polygon2D:
					layer.material=art.material
					layer.light_mask=2
	else:
		# A shared pose atlas replaces a live skeleton in each crowd instance.
		art.texture=pack.battle
		art.hframes=Poses.columns(s.type)
		art.vframes=Poses.ROWS
		art.centered=false
		if s.type==0:
			stride_length=Poses.GOAT_STRIDE*h/Poses.GOAT_HEIGHT
			art.offset=-Poses.GOAT_ORIGIN
			art.scale=Vector2.ONE*h/(Poses.GOAT_SCALE*Poses.GOAT_HEIGHT)
		elif Poses.COMPANY.has(s.type):
			var spec=Poses.COMPANY[s.type]
			stride_length=spec.stride*h/600.
			idle_period=spec.idle
			art.offset=-spec.origin
			art.scale=Vector2.ONE*h/(600.*spec.scale)
		else:
			if s.type==1:stride_length=72.
			art.offset=-(Poses.FOX_ORIGIN if s.type==1 else Poses.YETI_ORIGIN)
			art.scale=Vector2.ONE*h/(111. if s.type==1 else 137.7)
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
		ground_ring=GradientTexture2D.new()
		ground_ring.width=160
		ground_ring.height=40
		ground_ring.fill=GradientTexture2D.FILL_RADIAL
		ground_ring.fill_from=Vector2(.5,.5)
		ground_ring.fill_to=Vector2(1.,.5)
		ground_ring.gradient=Gradient.new()
		ground_ring.gradient.offsets=PackedFloat32Array([.87,.91,.945,1.])
		ground_ring.gradient.colors=PackedColorArray([Color(1,1,1,0),Color.WHITE,Color.WHITE,Color(1,1,1,0)])
		cast_material=ShaderMaterial.new()
		cast_material.shader=preload("res://fx/cast_shadow.gdshader")
	# Keep all shadows under the troops, even across neighbouring combat rows.
	body.add_child(shadow)
	shadow.z_as_relative=false
	shadow.z_index=4
	shadow.centered=false
	shadow.material=cast_material.duplicate() if rig else cast_material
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
	if ghost:ghost.hide()
	if crest:crest.hide()
	if dash_fx:dash_fx.hide()
	if rage_fx:rage_fx.hide()
	s=null

func reuse(unit):
	if ghost:ghost.hide()
	if crest:crest.hide()
	if falling and defeat:defeat.reset_actor(self)
	art.material=materials[0]
	if dash_fx:
		dash_fx.hide()
		dash_fx.waiting=false
	if rage_fx:rage_fx.hide()
	wolf_blend=0.
	s=unit
	damage_age=10.
	hit_power=0.
	incoming=-s.dir
	set_density(0.)
	recoil=0.
	body.skew=0.
	crowded_out=false
	inspected=false
	queue_redraw()
	bar.queue_redraw()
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
	last_flash=-1.
	ailments=-1
	last_feet=Vector3.INF
	if s.summoned:
		wisp_goal=Vector2.INF
		wisp_hit_at=-10.
		wisp_energy=0.
	for m in materials:
		if s.summoned:
			m.set_shader_parameter("swoop",0.)
			m.set_shader_parameter("offset",s.id*.63)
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
		rage_fx=preload("res://fx/skills/yeti/rage.gd").new()
		rage_fx.foot=Vector2.ZERO
		rage_fx.scale=Vector2.ONE*.39
		add_child(rage_fx)
	rage_fx.show()
	rage_fx.coat.set_shader_parameter("in_field",true)
	art.material=rage_fx.coat
	last_feet=Vector3.INF

func update_rage():
	var age=maxf(0.,s.age-evolved_at)
	var t=rage_fx.BURST+(age-.28)*2.34
	rage_fx.sample(t)
	rage_fx.coat.set_shader_parameter("flash",rage_fx.burst*.84)
	rage_fx.coat.set_shader_parameter("damage_flash",s.flash/.105)
	rage_fx.coat.set_shader_parameter("hit_power",hit_power)
	rage_fx.coat.set_shader_parameter("chilled",float(s.chilled))
	rage_fx.coat.set_shader_parameter("venom",float(s.toxic_until>0.))
	rage_fx.coat.set_shader_parameter("rally",float(s.buff>0.))
	rage_fx.coat.set_shader_parameter("tint",float(s.team))

func sample_crest(subtick:float):
	var shield=s.type==0
	var t=s.age-s.guard_started+subtick if shield else s.rush_time+(subtick if s.stun<=0. else 0.)
	var length=RULES.Units.PERKS.guard_duration if shield else RULES.RUSH_END
	if t<0. or t>=length:
		if crest:crest.hide()
		return
	if not crest:
		crest=ColorRect.new()
		crest.mouse_filter=Control.MOUSE_FILTER_IGNORE
		crest.size=Vector2(86,114) if shield else Vector2(272,150)
		crest.position=Vector2(5,-97) if shield else Vector2(-112,-127)
		crest.material=ShaderMaterial.new()
		crest.material.shader=preload("res://fx/skills/frontline.gdshader")
		crest.material.set_shader_parameter("wall",shield)
		body.add_child(crest)
	crest.show()
	crest.material.set_shader_parameter("phase",Vector3(t,length-t,s.age+subtick-s.guard_hit))

func show_frame(frame:int):
	if frame!=last_pose:
		if tech_active!=(frame>=TECH):
			tech_active=frame>=TECH
			var sheet=TECH_ATLAS[s.type] if tech_active else Characters.SETS[s.type].battle
			for sprite in [shadow,art]:
				sprite.frame=0
				sprite.texture=sheet
				sprite.hframes=6 if tech_active else Poses.columns(s.type)
				sprite.vframes=(4 if s.type==4 else 6) if tech_active else Poses.ROWS
		art.frame=frame-TECH if tech_active else frame
		last_pose=frame

func rush_frame(t:float)->int:
	var frame=Poses.sample(0,36,t/RULES.RUSH_END)
	return TECH+(mini(frame,23) if s.rush_time<RULES.RUSH_IMPACT else maxi(frame,24))

func walk_frame(distance:float)->int:
	if s.guarding():return TECH+16+Poses.sample(0,20,fposmod(distance/(stride_length*.057),1.))
	return Poses.sample(Poses.WALK,Poses.ATTACK,fposmod(distance/(stride_length*.057),1.))

func strike_frame(attack:float)->int:
	if s.throwing:return TECH+Poses.sample(0,24,attack)
	if s.siege_attack:return Poses.sample(Poses.END,Poses.SIEGE_END,attack)
	if s.shield_bash or dashing or s.special_attack:return Poses.sample(Poses.SPECIAL,Poses.END,attack)
	return Poses.sample(Poses.ATTACK,Poses.HURT,attack)

func attack_pose(phase:float)->int:
	if s.type!=3:return strike_frame(phase)
	if phase<.5:return Poses.sample(Poses.ATTACK,Poses.ATTACK+10,phase*2.)
	return Poses.sample(Poses.ATTACK+10,Poses.HURT,phase*2.-1.)

func combat_frame(dt,attack):
	# Bake the impact marker onto the first frame where damage has landed.
	# The yeti connects 1/3 into its punch, the fox halfway through the slash.
	flinch=maxf(0.,flinch-dt)
	if s.rush_time>=0.:return rush_frame(s.rush_time)
	if last_hp>s.hp and flinch<=0. and s.action<=0.:flinch=Poses.HURT_TIME
	if transform_time>0.:
		transform_time=maxf(0.,.56-(s.age-evolved_at))
		if transform_time>0. and s.action<=0.:
			return Poses.sample(Poses.SPECIAL,Poses.END,1.-transform_time/.56)
	if s.action>0.:
		flinch=0.
		return attack_pose(attack)
	if s.stun>0.:return Poses.HURT+2
	if s.guarding() and not s.walk:
		var age=s.age-s.guard_started
		return TECH+Poses.sample(0,16,minf(age,RULES.Units.PERKS.guard_duration-age)/.28)
	# A prayer may coincide with a seed cast. Keep the release readable,
	# then pick up the blessing on the simulation clock.
	if s.type==8 and s.prayer>2.42:
		return Poses.sample(Poses.SPECIAL,Poses.END,(3.-s.prayer)/.58)
	if flinch>0.:return Poses.sample(Poses.HURT,Poses.FALL,1.-flinch/Poses.HURT_TIME)
	if s.walk:
		# Track actual distance traveled, including changes in movement speed.
		return walk_frame(s.step)
	return Poses.sample(Poses.IDLE,Poses.WALK,fposmod(time+s.id*.22,idle_period)/idle_period)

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
	var facing:=Vector2(s.dir,1.)
	if body.scale!=facing:body.scale=facing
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
	var at:=Vector2(s.x,s.y)
	if position!=at:position=at
	if last_feet.y!=s.y:
		z_index=TowerDepth.lane_depth(s.y)
	var attack=clampf(1.-s.action/(RULES.UNITS[s.type].wind*2.),0,1)
	grow=move_toward(grow,1.20 if s.evo else (1.0+.06*minf(1.,s.credit) if s.type==3 else 1.),dt*.55)
	var feet:=Vector3(s.x,s.y,h*grow)
	if last_feet!=feet:
		# Behind the base, health bars must not float on top of its stonework.
		var dx=absf(minf(s.x,RULES.WORLD-s.x)-RULES.GATE)
		var behind=s.y<TowerDepth.FOOT_Y and dx<174.
		bar.z_index=TowerDepth.DEPTH-1 if behind else 1800+int(s.y*.2)
		for m in materials:m.set_shader_parameter("feet",feet)
		last_feet=feet
	var status_bits=int(s.chilled)+2*int(s.toxic_until>0.)
	if status_bits!=ailments:
		ailments=status_bits
		for m in materials:
			m.set_shader_parameter("chilled",float(s.chilled))
			m.set_shader_parameter("venom",float(s.toxic_until>0.))
	if s.summoned:
		body.scale=Vector2(s.dir,1.)
		float_wisp(0.)
	elif rig:update_rig(dt,attack)
	else:
		# Foot placement, weight transfer and the weapon arc are already in the rig.
		var facing:=Vector2(s.dir,1.)*grow
		if body.scale!=facing:body.scale=facing
		var pose=reaction(s.age-s.tech_started) if s.age-s.tech_started<.66 else -1
		if pose<0:pose=combat_frame(dt,attack)
		if dashing and s.action<=0. and not s.pending:dashing=false
		show_frame(pose)
		if s.type in [0,9]:sample_crest(0.)
	status(dt)
	if s.flash!=last_flash or boosted!=last_boost:
		last_flash=s.flash
		for m in materials:
			m.set_shader_parameter("flash",s.flash/.105)
			if s.flash>0.:m.set_shader_parameter("hit_power",hit_power)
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
	if not s:return
	var width=h*(.71 if s.type==9 else .52)
	draw_texture_rect(contact,Rect2(-width,-h*.116,width*2,h*.232),false,Color(1,1,1,.4 if s.type==2 else 1.))
	var radius=Vector2(h*(.60 if s.type==9 else .46),h*.097)
	draw_texture_rect(ground_ring,Rect2(-radius,radius*2.),false,Color(marker,.98 if inspected else .64))
	# Team pip sits behind the trailing foot, clear of faces and weapons.
	var pip=Vector2(-s.dir*radius.x,1)
	draw_colored_polygon([pip+Vector2(-5,0),pip+Vector2(0,-3),pip+Vector2(5,0),pip+Vector2(0,3)],marker)
	if inspected:
		draw_texture_rect(ground_ring,Rect2(-radius*1.13,radius*2.26),false,Color("fff1b9"))
func draw_bar():
	if not s or falling or (not inspected and priority==0):return
	var y=bar_y()
	var hp=clampf(s.hp/maxf(s.cap,1.),0.,1.)
	var tint=marker.lightened(.18) if inspected else marker
	bar.draw_rect(Rect2(-23,y,46,6),Color("211a21"))
	if trailing_hp>s.hp:
		bar.draw_rect(Rect2(-22,y+1,44*minf(1.,trailing_hp/s.cap),4),Color("ffdc94"))
	bar.draw_rect(Rect2(-22,y+1,44*hp,4),tint)
	bar.draw_rect(Rect2(-22,y+1,44*hp,1.35),Color("ffffff61"))
	if hp<.30:bar.draw_rect(Rect2(-23,y,2,6),Color("ffcf78"))
	if s.barrier>0.:
		bar.draw_rect(Rect2(-23,y+7,46,4),Color("12345a"))
		bar.draw_rect(Rect2(-22,y+7,44*s.barrier/s.barrier_max,3),Color("99fbff"))
	if s.buff>0:bar.draw_rect(Rect2(-22,y-3,44*s.buff/5.,2.5),Color("ffcb56"))
	if s.type==3 and not s.evo:
		for i in 2:
			bar.draw_circle(Vector2(-5+10*i,y-7),4.3,Color("392636"))
			bar.draw_circle(Vector2(-5+10*i,y-7),3.1,Color("ffb23d" if s.credit>i else "705568"))
	if s.stun>0:
		for i in 3:bar.draw_circle(Vector2(12*sin(time*8+i*2.1),y-9+3*cos(time*8+i*2.1)),3,Color.GOLD)
func fall(source=null):
	# Offscreen troops can die before their last movement tick was presented.
	if not visible:sync(0.,s.buff>0.)
	falling=true
	if ghost:ghost.hide()
	if crest:crest.hide()
	body.skew=0.
	bar.hide()
	if dash_fx:dash_fx.hide()
	if rage_fx:rage_fx.hide()
	if not defeat:
		defeat=DEFEAT.new()
		add_child(defeat)
		defeat.configure(self)
	defeat.start(self,source)

func fade(progress):
	defeat.sample(self,progress)
