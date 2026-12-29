extends SceneTree
# Regenerate the red panda's mesh rig and idle illustration in Godot 4.8,
# then run bake.gd -- 11. Pass an optional UI atlas path on the first run.
const DIR="res://art/characters/11_赤焰炮狸/"
const CLOTH=preload("res://fx/cloth_wave.gdshader")
const TEX_SIZE=Vector2(1254.0,1254.0)
var actor=Node2D.new()
var skeleton=Skeleton2D.new()
var texture=preload(DIR+"动画/部件.png")
var library=AnimationLibrary.new()
var bones={}
var pose={}
var rest={}

func _initialize():call_deferred("build")

func build():
	actor.name="Ember"
	skeleton.name="Skeleton2D"
	actor.add_child(skeleton)
	skeleton.owner=actor
	part("Rear",[45,835,333,1248],[204,907],.495,[-63,-164],1,[["RearKnee",157,987,Vector2.DOWN,44.],["RearFoot",149,1080,Vector2.DOWN,31.]])
	part("Lead",[435,835,717,1248],[602,907],.495,[44,-161],2,[["LeadKnee",551,987,Vector2.DOWN,44.],["LeadFoot",545,1080,Vector2.DOWN,31.]])
	part("Body",[445,55,838,434],[633,296],.587,[-5,-181],5,[["Hem",635,341,Vector2.DOWN,49.]])
	part("Head",[6,4,441,449],[248,400],.882,[-22,-280],8,[["Ear",119,166,Vector2(-.6,-.8),64.]])
	part("Tail",[842,27,1239,448],[1153,380],1.04,[-102,-149],0,[["Plume",990,219,Vector2.UP,95.],["Tip",982,125,Vector2.UP,77.]])
	part("Scarf",[781,902,1245,1187],[1202,986],.58,[-106,-281],4,[["Silk",1082,1004,Vector2.LEFT,65.],["Ribbon",919,1035,Vector2.LEFT,89.]])
	part("FarArm",[858,524,1249,775],[941,622],.642,[60,-240],3,[["FarElbow",1040,643,Vector2.RIGHT,48.],["FarHand",1130,640,Vector2.RIGHT,37.]])
	part("Arm",[8,518,411,802],[108,628],.539,[-96,-233],11,[["Elbow",178,654,Vector2.RIGHT,37.],["Hand",254,650,Vector2.RIGHT,43.]])
	part("Cannon",[414,473,846,815],[529,665],.853,[111,-216],7,[["Tassel",482,735,Vector2.DOWN,34.]])
	for clip in ["RESET","idle","walk","attack","special","hurt","fall"]:animate(clip)
	var player=AnimationPlayer.new()
	player.name="AnimationPlayer"
	actor.add_child(player)
	player.owner=actor
	player.add_animation_library("",library)
	player.autoplay="idle"
	var packed=PackedScene.new()
	assert(packed.pack(actor)==OK)
	assert(ResourceSaver.save(packed,DIR+"动画/Model.tscn")==OK)
	var view=SubViewport.new()
	view.size=Vector2i(1200,980)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(actor)
	actor.position=Vector2(617,907)
	actor.scale=Vector2.ONE*1.3
	player.play("idle")
	player.pause()
	player.seek(.13,true)
	await RenderingServer.frame_post_draw
	var img=view.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img=img.get_region(img.get_used_rect().grow(4))
	img.resize(roundi(500.*img.get_width()/img.get_height()),500,Image.INTERPOLATE_LANCZOS)
	assert(img.save_png(ProjectSettings.globalize_path(DIR+"立绘.png"))==OK)
	for arg in OS.get_cmdline_user_args():
		if not arg.ends_with(".png"):continue
		var ui=Image.load_from_file(arg)
		for data in [["头像",Rect2i(11,7,868,868),388],["技能",Rect2i(902,15,844,844),270]]:
			var icon=ui.get_region(data[1])
			icon.resize(data[2],data[2],Image.INTERPOLATE_LANCZOS)
			assert(icon.save_png(ProjectSettings.globalize_path(DIR+data[0]+".png"))==OK)
	print("Fireworks rig ",bones.size()," joints ",library.get_animation_list())
	quit()

func bone(key,base,parent=""):
	var b=Bone2D.new()
	b.name=key
	(skeleton if parent=="" else bones[parent]).add_child(b)
	b.owner=actor
	b.position=base-rest.get(parent,Vector2.ZERO)
	b.rest=b.transform
	b.set_autocalculate_length_and_angle(false)
	b.length=38
	b.bone_angle=PI*.5
	bones[key]=b
	rest[key]=base

# Mesh weights transition over the cuffs, knees, scarf and ears. All UVs refer to
# the source sheet; inner joints are specified in source space, never in screen pixels.
func part(key,box,pivot,scale_factor,pos,z,links=[],parent="",mirror=false):
	var base=Vector2(pos[0],pos[1])
	var uv0=Vector2(pivot[0],pivot[1])
	var factor=Vector2(-1. if mirror else 1.,1.)*scale_factor
	bone(key,base,parent)
	var mesh=Polygon2D.new()
	mesh.name=key+"Art"
	mesh.z_index=z
	actor.add_child(mesh)
	mesh.owner=actor
	mesh.skeleton=mesh.get_path_to(skeleton)
	mesh.texture=texture
	var names=[key]
	for joint in links:
		bone(joint[0],base+(Vector2(joint[1],joint[2])-uv0)*factor,key)
		names.append(joint[0])
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	var faces=[]
	var masks=[]
	for n in names:masks.append(PackedFloat32Array())
	var cols=ceili((box[2]-box[0])/11.) if key=="Scarf" else (ceili((box[2]-box[0])/21.) if links else 1)
	var rows=ceili((box[3]-box[1])/11.) if key=="Scarf" else (ceili((box[3]-box[1])/21.) if links else 1)
	for j in rows+1:
		for i in cols+1:
			var u=float(i)/cols
			var v=float(j)/rows
			var p=Vector2(lerpf(box[0],box[2],u),lerpf(box[1],box[3],v))
			var idx=points.size()
			uv.append(p)
			points.append(base+(p-uv0)*factor)
			var remaining=1.
			for q in links.size():
				var joint=links[q]
				var distance=joint[3].dot(p-Vector2(joint[1],joint[2]))
				var w=minf(remaining,smoothstep(-joint[4],joint[4],distance))
				masks[q].append(remaining-w)
				remaining=w
			masks[-1].append(remaining)
			if i and j:faces.append(PackedInt32Array([idx-cols-2,idx-cols-1,idx,idx-1]))
	mesh.polygon=points
	mesh.uv=uv
	mesh.polygons=faces
	for i in names.size():mesh.add_bone(skeleton.get_path_to(bones[names[i]]),masks[i])
	if key in ["Rear","FarArm","FarEar"]:mesh.self_modulate=Color(.84,.82,.91)
	if key=="Scarf":
		var mat=ShaderMaterial.new()
		mat.shader=CLOTH
		mat.set_shader_parameter("uv_origin",Vector2(1202.,986.)/TEX_SIZE)
		mat.set_shader_parameter("uv_span",Vector2(410.,230.)/TEX_SIZE)
		mat.set_shader_parameter("pin_axis",Vector2(-0.95,0.30))
		mat.set_shader_parameter("pin_start",0.08)
		mat.set_shader_parameter("pin_end",0.92)
		mat.set_shader_parameter("fork_uv_y",1040./TEX_SIZE.y)
		mat.set_shader_parameter("fork_skew",0.14)
		mat.set_shader_parameter("fork_spread",0.035)
		mat.set_shader_parameter("fork_phase",1.22)
		mat.set_shader_parameter("flow_amp",18.0)
		mat.set_shader_parameter("flutter_amp",9.0)
		mat.set_shader_parameter("wave_freq",5.6)
		mat.set_shader_parameter("flow_dir",Vector2(-0.96,0.26))
		mat.set_shader_parameter("sheen_strength",0.19)
		mat.set_shader_parameter("shadow_strength",0.15)
		mat.set_shader_parameter("sheen_color",Color(1.0,0.84,0.44,1.0))
		mesh.material=mat


func bend(k,offset,deg):
	pose[k]=Transform2D(deg_to_rad(deg),bones[k].rest.origin+offset)

func chain(key,joint,tip,base,mid,end,deg):
	var a=Transform2D((rest[joint]-rest[key]).angle_to(mid-base),base)
	pose[key]=a
	pose[joint]=a.affine_inverse()*Transform2D((rest[tip]-rest[joint]).angle_to(end-mid),mid)
	pose[tip]=a.affine_inverse()*Transform2D(deg_to_rad(deg),end)


func beat(t,a,b,c):
	return smoothstep(a,b,t)*(1.-smoothstep(b,c,t))

func perform(clip,t):
	var angle=t*TAU
	var walking=clip=="walk"
	var breath=sin(angle) if clip=="idle" else 0.
	var sway=sin(angle-.62) if clip=="idle" else 0.
	var twitch=beat(t,.59,.65,.71)-.6*beat(t,.71,.74,.8) if clip=="idle" else 0.
	var gait=cos(angle*2.-.3) if walking else 0.
	var step=sin(angle) if walking else 0.
	var a=t if clip in ["attack","special"] else 0.
	var heft=1. if clip=="special" else .62
	var dip=beat(a,0.,.21,.43)*heft
	var aim=smoothstep(.13,.46,a)*(1.-smoothstep(.53,.93,a))
	var kick=beat(a,.50,.573,.78)*heft
	var hop=beat(a,.502,.616,.769)*heft
	var recover=beat(a,.74,.814,1.)*heft
	var lag=beat(a,.51,.69,.912)*heft
	var fall=t if clip=="fall" else 0.
	var hurt=beat(t,0.,.24,1.) if clip=="hurt" else beat(fall,0.,.19,.45)
	var drop=smoothstep(.16,.79,fall)
	var shift=Vector2(3.*breath+6.*step-17.*dip+23.*aim-73.*kick-25.*lag-28.*hurt-23.*drop,8.*breath+11.*gait+39.*dip-15.*aim-60.*hop+38.*recover+12.*hurt+67.*drop)
	var tilt=1.8*sway+3.*gait+5.*float(walking)+11.*dip-4.*aim-12.*kick+6.*recover-10.*hurt-21.*drop
	var waist=rest.Body
	var torso=Transform2D(deg_to_rad(tilt),waist+shift)
	var attach=func(k):return torso*(rest[k]-waist)
	pose.Body=torso
	bend("Hem",Vector2.ZERO,6.*sway+9.*step-8.*kick)
	bend("Head",attach.call("Head")-rest.Head+Vector2(-12.*aim,4.*breath+18.*dip-6.*lag),.35*tilt+1.8*sway-6.*aim-10.*lag+8.*recover+4.*gait)
	bend("Ear",Vector2.ZERO,12.*twitch-14.*lag+8.*recover+6.*gait)
	bend("Tail",attach.call("Tail")-rest.Tail,11.*sway+8.*step-17.*float(walking)+8.*dip-13.*aim-14.*kick+23.*lag-9.*recover-15.*hurt-42.*drop)
	bend("Plume",Vector2.ZERO,12.*breath+13.*gait-15.*lag+9.*aim)
	bend("Tip",Vector2.ZERO,-14.*sway-12.*step+12.*kick+12.*recover)
	bend("Scarf",attach.call("Scarf")-rest.Scarf,5.*sway+6.*step+14.*float(walking)-17.*dip+12.*aim+22.*lag)
	bend("Silk",Vector2.ZERO,7.*breath+7.*gait-19.*kick+8.*lag)
	bend("Ribbon",Vector2.ZERO,6.*sway+9.*step-22.*lag+11.*recover)
	# Link both wrists to the barrel. A double impulse separates the
	# cannon's recoil from the body and the delayed landing of the boots.
	var lift=1. if clip=="special" else .69
	var gun_angle=-12.+2.*sway+5.*step+10.*dip-18.*aim*lift-14.*kick+9.*recover+11.*hurt+32.*drop
	var gun_origin=rest.Cannon+shift+Vector2(8.*gait+45.*aim-27.*kick+11.*recover,-7.*gait-25.*aim*lift-11.*kick+14.*drop)
	var gun=Transform2D(deg_to_rad(gun_angle),gun_origin)
	pose.Cannon=gun
	bend("Tassel",Vector2.ZERO,-gun_angle*.75+9.*breath+11.*step-21.*lag)
	for key in ["Arm","FarArm"]:
		var far=key=="FarArm"
		var prefix="Far" if far else ""
		var grip=gun*(Vector2(100,69) if far else Vector2(-29,14))
		var shoulder=attach.call(key)+Vector2((grip.x-attach.call(key).x-132.)*.39,0.)
		var elbow=shoulder.lerp(grip,.48)+Vector2(-6.,25.+13.*dip-10.*aim)
		chain(key,prefix+"Elbow",prefix+"Hand",shoulder,elbow,grip,gun_angle*.65)
	for key in ["Lead","Rear"]:
		var side=1. if key=="Lead" else -1.
		var pad=Vector2(side*90.-18.,-76.)
		var toe=0.
		if walking:
			var phase=fposmod(t+(.5 if side<0 else 0.),1.)
			var swing=clampf((phase-.51)/.49,0.,1.)
			var arc=sin(PI*swing)
			pad.x=91.8-360.*minf(phase,.51)+183.6*smoothstep(.06,.9,swing)+side*16.-25.
			pad.y-=64.*arc
			toe=arc*(36.-54.*swing)
		else:
			pad.x+=side*(23.*aim+22.*recover+21.*drop)-45.*hop
			pad.y-=(53. if side>0 else 77.)*hop+31.*drop
			toe=-15.*side*hop+13.*side*drop
		var hip=attach.call(key)
		hip.x+=clampf((pad.x-hip.x)*.32,-43.,43.)
		var knee=hip.lerp(pad,.5)+Vector2(16.+18.*dip+14.*recover+13.*drop,0.)
		chain(key,key+"Knee",key+"Foot",hip,knee,pad,toe)

func animate(clip):
	var anim=Animation.new()
	anim.resource_name=clip
	anim.length={"idle":2.4,"walk":.5,"attack":.76,"special":.76,"hurt":.32,"fall":.64,"RESET":.001}[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count={"idle":44,"walk":32,"attack":40,"special":60,"hurt":14,"fall":25,"RESET":1}[clip]
	var frames=[]
	for j in range(count+(0 if looping else 1)):
		pose={}
		for k in bones:pose[k]=bones[k].rest
		perform(clip,float(j)/count)
		frames.append(pose)
	for k in bones:
		for prop in ["position","rotation"]:
			var values=[]
			for frame in frames:
				var x=frame[k]
				values.append(x.origin if prop=="position" else x.get_rotation())
			var track=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath("Skeleton2D/"+str(skeleton.get_path_to(bones[k]))+":"+prop))
			anim.track_set_interpolation_type(track,Animation.INTERPOLATION_CUBIC_ANGLE if prop=="rotation" else Animation.INTERPOLATION_CUBIC)
			for j in (1 if values.count(values[0])==values.size() else values.size()):anim.track_insert_key(track,anim.length*j/count,values[j])
	var ct=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(ct,NodePath("ScarfArt:material:shader_parameter/flow_phase"))
	anim.track_set_interpolation_type(ct,Animation.INTERPOLATION_LINEAR)
	var at=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(at,NodePath("ScarfArt:material:shader_parameter/flow_amp"))
	anim.track_set_interpolation_type(at,Animation.INTERPOLATION_LINEAR)
	var pt=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(pt,NodePath("ScarfArt:material:shader_parameter/wind_push"))
	anim.track_set_interpolation_type(pt,Animation.INTERPOLATION_LINEAR)
	var mult=2.0 if clip in ["idle","walk"] else 1.5
	for j in count+(0 if looping else 1):
		var u=float(j)/count
		var ti=anim.length*u
		anim.track_insert_key(ct,ti,TAU*mult*u)
		var gust=sin(PI*u) if clip in ["attack","special"] else 0.0
		var damp=(1.0-smoothstep(0.18,0.75,u)) if clip=="fall" else 1.0
		anim.track_insert_key(at,ti,(18. if clip=="idle" else (26. if clip=="walk" else 18.+18.*gust))*damp+2.5*(1.-damp))
		anim.track_insert_key(pt,ti,(10. if clip=="idle" else (28. if clip=="walk" else 12.+24.*gust))*damp)
	library.add_animation(clip,anim)
