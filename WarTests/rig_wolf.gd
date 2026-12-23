extends SceneTree
# Godot --path War --headless --script ../WarTests/rig_wolf.gd
# Bake editable Bone2D poses and weighted meshes. Attack/hurt/fall keep their root keys.
const FILE="res://art/characters/10_幽牙猎狼/动画/Wolf.tscn"
const FUR=preload("res://art/characters/10_幽牙猎狼/动画/部件.png")
const PARTS={
	"Tail":[Rect2(1130,120,402,320),Vector2(1462,316),.96],
	"FarHind":[Rect2(1150,500,345,500),Vector2(1358,620),.78],
	"FarFore":[Rect2(391,500,310,520),Vector2(533,609),1.],
	"Spine":[Rect2(436,1,680,490),Vector2(811,286),1.],
	"Hind":[Rect2(762,500,300,498),Vector2(931,631),.82],
	"Fore":[Rect2(11,500,347,522),Vector2(186,607),1.035],
	"Head":[Rect2(8,2,410,489),Vector2(188,189),.90]
}
# Shoulder, elbow, carpus, weight-bearing pad. Hip, stifle, hock, pad.
const JOINTS={
	"Fore":[Vector2(186,607),Vector2(114,706),Vector2(194,861),Vector2(243,962)],
	"FarFore":[Vector2(533,609),Vector2(504,731),Vector2(526,866),Vector2(575,959)],
	"Hind":[Vector2(931,631),Vector2(939,696),Vector2(835,815),Vector2(930,940)],
	"FarHind":[Vector2(1358,620),Vector2(1363,690),Vector2(1250,798),Vector2(1350,933)]
}
const SECONDARY={
	"Spine":{"Ruff":Vector2(886,164),"Back":Vector2(698,230),"Chest":Vector2(870,336),"Flank":Vector2(630,361)},
	"Head":{"Ear":Vector2(220,176),"FarEar":Vector2(334,190),"Cheek":Vector2(205,278),"Jaw":Vector2(238,348),"Scruff":Vector2(138,202)},
	"Tail":{"Middle":Vector2(1400,318),"Tip":Vector2(1286,263)}
}
var wolf
var skel
var library
var controls={}
var anchors={}
var legs={}
var rest={}
var poses={}

func _initialize():
	wolf=load(FILE).instantiate()
	skel=wolf.get_node("Skeleton2D")
	library=wolf.get_node("AnimationPlayer").get_animation_library("")
	for node in wolf.get_children():
		if node is Polygon2D:node.free()
	for part in PARTS:
		var main=skel.get_node(part)
		for child in main.get_children():child.free()
		main.transform=main.rest
		rest[part]=main.rest
		controls[part]=main
		if part in JOINTS:
			var joints=JOINTS[part]
			legs[part]=[]
			var names=joint_names(part)
			for i in 4:
				var local=point(part,joints[i])
				legs[part].append(main.rest*local)
				control(main,names[i],local)
			control(main,"Tuft",point(part,joints[0]+Vector2(-60,46)))
		else:
			for label in SECONDARY[part]:control(main,label,point(part,SECONDARY[part][label]))
		make_skin(part)
	for clip in library.get_animation_list():
		bake(clip)
	var packed=PackedScene.new()
	packed.pack(wolf)
	var result=ResourceSaver.save(packed,FILE)
	wolf.free()
	print("Wolf rig saved ",result)
	quit(result)

func joint_names(part):
	return ["Shoulder","Elbow","Wrist","Pad"] if part.ends_with("Fore") else ["Thigh","Stifle","Hock","Pad"]

func point(part,p):
	return (p-PARTS[part][1])*PARTS[part][2]

func control(parent,label,p):
	var node=Bone2D.new()
	node.name=label
	parent.add_child(node)
	node.owner=wolf
	node.set_autocalculate_length_and_angle(false)
	node.length=40.
	node.bone_angle=PI*.5
	node.position=p
	node.rest=node.transform
	var key=String(parent.name)+"/"+label
	controls[key]=node
	anchors[key]=p

func region(p,center,radius):
	return 1.-smoothstep(.12,1.,((p-center)/radius).length())

func weights(part,p):
	var w={}
	if part in JOINTS:
		var n=joint_names(part)
		var j=JOINTS[part]
		var front=part.ends_with("Fore")
		var a=smoothstep(j[1].y-50.,j[1].y+36.,p.y)
		var b=smoothstep(j[2].y-34.,j[2].y+38.,p.y)
		var c=smoothstep(j[3].y-63.,j[3].y-9.,p.y)
		var tuft=(1.-smoothstep(-139.,-46.,p.x-j[0].x))*(1.-smoothstep(71.,136.,p.y-j[0].y))
		if not front:tuft*=.78
		w={n[0]:(1.-a)*(1.-tuft),n[1]:(a-b)*(1.-tuft),n[2]:b-c,n[3]:c,"Tuft":tuft}
	elif part=="Tail":
		var tip=1.-smoothstep(1214.,1342.,p.x)
		var mid=1.-smoothstep(1310.,1452.,p.x)
		w={"Tip":tip,"Middle":mid-tip}
	elif part=="Spine":
		w={"Ruff":region(p,Vector2(898,32),Vector2(230,176)),
			"Back":region(p,Vector2(652,117),Vector2(195,191)),
			"Flank":region(p,Vector2(528,442),Vector2(180,144)),
			"Chest":region(p,Vector2(897,475),Vector2(158,172))}
	else:
		w={"Ear":region(p,Vector2(224,81),Vector2(86,123)),
			"FarEar":region(p,Vector2(333,104),Vector2(53,107)),
			"Scruff":region(p,Vector2(83,159),Vector2(136,150)),
			"Cheek":region(p,Vector2(119,320),Vector2(123,85)),
			"Jaw":region(p,Vector2(255,461),Vector2(101,116))}
	var total=0.
	for key in w:total+=w[key]
	w[""]=maxf(0.,1.-total)
	for key in w:w[key]/=maxf(1.,total)
	return w

func make_skin(part):
	var mesh=Polygon2D.new()
	mesh.name=part+"Skin"
	wolf.add_child(mesh)
	mesh.owner=wolf
	mesh.skeleton=mesh.get_path_to(skel)
	mesh.texture=FUR
	if part.begins_with("Far"):mesh.self_modulate=Color(.58,.62,.73)
	var box=PARTS[part][0]
	var step=18. if part=="Head" or part in JOINTS else 24.
	var cols=ceili(box.size.x/step)
	var rows=ceili(box.size.y/step)
	var coords=PackedVector2Array()
	var uv=PackedVector2Array()
	var faces=[]
	var mask={}
	for y in rows+1:
		for x in cols+1:
			var p=box.position+box.size*Vector2(float(x)/cols,float(y)/rows)
			var idx=coords.size()
			coords.append(rest[part]*point(part,p))
			uv.append(p)
			var w=weights(part,p)
			for key in w:
				if key not in mask:mask[key]=PackedFloat32Array()
				mask[key].append(w[key])
			if x and y:
				faces.append(PackedInt32Array([idx-cols-2,idx-cols-1,idx,idx-1]))
	mesh.polygon=coords
	mesh.uv=uv
	mesh.polygons=faces
	for key in mask:mesh.add_bone(NodePath(part if key=="" else part+"/"+key),mask[key])

# One stride advances 960 source pixels. The first five pad keys are 80 pixels apart
# so the pad stays planted while the body travels. z is the paw roll in degrees.
const FRONT=[
	Vector3(358,-41,-4),Vector3(278,-41,-1),Vector3(198,-41,0),Vector3(118,-41,0),
	Vector3(38,-51,18),Vector3(-26,-103,46),Vector3(-23,-149,58),Vector3(54,-173,57),
	Vector3(207,-163,34),Vector3(358,-140,4),Vector3(490,-132,-9),Vector3(445,-93,-9)]
const REAR=[
	Vector3(-57,-32,-3),Vector3(-137,-32,0),Vector3(-217,-32,0),Vector3(-297,-32,2),
	Vector3(-377,-48,20),Vector3(-471,-99,41),Vector3(-535,-164,42),Vector3(-487,-188,37),
	Vector3(-340,-161,36),Vector3(-175,-115,22),Vector3(-49,-88,7),Vector3(-9,-58,-5)]

func cycle(table,t):
	var u=fposmod(t,1.)*table.size()
	var i=floori(u)%table.size()
	return table[i].cubic_interpolate(table[(i+1)%table.size()],table[i-1],table[(i+2)%table.size()],u-floorf(u))

func move(part,p,degrees):
	poses[part]=Transform2D(deg_to_rad(degrees),p)

func flex(part,p,degrees):
	move(part,anchors[part]+p,degrees)

func breathe(t):
	var phase=t*TAU
	var up=-cos(phase*2.-.32)*.83-.17*cos(phase)
	var sway=sin(phase-.26)
	var pant=sin(phase*2.-.62)
	var flick=pow(maxf(0.,cos(phase-4.6)),16.)
	var ear=pow(maxf(0.,cos(phase-.96)),44.)
	move("Spine",Vector2(8+15*sway,-431-27*up),6.+2.6*pant)
	move("Head",Vector2(242+17*sway+9*pant,-384-23*up+10*pant-9*flick),8.+4*pant-6*flick)
	move("Tail",Vector2(-242+13*sway,-297-15*up),7+17*sin(phase-.74)+6*sin(phase*2.))
	flex("Tail/Middle",Vector2(0,11*sin(phase-1.38)),14*sin(phase-1.46)+6*pant)
	flex("Tail/Tip",Vector2(5*cos(phase),26*sin(phase-1.8)),17*sin(phase-2.18)+9*sin(phase*3.))
	flex("Head/Ear",Vector2.ZERO,-7*pant-18*ear)
	flex("Head/FarEar",Vector2.ZERO,4*pant-14*flick)
	flex("Head/Jaw",Vector2(-3,6)*(1.+pant),3.+4*pant)
	tufts(phase*2.,up,sway,1.)
	for part in JOINTS:
		var front=part.ends_with("Fore")
		var far=part.begins_with("Far")
		var side=-1. if far else 1.
		var lift=up*32.+side*sway*10. if front else up*19.-sway*side*9.
		var base=legs[part][0]+Vector2(9+15*sway+side*9*pant,-lift+(9. if front else 5.))
		var roll=deg_to_rad(6*side*pant+4*up)
		var planted=legs[part][3]+(Vector2(-69,21) if part=="FarFore" else Vector2.ZERO)
		limb(part,base,planted,0.,roll,13.*pant+side*sway*6.)

# Oscillation travels from the shoulder along the ruff to the rump.
func tufts(phase,up,sway,strength):
	var ripple=sin(phase*2.-1.2)
	flex("Spine/Ruff",Vector2(-13*up-8*ripple,-13*up+5*ripple)*strength,-5*up-3*ripple)
	flex("Spine/Back",Vector2(-8*sway,-15*sin(phase-1.2))*strength,6*ripple)
	flex("Spine/Chest",Vector2(11*sway,13*up)*strength,7*sin(phase-.7))
	flex("Spine/Flank",Vector2(-8*ripple,12*sin(phase-1.8))*strength,9*sway)
	flex("Head/Scruff",Vector2(-9*sway,-9*up)*strength,6*ripple)
	flex("Head/Cheek",Vector2(-9*up,9*sin(phase-.74))*strength,6*sin(phase-1.3))

func gallop(t):
	var phase=t*TAU
	# Compression, gather, drive, airborne extension, then reach for the next contact.
	var trunk=cycle([Vector3(16,-410,9),Vector3(8,-375,14),Vector3(-5,-365,15),
		Vector3(-14,-386,12),Vector3(-10,-406,6),Vector3(1,-397,0),
		Vector3(9,-393,-7),Vector3(15,-409,-10),Vector3(24,-447,-9),
		Vector3(33,-456,-4),Vector3(35,-451,1),Vector3(26,-440,5)],t)
	var spine=Vector2(trunk.x,trunk.y)
	var spread=cos(phase-5.02)
	var lean=sin(phase+.72)
	move("Spine",spine,trunk.z)
	var chest=spine+Vector2(96+14*spread,27).rotated(deg_to_rad(trunk.z))
	var hip=spine+Vector2(-243-24*spread,118).rotated(deg_to_rad(trunk.z-6))
	move("Head",chest+Vector2(179+17*spread,-22.-10*lean),-7.+5*lean-5*spread)
	move("Tail",hip+Vector2(-10,-16),12.+16*sin(phase-1.17)-4*spread)
	flex("Tail/Middle",Vector2(1,22*sin(phase-1.6)),18*sin(phase-2.3))
	flex("Tail/Tip",Vector2(0,37*sin(phase-1.77)),22*sin(phase-2.8))
	flex("Head/Ear",Vector2.ZERO,-21.+8*sin(phase-1.))
	flex("Head/FarEar",Vector2.ZERO,-15.+7*sin(phase-1.4))
	flex("Head/Jaw",Vector2(-2,4+6*lean),4+3*lean)
	tufts(phase,spread,lean,1.35)
	flex("Spine/Ruff",Vector2(-26.-12.*lean,24.*spread),-14.-4*lean)
	flex("Spine/Back",Vector2(-19.-12.*spread,14.*spread),-10.+7*lean)
	for part in JOINTS:
		var front=part.ends_with("Fore")
		var far=part.begins_with("Far")
		var u=fposmod(t+(.145 if far else 0.)-(0. if front else .395),1.)
		var target=cycle(FRONT if front else REAR,u)
		var pad=Vector2(target.x+(-53 if far else 0),target.y-(25 if far else 0))
		var base=chest if front else hip
		base+=Vector2((72 if front else 43)*cos(u*TAU+.55)+(24 if far else -17),-11.*sin(u*TAU))
		var fold=cycle([Vector3(-.14,-.45,0),Vector3(-.02,-.32,0),Vector3(.12,-.1,0),
			Vector3(.18,.22,0),Vector3(.32,.58,0),Vector3(.67,1.,0),
			Vector3(.84,1.62,0),Vector3(1.04,1.48,0),Vector3(.85,1.05,0),
			Vector3(.15,.35,0),Vector3(-.43,-.12,0),Vector3(-.37,-.34,0)],u)
		limb(part,base,pad,deg_to_rad(target.z),fold.x if front else fold.y,15*sin(phase+.3))

# Solve the elbow or stifle from both ends. A soft minimum bend keeps the joint
# on the correct side at full reach. Feather the rotations over adjacent sections.
func limb(part,base,pad,roll,fold,flutter):
	var j=legs[part]
	var front=part.ends_with("Fore")
	var foot=pad+(j[2]-j[3]).rotated(fold)
	if not front:
		foot.y=maxf(foot.y,base.y+67.)
	var line=foot-base
	var distance=maxf(1.,line.length())
	var top=j[0].distance_to(j[1])
	var low=j[1].distance_to(j[2])
	var along=clampf((distance*distance+top*top-low*low)/(2.*distance),.04*distance,.74*distance)
	var bend=sqrt(maxf(0.,top*top-along*along))
	if distance>top+low:along=distance*top/(top+low)
	bend=clampf(bend,27. if front else 20.,.48*distance)
	var middle=base+line.normalized()*along+Vector2(-line.y,line.x).normalized()*bend*(1. if front else -1.)
	var dest=[base,middle,foot,pad]
	var names=joint_names(part)
	var inv=rest[part].affine_inverse()
	for i in 4:
		var theta=roll
		var shift=Vector2.ZERO
		if i<3:
			var original=j[i+1]-j[i]
			var aim=dest[i+1]-dest[i]
			theta=original.angle_to(aim)
			shift=(aim-original.rotated(theta))*.5
		poses[part+"/"+names[i]]=Transform2D(theta,inv*(dest[i]+shift))
	var tuft=part+"/Tuft"
	var swing=poses[part+"/"+names[0]].get_rotation()*.62
	poses[tuft]=Transform2D(swing+deg_to_rad(flutter*.6),inv*base+anchors[tuft].rotated(swing)+Vector2(-5,flutter))

func front_min(front):
	return 27. if front else 20.

func bake(clip):
	var anim=library.get_animation(clip)
	var looping=clip=="idle" or clip=="walk"
	if looping:
		anim.clear()
		anim.length=2.67 if clip=="idle" else .627
		anim.loop_mode=Animation.LOOP_LINEAR
	else:
		for k in range(anim.get_track_count()-1,-1,-1):
			if anim.track_get_path(k).get_name_count()>2:anim.remove_track(k)
			elif anim.track_get_path(k).get_subname(0)==&"rotation":anim.track_set_interpolation_type(k,Animation.INTERPOLATION_CUBIC_ANGLE)
	var frames=40 if clip=="idle" else (24 if looping else 1)
	var samples={}
	for key in controls:
		if looping or key in anchors:samples[key]=[]
	for i in frames:
		poses.clear()
		if clip=="idle":breathe(float(i)/frames)
		if clip=="walk":gallop(float(i)/frames)
		for key in samples:samples[key].append(poses.get(key,controls[key].rest))
	for key in samples:
		for prop in ["position","rotation"]:
			var track=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath("Skeleton2D/"+key+":"+prop))
			anim.track_set_interpolation_type(track,Animation.INTERPOLATION_CUBIC_ANGLE if prop=="rotation" else Animation.INTERPOLATION_CUBIC)
			var values=[]
			for pose in samples[key]:
				values.append(pose.origin if prop=="position" else pose.get_rotation())
			for i in (1 if values.count(values[0])==frames else frames):
				anim.track_insert_key(track,anim.length*i/frames,values[i])
