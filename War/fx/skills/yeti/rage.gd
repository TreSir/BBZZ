extends Node2D

const BURST=.90
const DURATION=3.
const HEIGHT=765.
const Poses=preload("res://scripts/poses.gd")
const MODEL=preload("res://art/characters/03_小雪怪/动画/Yeti.tscn")
const SPREAD=preload("res://art/characters/03_小雪怪/动画/部件/spread.png")
const HEAD=preload("res://art/characters/03_小雪怪/动画/部件/head.png")
const ROAR=preload("res://fx/skills/yeti/roar_awakening.png")
const SNARL=preload("res://fx/skills/yeti/snarl_awakening.png")
const FIST=preload("res://art/characters/03_小雪怪/动画/部件/knuckles.png")
const GAUNTLET=preload("res://fx/skills/yeti/gauntlet.png")
const ICE=preload("res://fx/skills/yeti/ice_awakening.png")
const GROW=preload("res://fx/skills/yeti/glacier.gdshader")
const FIELD=preload("res://fx/skills/yeti/spiral.gdshader")
const MAGIC=preload("res://fx/skills/yeti/embers.gdshader")
var transient:Array[ColorRect]=[]
var player:AnimationPlayer
var live:Node2D
var layers:Array[ShaderMaterial]=[]
var ink:Array[ShaderMaterial]=[]
var sockets:Array[Sprite2D]=[]
var fingers:Array[Sprite2D]=[]
var glints:Array[ColorRect]=[]
var spires:Array[Sprite2D]=[]
var ice_material=ShaderMaterial.new()
var base_tracks=[]
var sampled_time=-1.
var sampled_pose=-1

func plane(shader:Shader,kind:int,span:Vector2,depth:int)->ColorRect:
	var rect=ColorRect.new()
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rect.size=span
	rect.position=-span*.5
	rect.z_index=depth
	rect.material=ShaderMaterial.new()
	rect.material.shader=shader
	rect.material.set_shader_parameter("layer",kind)
	layers.append(rect.material)
	add_child(rect)
	return rect

func _ready():
	live=MODEL.instantiate()
	add_child(live)
	player=live.get_node("AnimationPlayer")
	player.play("awaken")
	player.pause()
	player.seek(0.,true)
	# Match tracks by bone and property, independent of the animation's ordering.
	var motion=player.get_animation("awaken")
	for name_id in ["idle","walk","attack","hurt"]:
		var clip=player.get_animation(name_id)
		var tracks=[]
		for i in motion.get_track_count():
			var path=motion.track_get_path(i)
			var track=clip.find_track(path,Animation.TYPE_VALUE)
			if track<0:continue
			var bone=live.get_node(NodePath(str(path.get_concatenated_names())))
			tracks.append([bone,path.get_subname(0),track,bone.name in [&"left",&"right",&"thigh",&"farThigh"]])
		base_tracks.append([clip,tracks])
	var belly=live.get_node("Skeleton2D/root/belly")
	sockets.assign([belly.get_node("fist/nearElbow/nearHand/Art"),belly.get_node("other/farElbow/farHand/Art"),belly.get_node("head/Art")])
	for i in 3:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://fx/skills/yeti/ignition.gdshader")
		mat.set_shader_parameter("part",i)
		ink.append(mat)
	for sprite in live.find_children("*","Sprite2D",true,false):
		sprite.material=ink[2 if sprite==sockets[2] else (1 if sprite in sockets else 0)]
		sprite.light_mask=2
	for i in 2:
		var spread=Sprite2D.new()
		spread.texture=SPREAD
		spread.position=Vector2(0,73)
		spread.rotation=PI*.5
		spread.flip_v=i==0
		spread.material=ink[0]
		spread.z_index=12 if i==0 else 1
		sockets[i].get_parent().add_child(spread)
		fingers.append(spread)
	for side in [-1,1]:
		var vortex=plane(FIELD,side,Vector2(1800,1280),side*18)
		vortex.position.y-=HEIGHT*.5
		transient.append(vortex)
	var plume=plane(preload("res://fx/skills/yeti/blaze.gdshader"),0,Vector2(1224,1010),-12)
	plume.position.y-=HEIGHT*.5
	plume.material.set_shader_parameter("density",preload("res://fx/skills/yeti/ice_density.tres"))
	transient.append(plume)
	ice_material.shader=GROW
	# Each fan grows out from its own contact point. The narrow front
	# splinters overlap the tips of the toes, the main blades sit behind.
	for i in 6:
		var side=1 if i%2 else -1
		var shard=Sprite2D.new()
		shard.texture=ICE
		shard.material=ice_material
		shard.centered=false
		shard.offset=-ICE.get_size()*Vector2(.105,.962)
		shard.z_index=15 if i>=4 else -5
		shard.position=Vector2(side*[173,159,232,206,139,127][i],[-10,-13,-3,-4,8,9][i])
		shard.rotation=side*[-.04,-.11,.054,.046,-.035,-.02][i]
		add_child(shard)
		spires.append(shard)
	for i in 3:
		glints.append(plane(MAGIC,i,Vector2(386,430) if i<2 else Vector2(465,150),16 if i!=1 else 3))
	sample(0.)

func sample(t:float,pose:=-1):
	if sampled_time==t and sampled_pose==pose:return
	# After the burst only the live face, gauntlets and their glow persist.
	# The same combat pose can be displayed for several render frames.
	var settled=t>=DURATION
	if settled and sampled_time>=DURATION and sampled_pose==pose:
		for flare in glints:flare.material.set_shader_parameter("clock",t)
		for mat in ink:mat.set_shader_parameter("clock",t)
		sampled_time=t
		return
	sampled_time=t
	sampled_pose=pose
	if not settled:player.seek(t,true)
	for plane_fx in transient:plane_fx.visible=not settled
	if pose>=0 and pose<Poses.FALL:blend_motion(t,pose)
	var head=sockets[2]
	head.texture=HEAD if t<.69 else (ROAR if t<1.17 else SNARL)
	var gape=smoothstep(.68,.79,t)*(1.-smoothstep(1.09,1.19,t))
	head.scale=(Vector2(452.,389.+28.*gape)/head.texture.get_size()) if t>=.69 else Vector2.ONE
	head.position=Vector2(-20.88,-142.38-7.*gape)
	ice_material.set_shader_parameter("clock",t)
	for i in spires.size():
		var shard=spires[i]
		var elapsed=t-[.88,.9,.958,.98,1.056,1.028][i]
		var melt=smoothstep(2.13+i*.04,2.68+i*.048,t)
		shard.visible=elapsed>0. and melt<1.
		if not shard.visible:continue
		var reach=1.-pow(1.-clampf(elapsed/.245,0.,1.),3.)
		var rise=reach+.085*sin(PI*reach)
		var width=[437.,432.,310.,305.,220.,240.][i]
		var height=[217.,226.,141.,165.,94.,97.][i]
		shard.scale=Vector2((1. if i%2 else -1.)*width*rise,height*reach)/ICE.get_size()
		shard.self_modulate=Color(1.,1.,1.,1.-melt)
	var opened=t>=.715 and t<1.155
	for i in 2:
		sockets[i].texture=GAUNTLET if t>=1.155 else FIST
		sockets[i].scale=Vector2(225.,225.)/GAUNTLET.get_size() if t>=1.155 else Vector2.ONE
		sockets[i].visible=not opened
		fingers[i].visible=opened
		fingers[i].scale=Vector2.ONE*(.8+.2*smoothstep(.71,.8,t)-.14*smoothstep(1.07,1.16,t))
	for mat in layers:mat.set_shader_parameter("clock",t)
	for mat in ink:mat.set_shader_parameter("clock",t)
	for i in 3:
		var flare=glints[i]
		flare.visible=t>=(1.16 if i<2 else 1.18)
		if not flare.visible:continue
		var center=Vector2(.222,.054)*head.texture.get_size() if i==2 else Vector2(0,.096)*sockets[i].texture.get_size()
		flare.position=to_local(sockets[i].to_global(center))-flare.size*.5
		if i==2:
			flare.pivot_offset=flare.size*.5
			flare.rotation=(global_transform.affine_inverse()*head.global_transform).get_rotation()

func blend_motion(t:float,pose:int):
	# Feet can keep stepping while the upper body coils. Once the roar
	# lands, layer live punches into the recoil instead of hiding attacks.
	var clip_id=3 if pose>=Poses.HURT else (2 if pose>=Poses.ATTACK else int(pose>=Poses.WALK))
	var clip:Animation=base_tracks[clip_id][0]
	var f=pose-Poses.START[clip_id]
	var count=Poses.START[clip_id+1]-Poses.START[clip_id]
	var at=clip.length*f/count
	var recover=smoothstep(2.68,3.,t)
	var punch=0.
	if clip_id==2:
		punch=smoothstep(1.28,1.48,t)*smoothstep(0.,5.,f)*(1.-smoothstep(19.,30.,f))
	if recover==0. and punch==0. and clip_id!=1:return
	for item in base_tracks[clip_id][1]:
		var weight=1. if item[3] and clip_id==1 else maxf(punch,recover)
		if weight<=0.:continue
		var node:Bone2D=item[0]
		var value=clip.value_track_interpolate(item[2],at)
		if item[1]==&"rotation":node.rotation=lerp_angle(node.rotation,value,weight)
		else:node.position=node.position.lerp(value,weight)

func bind_actor(actor):
	scale=Vector2.ONE*actor.h/HEIGHT
	sampled_time=-1.

func release_actor(actor):
	hide()
	actor.art.show()
	actor.shadow.show()

func sync_actor(actor):
	var s=actor.s
	var t=maxf(0.,s.age-actor.evolved_at)
	show()
	actor.art.hide()
	sample(t,actor.art.frame)
	for mat in ink:status(mat,actor)

func status(paint,actor):
	var s=actor.s
	paint.set_shader_parameter("damage_flash",s.flash/.105)
	paint.set_shader_parameter("hit_power",actor.hit_power)
	paint.set_shader_parameter("chilled",float(s.chilled))
	paint.set_shader_parameter("venom",float(s.toxic_until>0.))
	paint.set_shader_parameter("rally",float(s.buff>0.))
	paint.set_shader_parameter("tint",float(s.team))
