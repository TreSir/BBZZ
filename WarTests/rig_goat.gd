extends SceneTree
# Regenerate the editable guard scene from the untrimmed transparent parts sheet.
# Run from War with --headless --script ../WarTests/rig_goat.gd, then bake.gd -- Goat.
const DIR="res://art/characters/00_山羊盾卫/动画/"
const ATLAS=preload(DIR+"部件.png")
const Poses=preload("res://scripts/poses.gd")
const CLOTH=preload("res://fx/cloth_wave.gdshader")
const TEX_SIZE=Vector2(1536.0,1024.0)
# UV rectangle, joint in atlas coordinates, source scale, bind position in stage space.
const PIECES={
	"Lead":[Rect2(1244,616,264,369),Vector2(1409,691),1.05,Vector2(78,-324)],
	"Rear":[Rect2(967,624,268,374),Vector2(1130,697),1.09,Vector2(-206,-314)],
	"Body":[Rect2(680,115,449,534),Vector2(890,451),1.10,Vector2(-76,-340)],
	"Mantle":[Rect2(3,660,398,333),Vector2(348,850),1.19,Vector2(-129,-469)],
	"Head":[Rect2(4,9,676,650),Vector2(456,408),.97,Vector2(-23,-569)],
	"Shoulder":[Rect2(401,686,239,287),Vector2(525,797),1.16,Vector2(-181,-434)],
	"Glove":[Rect2(612,707,355,264),Vector2(915,844),1.13,Vector2(176,-277)],
	"Wall":[Rect2(1131,3,381,609),Vector2(1159,338),1.095,Vector2(171,-301)]
}
const SUB={
	"Lead":{"Shin":Vector2(1300,832),"Hoof":Vector2(1348,958)},
	"Rear":{"Shin":Vector2(1084,816),"Hoof":Vector2(1044,971)},
	"Mantle":{"Silk":Vector2(244,817),"Tip":Vector2(137,772)},
	"Head":{"Ear":Vector2(404,371),"Beard":Vector2(537,508),"Mane":Vector2(297,430)},
	"Body":{"Skirt":Vector2(862,507)}
}
var actor=Node2D.new()
var skel=Skeleton2D.new()
var library=AnimationLibrary.new()
var bones={}
var pose={}

func _initialize():
	actor.name="Goat"
	skel.name="Skeleton2D"
	actor.add_child(skel)
	skel.owner=actor
	for k in PIECES:
		bone(k,skel,PIECES[k][3])
		if SUB.has(k):
			for j in SUB[k]:bone(k+"/"+j,bones[k],relative(k,SUB[k][j]))
		skin(k)
	actor.move_child(actor.get_node("RearArt"),3)
	for clip in ["RESET","idle","walk","attack","hurt","fall","bash"]:clip_keys(clip)
	var player=AnimationPlayer.new()
	player.name="AnimationPlayer"
	actor.add_child(player)
	player.owner=actor
	player.add_animation_library("",library)
	player.autoplay="idle"
	var packed=PackedScene.new()
	var err=packed.pack(actor)
	if err==OK:err=ResourceSaver.save(packed,DIR+"Goat.tscn")
	print("Guard rig: ",bones.size()," bones, ",error_string(err))
	actor.free()
	quit(err)

func relative(k,p):
	return (p-PIECES[k][1])*PIECES[k][2]

func bone(k,parent,p):
	var b=Bone2D.new()
	b.name=k.get_file()
	parent.add_child(b)
	b.owner=actor
	b.position=p
	b.rest=b.transform
	b.set_autocalculate_length_and_angle(false)
	b.bone_angle=PI*.5
	b.length=55.
	bones[k]=b

func weights(k,p):
	match k:
		"Head":
			var ear=1.-smoothstep(25.,101.,p.distance_to(Vector2(332,323)))
			var beard=smoothstep(483.,563.,p.y)*smoothstep(419.,480.,p.x)
			var mane=(1.-smoothstep(260.,429.,p.x))*smoothstep(358.,513.,p.y)
			return [1.-ear-beard-mane,ear,beard,mane]
		"Mantle":
			var tip=1.-smoothstep(74.,222.,p.x)
			var tail=1.-smoothstep(191.,320.,p.x)
			return [1.-tail,tail-tip,tip]
		"Lead","Rear":
			var knee=SUB[k].Shin.y
			var shin=smoothstep(knee-34.,knee+27.,p.y)
			var hoof=smoothstep(875.,921.,p.y)
			return [1.-shin,shin-hoof,hoof]
		"Body":
			var hem=smoothstep(467.,615.,p.y)
			return [1.-hem,hem]
	return [1.]

func skin(k):
	var mesh=Polygon2D.new()
	mesh.name=k+"Art"
	actor.add_child(mesh)
	mesh.owner=actor
	mesh.skeleton=mesh.get_path_to(skel)
	mesh.texture=ATLAS
	if k=="Lead":mesh.self_modulate=Color(.77,.75,.85)
	var box=PIECES[k][0]
	var grid=Vector2i((box.size/12.).ceil()) if k=="Mantle" else (Vector2i((box.size/19.).ceil()) if SUB.has(k) else Vector2i(20,18))
	if k=="Wall":grid=Vector2i.ONE
	if k=="Mantle":
		var mat=ShaderMaterial.new()
		mat.shader=CLOTH
		mat.set_shader_parameter("uv_origin",Vector2(348.,850.)/TEX_SIZE)
		mat.set_shader_parameter("uv_span",Vector2(345.,245.)/TEX_SIZE)
		mat.set_shader_parameter("pin_axis",Vector2(-0.98,-0.20))
		mat.set_shader_parameter("pin_start",0.08)
		mat.set_shader_parameter("pin_end",0.92)
		mat.set_shader_parameter("pin_power",1.28)
		mat.set_shader_parameter("fork_uv_y",808./TEX_SIZE.y)
		mat.set_shader_parameter("fork_skew",0.15)
		mat.set_shader_parameter("fork_spread",0.04)
		mat.set_shader_parameter("fork_phase",1.25)
		mat.set_shader_parameter("flow_amp",18.0)
		mat.set_shader_parameter("flutter_amp",8.5)
		mat.set_shader_parameter("wave_freq",5.2)
		mat.set_shader_parameter("flow_dir",Vector2(-0.98,0.18))
		mat.set_shader_parameter("sheen_strength",0.18)
		mat.set_shader_parameter("shadow_strength",0.15)
		mat.set_shader_parameter("sheen_color",Color(1.0,0.88,0.52,1.0))
		mesh.material=mat
	var uv=PackedVector2Array()
	var points=PackedVector2Array()
	var faces=[]
	var masks=[]
	for j in weights(k,box.position).size():masks.append(PackedFloat32Array())
	for y in grid.y+1:
		for x in grid.x+1:
			var p=box.position+box.size*Vector2(x,y)/Vector2(grid)
			# Keep the UV silhouette clear of adjacent islands around the elbow.
			if k=="Shoulder":p.x=lerpf(box.position.x,638.-26.*smoothstep(752.,868.,p.y),float(x)/grid.x)
			if k=="Glove":p.x=lerpf(643.-31.*smoothstep(745.,846.,p.y),box.end.x,float(x)/grid.x)
			if k=="Rear":p.y+=28.*(1.-smoothstep(980.,1080.,p.x))*(1.-float(y)/grid.y)
			if k=="Body":p.y-=23.*smoothstep(1030.,1100.,p.x)*float(y)/grid.y
			var idx=points.size()
			uv.append(p)
			points.append(PIECES[k][3]+relative(k,p))
			var w=weights(k,p)
			for j in w.size():masks[j].append(w[j])
			if x and y:faces.append(PackedInt32Array([idx-grid.x-2,idx-grid.x-1,idx,idx-1]))
	mesh.polygon=points
	mesh.uv=uv
	mesh.polygons=faces
	mesh.add_bone(NodePath(k),masks[0])
	if SUB.has(k):
		var j=1
		for label in SUB[k]:
			mesh.add_bone(NodePath(k+"/"+label),masks[j])
			j+=1

func place(k,p,deg):
	pose[k]=Transform2D(deg_to_rad(deg),p)
func bend(k,delta,deg):
	place(k,bones[k].rest.origin+delta,deg)

func sample(keys,t):
	var u=clampf(t,0.,1.)*(keys.size()-1)
	var i=mini(floori(u),keys.size()-2)
	return keys[i].cubic_interpolate(keys[i+1],keys[maxi(0,i-1)],keys[mini(i+2,keys.size()-1)],u-i)

# Foot targets in stage space. Bend knees away from each other, then compensate
# at the fetlock so the planted hoof stays level as the shoulders drop.
func leg(k,hip,pad,tilt):
	var knee=relative(k,SUB[k].Shin)
	var ankle=relative(k,SUB[k].Hoof)
	var delta=pad-hip
	var dist=delta.length()
	var a=knee.length()
	var b=(ankle-knee).length()
	var axis=delta.normalized()
	var along=clampf((dist*dist+a*a-b*b)/(2.*maxf(dist,1.)),.25*dist,.71*dist)
	var flex=sqrt(maxf(16.*16.,a*a-along*along))
	var mid=hip+axis*along+Vector2(-axis.y,axis.x)*minf(flex,dist*.47)*(1. if k=="Lead" else -1.)
	var upper=knee.angle_to(mid-hip)
	var lower=(ankle-knee).angle_to(pad-mid)
	pose[k]=Transform2D(upper,hip)
	var inverse=pose[k].affine_inverse()
	pose[k+"/Shin"]=Transform2D(lower-upper,inverse*mid)
	pose[k+"/Hoof"]=Transform2D(deg_to_rad(tilt)-upper,inverse*pad)

func step(k,t):
	var lead=k=="Lead"
	var u=fposmod(t+(.5 if lead else 0.),1.)
	var x=75. if lead else -232.
	var y=-37. if lead else -15.
	if u<=.5:return Vector3(x+Poses.GOAT_STRIDE*(.25-u),y,0)
	var point=sample([Vector3(-.25,0,0),Vector3(-.292,-28,18),Vector3(-.24,-72,34),
		Vector3(-.08,-105,23),Vector3(.14,-92,-9),Vector3(.283,-41,-16),Vector3(.25,0,0)],(u-.5)*2.)
	return Vector3(x+point.x*Poses.GOAT_STRIDE,y+point.y,point.z)

func perform(clip,t):
	var phase=t*TAU
	var core=Vector3.ZERO
	var head=Vector3.ZERO
	var shield=Vector3.ZERO
	var cloth=Vector3.ZERO
	var flutter=0.
	var lead=Vector3(82,-37,0)
	var rear=Vector3(-323,-15,0)
	var crouch=0.
	match clip:
		"idle":
			var breath=sin(phase*2.-.35)*.78+.22*sin(phase)
			core=Vector3(8*sin(phase),-20*breath,1.4*cos(phase))
			head=Vector3(6*sin(phase+.4),-12*sin(phase*2.-1.),2.3*cos(phase*2.-.45))
			shield=Vector3(7*sin(phase-.45),-10-6*breath,1.+1.4*sin(phase-.7))
			cloth=Vector3(0,4*sin(phase),6*sin(phase*2.-1.2))
			flutter=sin(phase*2.-1.85)*.76+.24*sin(phase*4.)
		"walk":
			var bounce=sin(phase*2.+.43)
			core=Vector3(11*cos(phase)+12,24*bounce-7,3+2*cos(phase*2.))
			shield=Vector3(38+34*sin(phase),-69+23*sin(phase*2.-.52),9+3*cos(phase))
			head=Vector3(1,-12*bounce,2*sin(phase*2.-.35))
			lead=step("Lead",t)
			rear=step("Rear",t)
			cloth=Vector3(-12,8*sin(phase),13+7*sin(phase*2.-1.))
			flutter=sin(phase*2.-1.6)
		"attack","bash":
			var hard=clip=="bash"
			var force=1. if hard else .67
			# The fifth of nine poses is contact, at the end of the 0.25s wind-up.
			core=sample([Vector3.ZERO,Vector3(-29,16,-4),Vector3(-76,55,-9),
				Vector3(-46,49,-5),Vector3(122,0,9),Vector3(117,-9,8),
				Vector3(68,15,6),Vector3(13,9,2),Vector3.ZERO],t)*force
			shield=sample([Vector3.ZERO,Vector3(-14,-26,-4),Vector3(-70,-67,-13),
				Vector3(-47,-73,-12),Vector3(236,-87,15),Vector3(217,-74,12),
				Vector3(107,-61,6),Vector3(26,-24,3),Vector3.ZERO],t)*force
			head=sample([Vector3.ZERO,Vector3(-7,27,6),Vector3(-22,36,8),Vector3(8,6,-2),Vector3.ZERO],t)*force
			flutter=sin(t*TAU-.4)*force
			cloth=Vector3(-7,0,16*sin(PI*t))*force
			lead.x+=force*143*smoothstep(.29,.54,t)*(1.-smoothstep(.61,1.,t))
			lead.y-=force*74*sin(PI*smoothstep(.22,.52,t))
			rear.x+=force*71*sin(PI*smoothstep(.34,.89,t))
		"hurt":
			core=sample([Vector3.ZERO,Vector3(-57,38,-9),Vector3(-40,19,-6),Vector3(5,3,2),Vector3.ZERO],t)
			head=Vector3(0,-21,-7)*sin(t*PI)
			shield=sample([Vector3.ZERO,Vector3(-73,-53,-10),Vector3(-28,-33,-5),Vector3(11,-9,2),Vector3.ZERO],t)
			cloth.z=-11*sin(t*PI)
			flutter=-sin(TAU*t)
		"fall":
			core=sample([Vector3.ZERO,Vector3(-87,-22,-22),Vector3(-118,79,-40),Vector3(-145,126,-58),Vector3(-150,107,-54),Vector3(-158,135,-61)],t)
			shield=sample([Vector3.ZERO,Vector3(-54,-69,-13),Vector3(17,-169,28),Vector3(15,-143,62),Vector3(14,-126,75),Vector3(5,-99,84)],t)
			crouch=smoothstep(.12,.66,t)
			head=Vector3(-19,42,-6)*crouch
			rear=rear.lerp(Vector3(-164,-113,-40),crouch)
			lead=lead.lerp(Vector3(107,-97,-50),crouch)
			cloth.z=16*crouch
			flutter=-sin(PI*t)

	var torso=Vector2(core.x,core.y)
	var rot=deg_to_rad(core.z)
	bend("Body",torso,core.z)
	bend("Body/Skirt",Vector2(5*flutter,0),-6*flutter)
	var neck=torso+Vector2(22,-209).rotated(rot)-Vector2(22,-209)
	bend("Head",neck+Vector2(head.x,head.y),core.z*.55+head.z)
	bend("Head/Mane",Vector2(-8*flutter,4*flutter),4*flutter)
	bend("Head/Ear",Vector2.ZERO,(-14*pow(maxf(0.,cos(phase-4.7)),35.) if clip=="idle" else 4*flutter))
	bend("Head/Beard",Vector2(3*flutter,2*flutter),-core.z*.6+8*flutter)
	bend("Mantle",neck+Vector2(cloth.x,cloth.y),core.z+cloth.z)
	bend("Mantle/Silk",Vector2(0,8*flutter),7*flutter)
	bend("Mantle/Tip",Vector2(4*flutter,21*flutter),13*flutter)
	var wall=Vector2(shield.x,shield.y)
	bend("Wall",wall,shield.z)
	var hand=pose.Wall*Vector2(3,28)
	var shoulder=Vector2(-165,-440)+torso.lerp(wall,.32)+Vector2(-46,-104).rotated(rot)-Vector2(-46,-104)
	place("Shoulder",shoulder,core.z*.7+shield.z*.22)
	hand=hand.lerp(shoulder+Vector2(243,-35),crouch)
	var arm=hand-shoulder
	var lean=arm.angle()-.38
	place("Glove",hand,rad_to_deg(lean))
	pose.Glove=pose.Glove.scaled_local(Vector2(clampf(arm.length()/355.,.84,1.28),1.))
	for k in ["Lead","Rear"]:
		var foot=lead if k=="Lead" else rear
		var hip=PIECES[k][3]+torso*.69
		hip.x+=clampf((foot.x-hip.x)*.21,-56.,54.)
		hip.y+=44*crouch
		leg(k,hip,Vector2(foot.x,foot.y),foot.z)

func clip_keys(clip):
	var anim=Animation.new()
	anim.resource_name=clip
	anim.length={"idle":2.4,"walk":.453,"attack":.5,"bash":.5,"hurt":.32,"fall":.64,"RESET":.001}[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count={"idle":40,"walk":32,"attack":24,"bash":24,"hurt":12,"fall":20,"RESET":1}[clip]
	var frames=[]
	for j in range(count+(0 if looping else 1)):
		pose={}
		perform(clip,float(j)/count)
		frames.append(pose)
	for k in bones:
		for prop in ["position","rotation","scale"]:
			if prop=="scale" and k!="Glove":continue
			var values=[]
			for frame in frames:
				var x=frame[k]
				values.append(x.origin if prop=="position" else (x.get_scale() if prop=="scale" else x.get_rotation()))
			var track=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath("Skeleton2D/"+k+":"+prop))
			anim.track_set_interpolation_type(track,Animation.INTERPOLATION_CUBIC_ANGLE if prop=="rotation" else Animation.INTERPOLATION_CUBIC)
			for j in (1 if values.count(values[0])==values.size() else values.size()):anim.track_insert_key(track,anim.length*j/count,values[j])
	var phase_mult=2.0 if clip in ["idle","walk"] else 1.4
	var ct=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(ct,NodePath("MantleArt:material:shader_parameter/flow_phase"))
	anim.track_set_interpolation_type(ct,Animation.INTERPOLATION_LINEAR)
	var amp_t=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(amp_t,NodePath("MantleArt:material:shader_parameter/flow_amp"))
	anim.track_set_interpolation_type(amp_t,Animation.INTERPOLATION_LINEAR)
	var push_t=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(push_t,NodePath("MantleArt:material:shader_parameter/wind_push"))
	anim.track_set_interpolation_type(push_t,Animation.INTERPOLATION_LINEAR)
	for j in count+(0 if looping else 1):
		var u=float(j)/count
		var ti=anim.length*u
		anim.track_insert_key(ct,ti,TAU*phase_mult*u)
		var gust=sin(PI*u) if clip in ["attack","bash"] else 0.0
		var damp=(1.0-smoothstep(0.18,0.75,u)) if clip=="fall" else 1.0
		anim.track_insert_key(amp_t,ti,(16.0 if clip=="idle" else (24.0 if clip=="walk" else 18.0+16.0*gust))*damp+2.5*(1.0-damp))
		anim.track_insert_key(push_t,ti,(8.0 if clip=="idle" else (28.0 if clip=="walk" else 12.0+22.0*gust))*damp)
	library.add_animation(clip,anim)
