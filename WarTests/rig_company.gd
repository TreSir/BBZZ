extends SceneTree
# Rebuild native, editable cutout rigs with: godot --headless --path War --script ../WarTests/rig_company.gd
const NAMES={4:"04_雪球鼠",5:"05_冰角鹿枪兵",6:"06_雪兔弓手",8:"08_铃兰灵羊"}
const PERIOD={4:1.85,5:2.48,6:3.,8:2.75}
const STRIDE={4:427.,5:402.,6:414.,8:317.}
const SPEED={4:152.,5:122.,6:122.,8:114.}
const HEIGHT={4:56.,5:95.,6:82.,8:83.}
const CLOTH_SHADER=preload("res://fx/cloth_wave.gdshader")
const TEX_SIZE_1254=Vector2(1254.0,1254.0)
var id
var actor
var skeleton
var texture
var bones={}
var library
var pose={}
var extra={}
var rest={}
var feet={}

var waist:Vector2
var neck:Vector2

func _initialize():
	for k in NAMES:
		if not OS.get_cmdline_user_args().is_empty() and str(k) not in OS.get_cmdline_user_args():continue
		id=k
		var dir="res://art/characters/"+NAMES[k]+"/动画/"
		actor=Node2D.new()
		actor.name=["Scout","Lancer","Ranger","","Oracle"][k-4]
		skeleton=Skeleton2D.new()
		skeleton.name="Skeleton2D"
		actor.add_child(skeleton)
		skeleton.owner=actor
		texture=load(dir+"部件.png")
		bones.clear()
		rest.clear()
		feet.clear()
		library=AnimationLibrary.new()
		build()
		for clip in ["RESET","idle","walk","attack","special","hurt","fall"]:animate(clip)
		var player=AnimationPlayer.new()
		player.name="AnimationPlayer"
		actor.add_child(player)
		player.owner=actor
		player.add_animation_library("",library)
		player.autoplay="idle"
		var packed=PackedScene.new()
		var err=packed.pack(actor)
		if err==OK:err=ResourceSaver.save(packed,dir+"Model.tscn")
		print(NAMES[id]," ",bones.size()," bones ",error_string(err))
		actor.free()
		if err!=OK:quit(err);return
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
	if id==6 and key=="Bow":names=["Upper","Bow","Lower"]
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	var faces=[]
	var masks=[]
	for n in names:masks.append(PackedFloat32Array())
	var cols=ceili((box[2]-box[0])/21.) if links or key=="Arrow" else 1
	var rows=ceili((box[3]-box[1])/21.) if links or key=="Arrow" else 1
	if key in ["Cape","Scarf","Ribbon"]:
		cols=ceili((box[2]-box[0])/11.)
		rows=ceili((box[3]-box[1])/11.)
	if id==6 and key=="Head":
		cols=43
		rows=58
	for j in rows+1:
		for i in cols+1:
			var u=float(i)/cols
			var v=float(j)/rows
			var p=Vector2(lerpf(box[0],box[2],u),lerpf(box[1],box[3],v))
			# Follow the angled gaps around the islands of the atlas.
			if id==4 and key=="Head":p.y-=38.*(1.-smoothstep(120.,255.,p.x))*v
			if id==4 and key=="ClubArm":p.y+=39.*smoothstep(150.,235.,p.x)*(1.-v)
			if id==8 and key=="Staff":p.x+=354.*(1.-smoothstep(768.,1107.,p.y))*(1.-u)
			if id==6 and key=="Bow":p.x+=14.*smoothstep(120.,234.,p.y)*(1.-smoothstep(405.,451.,p.y))*(1.-u)
			if id==6 and key=="FarEar":p.x+=18.*smoothstep(101.,185.,p.y)*(1.-u)
			if id==6 and key=="Ear":p.x-=20.*(1.-smoothstep(105.,196.,p.y))*u
			if id==8 and key=="Lead":p.x-=58.*smoothstep(812.,864.,p.y)*u
			if id==5 and key=="Lead":p.y-=14.*smoothstep(792.,876.,p.x)*v
			var idx=points.size()
			uv.append(p)
			points.append(base+(p-uv0)*factor)
			if i and j:faces.append(PackedInt32Array([idx-cols-2,idx-cols-1,idx,idx-1]))
			if id==6 and key=="Head":
				var eyelid=hare_eyelids(p)
				masks[0].append(1.-eyelid.x-eyelid.y)
				masks[1].append(eyelid.x)
				masks[2].append(eyelid.y)
				continue
			if id==6 and key=="Cape":
				# Split the two trails above the fork, fading to the shared collar.
				var bend_weight=smoothstep(284.,363.,p.y)
				var tip_weight=smoothstep(388.,476.,p.y)
				var right=smoothstep(638.,721.,p.x+.22*(p.y-399.))
				masks[0].append(1.-bend_weight)
				for side in 2:
					var w=bend_weight*(right if side else 1.-right)
					masks[1+side*2].append(w*(1.-tip_weight))
					masks[2+side*2].append(w*tip_weight)
				continue
			var remaining=1.
			for q in links.size():
				var joint=links[q]
				var distance=joint[3].dot(p-Vector2(joint[1],joint[2]))
				var w=minf(remaining,smoothstep(-joint[4],joint[4],distance))
				if joint[0]=="Bell":w*=smoothstep(1048.,1081.,p.x)
				masks[q].append(remaining-w)
				remaining=w
			masks[-1].append(remaining)
	mesh.polygon=points
	mesh.uv=uv
	mesh.polygons=faces
	for i in names.size():mesh.add_bone(skeleton.get_path_to(bones[names[i]]),masks[i])
	if key in ["Rear","FarArm","FarEar"]:mesh.self_modulate=Color(.84,.82,.91)
	if id==4 and key=="Scarf":
		mesh.material=make_cloth_mat(Vector2(1195.,1038.)/TEX_SIZE_1254,Vector2(360.,145.)/TEX_SIZE_1254,Vector2(-0.98,0.14),0.08,0.92,1.25,-1.,1085./TEX_SIZE_1254.y,0.12,0.035,1.15,17.,8.5,5.6,Vector2(-0.98,0.16),0.18,0.14,Color(1.0,0.82,0.52,1.0))
	elif id==5 and key=="Cape":
		mesh.material=make_cloth_mat(Vector2(576.,528.)/TEX_SIZE_1254,Vector2(494.,225.)/TEX_SIZE_1254,Vector2(-0.92,0.39),0.07,0.92,1.28,-1.,-1.,0.,0.03,0.0,21.,9.5,5.4,Vector2(-0.96,0.28),0.20,0.15,Color(0.76,0.94,1.0,1.0))
	elif id==8 and key=="Ribbon":
		mesh.material=make_cloth_mat(Vector2(137.,1090.)/TEX_SIZE_1254,Vector2(417.,215.)/TEX_SIZE_1254,Vector2(1.0,0.0),0.08,0.92,1.25,-1.,1085./TEX_SIZE_1254.y,0.08,0.035,1.25,17.,8.5,5.5,Vector2(-0.98,0.14),0.19,0.14,Color(0.92,1.0,0.72,1.0))
	elif id==8 and key=="Body":
		mesh.material=make_cloth_mat(Vector2(915.,200.)/TEX_SIZE_1254,Vector2(490.,295.)/TEX_SIZE_1254,Vector2(0.0,1.0),0.52,0.96,1.5,-1.,-1.,0.,0.04,0.0,5.5,2.6,4.8,Vector2(-0.95,0.30),0.08,0.07,Color(1.0,0.98,0.86,1.0))

func make_cloth_mat(orig:Vector2,span:Vector2,pin_ax:Vector2,p_s:float,p_e:float,p_pow:float,fx:float,fy:float,fskew:float,fspread:float,fphase:float,amp:float,flut:float,freq:float,fdir:Vector2,sheen:float,shd:float,scol:Color)->ShaderMaterial:
	var m=ShaderMaterial.new()
	m.shader=CLOTH_SHADER
	m.set_shader_parameter("uv_origin",orig)
	m.set_shader_parameter("uv_span",span)
	m.set_shader_parameter("pin_axis",pin_ax)
	m.set_shader_parameter("pin_start",p_s)
	m.set_shader_parameter("pin_end",p_e)
	m.set_shader_parameter("pin_power",p_pow)
	if fx>=0.:m.set_shader_parameter("fork_uv_x",fx)
	if fy>=0.:m.set_shader_parameter("fork_uv_y",fy)
	m.set_shader_parameter("fork_skew",fskew)
	m.set_shader_parameter("fork_spread",fspread)
	m.set_shader_parameter("fork_phase",fphase)
	m.set_shader_parameter("flow_amp",amp)
	m.set_shader_parameter("flutter_amp",flut)
	m.set_shader_parameter("wave_freq",freq)
	m.set_shader_parameter("flow_dir",fdir)
	m.set_shader_parameter("sheen_strength",sheen)
	m.set_shader_parameter("shadow_strength",shd)
	m.set_shader_parameter("sheen_color",scol)
	return m

func leg(key,box,x,y,knee,ankle,sole,hip,pad):
	var factor=(pad.y-hip.y)/(ankle-y)
	feet[key]=Vector2(pad.x,-(sole-ankle)*factor)
	part(key,box,[x,y],factor,hip,2 if key=="Lead" else 1,[[key+"Knee",x,knee,Vector2.DOWN,35.],[key+"Foot",x,ankle,Vector2.DOWN,20.]])

func build():
	match id:
		4:
			waist=Vector2(0,-155)
			neck=Vector2(12,-297)
			leg("Rear",[41,934,268,1243],145,996,1081,1163,1234,Vector2(-58,-140),Vector2(-108,-42))
			leg("Lead",[336,934,587,1243],445,996,1081,1163,1234,Vector2(57,-140),Vector2(103,-42))
			part("Tail",[601,963,844,1236],[814,1193],.58,[-83,-123],0,[["Tip",655,1138,Vector2.UP,69.]])
			part("Body",[733,99,1199,512],[958,388],.564,waist,5,[["Hem",945,422,Vector2.DOWN,35.]])
			part("Scarf",[841,1008,1223,1169],[1195,1038],.44,[-76,-267],3,[["Silk",1020,1060,Vector2.LEFT,108.]])
			part("Head",[39,0,711,583],[388,550],.555,neck,8,[["Ear",228,342,Vector2(-.75,-.29),96.]])
			part("ClubArm",[32,550,536,925],[459,712],.56,[-81,-219],10,[["Club",310,819,Vector2(-.87,.5),57.]])
			part("Shield",[659,552,1202,938],[727,723],.525,[74,-212],11)
		5:
			waist=Vector2(0,-200)
			neck=Vector2(-5,-349)
			leg("Rear",[299,747,485,1098],398,798,931,1029,1089,Vector2(-42,-181),Vector2(-127,-37))
			leg("Lead",[743,747,910,1094],818,800,925,1028,1084,Vector2(48,-181),Vector2(105,-35))
			part("Cape",[82,476,637,749],[576,528],.51,[-72,-334],0,[["Silk",392,564,Vector2.LEFT,120.],["Tip",238,607,Vector2.LEFT,98.]])
			part("Body",[756,50,1148,458],[958,305],.635,waist,5,[["Hem",966,339,Vector2.DOWN,42.]])
			part("Head",[101,3,608,469],[413,411],.608,neck,9)
			part("FarArm",[754,606,1133,746],[819,667],.49,[64,-298],3,[["FarElbow",926,683,Vector2.RIGHT,49.],["FarHand",1072,683,Vector2.RIGHT,38.]])
			part("Lance",[31,1086,1221,1254],[437,1167],.536,[2,-221],10)
			part("Arm",[757,462,1149,602],[823,524],.53,[-77,-299],11,[["Elbow",951,550,Vector2.RIGHT,49.],["Hand",1083,546,Vector2.RIGHT,38.]])
		6:build_hare()
		8:
			waist=Vector2(0,-151)
			neck=Vector2(6,-295)
			leg("Rear",[549,560,752,874],649,621,733,798,861,Vector2(-58,-157),Vector2(-92,-41))
			leg("Lead",[788,560,981,874],874,621,733,798,861,Vector2(48,-157),Vector2(85,-41))
			part("Body",[641,103,1183,515],[915,353],.613,waist,5,[["Hem",924,389,Vector2.DOWN,64.]])
			part("Head",[68,13,631,559],[400,511],.633,neck,8,[["Ear",275,415,Vector2(-.87,.49),65.]])
			part("Ribbon",[70,951,554,1214],[137,1090],.49,[-109,-435],0,[["Silk",302,1074,Vector2.RIGHT,89.],["Tip",447,1073,Vector2.RIGHT,59.]],"Head",true)
			part("FarArm",[96,742,489,921],[174,806],.51,[74,-246],4,[["FarElbow",303,827,Vector2.RIGHT,50.],["FarHand",429,821,Vector2.RIGHT,40.]])
			part("Arm",[95,560,490,739],[171,625],.5,[-74,-244],9,[["Elbow",297,649,Vector2.RIGHT,48.],["Hand",429,650,Vector2.RIGHT,40.]])
			part("Staff",[621,704,1250,1242],[830,1053],.58,[194,-256],10,[["Bell",1134,920,Vector2.DOWN,15.]])


func bend(k,offset,deg):
	pose[k]=Transform2D(deg_to_rad(deg),bones[k].rest.origin+offset)

func chain(key,joint,tip,base,mid,end,deg):
	var a=Transform2D((rest[joint]-rest[key]).angle_to(mid-base),base)
	pose[key]=a
	pose[joint]=a.affine_inverse()*Transform2D((rest[tip]-rest[joint]).angle_to(end-mid),mid)
	pose[tip]=a.affine_inverse()*Transform2D(deg_to_rad(deg),end)

func arm(key,base,end,bow,deg):
	var mid=base.lerp(end,.5)+bow
	var prefix="Far" if key=="FarArm" else ""
	chain(key,prefix+"Elbow",prefix+"Hand",base,mid,end,deg)

func pulse(t,low,peak,release,end):
	return smoothstep(low,peak,t)*(1.-smoothstep(release,end,t))

func perform(clip,t):
	if id==6:
		hare_pose(clip,t)
		return
	var still=clip=="idle"
	var run=clip=="walk"
	var skill=clip=="special"
	var a=t if clip=="attack" or skill else 0.
	var death=t if clip=="fall" else 0.
	var hurt=pulse(t,0.,.22,.28,1.) if clip=="hurt" else smoothstep(.0,.23,death)
	var p=t*TAU
	var breath=sin(p) if still else 0.
	var sway=sin(p-.74) if still else 0.
	var twitch=pulse(t,.6,.66,.67,.75)-.58*pulse(t,.7,.755,.76,.83) if still else 0.
	var beat=sin(p*2.-.45) if run else 0.
	var step=sin(p) if run else 0.
	var strain=pulse(a,.01,.3,.32,.49)
	var snap=pulse(a,.32,.505,.55,.96)
	var follow=pulse(a,.46,.62,.67,1.)
	var settle=pulse(a,.61,.77,.79,1.)
	var recoil=pulse(a,.485,.56,.565,.71)
	var death_hit=pulse(death,.0,.18,.24,.63)
	var drop=smoothstep(.24,.73,death)
	var landing=pulse(death,.65,.73,.74,.875)
	var tilt=-13.*hurt+1.6*sway
	var sink=8.*breath+14.*hurt
	var dx=3.*sway-36.*hurt
	var hop=0.
	var cast=0.
	match id:
		4:
			hop=(17.-17.*beat if run else 0.)+(86. if skill else 18.)*pulse(a,.24,.416,.425,.555)
			tilt+=9.*float(run)+4.*step-16.*strain+(20. if skill else 13.)*snap-7.*settle
			sink+=4.*beat+27.*strain+(35. if skill else 16.)*follow-10.*settle
			dx+=8.*step-38.*strain+(96. if skill else 55.)*snap-16.*recoil
		5:
			tilt+=8.*float(run)+2.*step-13.*strain+(18. if skill else 11.)*snap-5.*settle
			sink+=12.*beat+(44. if skill else 18.)*strain+13.*snap+13.*follow-8.*settle
			dx+=6.*step-47.*strain+(108. if skill else 71.)*snap-23.*recoil
		8:
			cast=pulse(a,.085,.437,.55,.97) if skill else 0.
			tilt+=4.*float(run)+2.*step-9.*strain+12.*snap-17.*cast+4.*follow
			hop=cast*64.+9.*follow-9.*settle
			sink+=9.*beat+21.*strain+12.*follow
			dx+=9.*step-25.*strain+32.*snap-36.*cast
	# Distinct loss-of-balance poses before ground contact.
	dx-=death_hit*{4:31.,5:15.,8:10.}[id]
	sink-=death_hit*{4:35.,5:12.,8:7.}[id]
	tilt+=drop*{4:9.,5:24.,8:14.}[id]
	var drift=Vector2(dx,sink-hop)
	var torso=Transform2D(deg_to_rad(tilt),waist+drift)
	var attach=func(k):return torso*(rest[k]-waist)
	pose.Body=torso
	bend("Hem",Vector2(-7.*step,3.*breath),9.*step-12.*follow+5.*sway+11.*hurt)
	var nod=-4.*hurt+2.2*breath+3.*beat-3.*step+5.*follow-11.*cast-5.*strain-7.*snap+4.*recoil+9.*drop
	bend("Head",attach.call("Head")-neck+Vector2(2.*step,3.*sway+4.*beat),tilt*.4+nod)
	for k in ["Rear","Lead"]:
		var side=1. if k=="Lead" else -1.
		var hip=attach.call(k)
		var pad=feet[k]
		var toe=0.
		if run:
			var u=fposmod(t+(.5 if side<0 else 0.),1.)
			var contact={4:.405,5:.5,8:.54}[id]
			var swing=clampf((u-contact)/(1.-contact),0.,1.)
			var kick=sin(PI*swing)
			var reach=STRIDE[id]*contact
			pad.x=reach*.5-STRIDE[id]*minf(u,contact)+reach*smoothstep(.08,.90,swing)+side*19.
			pad.y-={4:58.,5:57.,8:40.}[id]*kick
			toe=kick*(44.-72.*swing)
		else:
			if side>0. and id in [4,5]:
				pad.x+=((102. if skill else 72.) if id==5 else (91. if skill else 58.))*snap
				pad.y-=48.*pulse(a,.29,.42,.43,.51)+18.*pulse(a,.62,.74,.77,.94)
			pad.y-=hop*(.9 if side<0 else .65)
			toe=side*6.*hurt+16.*cast+6.*follow
			if death>0.:
				pad+=Vector2(45.*side*death_hit-44.*side*drop,-death_hit*(65.+side*28.)-drop*(14.-side*19.))
				toe+=side*32.*death_hit+24.*drop
		hip.x+=clampf((pad.x-hip.x)*.26,-52.,52.)
		var knee=hip.lerp(pad,.53)
		knee.x+=clampf((151.-hip.distance_to(pad))*.46,0.,50.)+9.
		chain(k,k+"Knee",k+"Foot",hip,knee,pad,toe)
	var wave=4.*sway+10.*beat+21.*follow-14.*strain+20.*hurt-14.*settle+14.*death_hit-19.*drop
	if id==5:
		bend("Cape",attach.call("Cape")-rest.Cape,tilt*.32+wave*.55+float(run)*3.)
	if id in [5,8]:
		bend("Silk",Vector2.ZERO,6.*breath+wave*.6+4.*step)
		bend("Tip",Vector2.ZERO,6.*sway-9.*step-4.*beat-9.*snap+15.*follow)
	match id:
		4:
			bend("Ear",Vector2.ZERO,twitch*12.-6.*beat-7.*snap)
			bend("Tail",drift,13.*breath+24.*step-27.*snap+19.*follow+12.*hurt-22.*drop)
			bend("Tip",Vector2.ZERO,16.*sway-23.*beat+20.*follow)
			bend("Scarf",attach.call("Scarf")-rest.Scarf,wave*.7)
			bend("Silk",Vector2.ZERO,wave+7.*step)
			var block=attach.call("Shield")+Vector2(-139.*snap,-11.*snap-16.*follow-19.*hurt-74.*death_hit+33.*drop)
			bend("Shield",block-rest.Shield,-4.*breath+7.*step-18.*strain+22.*snap-18.*hurt)
			var swing=44.*strain+216.*snap+9.*follow-17.*step+5.*sway+41.*death_hit+31.*drop
			var joint=attach.call("ClubArm")+Vector2(89.*snap,47.*snap-28.*strain)
			var wrist=joint+Vector2(-83.,60.).rotated(deg_to_rad(swing))
			pose.ClubArm=Transform2D(deg_to_rad(swing),joint)
			bend("Club",pose.ClubArm.affine_inverse()*wrist-bones.Club.rest.origin,-14.*strain-69.*snap+24.*follow-6.*step)
		5:
			var aim=-17.+2.*breath+3.*beat+(6. if skill else -12.)*strain+(9. if skill else 17.)*snap+6.*follow+16.*hurt
			var grip=Vector2(-20,-215)+drift+Vector2(-31.*strain+81.*snap-9.*recoil,-25.*snap-14.*strain+8.*step)
			var lance=Transform2D(deg_to_rad(aim-8.*death_hit+56.*drop),grip)
			pose.Lance=lance
			arm("Arm",attach.call("Arm"),lance*Vector2(-44,0),Vector2(-46.+29.*snap,24.),tilt*.5+17.)
			arm("FarArm",attach.call("FarArm"),lance*Vector2(142,0),Vector2(-3.,19.-12.*snap),tilt*.4)
		8:
			bend("Ear",Vector2.ZERO,7.*twitch+6.*sway-10.*cast)
			bend("Ribbon",Vector2.ZERO,6.*breath+7.*step+8.*snap+20.*cast)
			var grip=Vector2(169,-221)+drift+Vector2(20.*step-17.*strain+56.*snap+15.*cast,-12.*beat-26.*strain-34.*snap-96.*cast)
			var angle=-29.+2.*sway+6.*step-10.*strain+28.*snap-33.*cast+17.*hurt+46.*drop
			pose.Staff=Transform2D(deg_to_rad(angle),grip)
			bend("Bell",Vector2.ZERO,-angle*.75+10.*beat+6.*sway+19.*follow-12.*settle-15.*snap)
			arm("FarArm",attach.call("FarArm"),grip,Vector2(-19.,25.),angle*.33)
			var hand=attach.call("Arm")+Vector2(41.-37.*step-173.*cast+46.*snap,105.-22.*breath-72.*snap-47.*cast+45.*follow-80.*death_hit)
			arm("Arm",attach.call("Arm"),hand,Vector2(-22.,13.+44.*cast),54.-45.*snap+63.*cast)
	if death>0.:
		var roll=smoothstep(.17,.728,death)
		var bounce=sin(PI*smoothstep(.73,.966,death))
		var angle={4:-1.36,5:-1.18,8:-1.24}[id]
		var floor_offset={4:-220.,5:-202.,8:-198.}[id]
		var down=Transform2D(angle*roll+.12*bounce,Vector2(78.*roll,floor_offset*roll-29.*bounce+6.*landing))
		for k in bones:
			if bones[k].get_parent()==skeleton:pose[k]=down*pose[k]

# The hare rig uses a single atlas and a hip-rooted skeleton. UV pivots in
# connected pieces are also the endpoints of the two-bone chains.
const BOW_SCALE=.74
const BOW_PIVOT=Vector2(1072,290)
const UPPER_NOCK=Vector2(1030,75)
const LOWER_NOCK=Vector2(1040,476)

func hare_eyelids(p):
	var near=smoothstep(82.,109.,p.x)*(1.-smoothstep(175.,196.,p.x))
	near*=smoothstep(119.,155.,p.y)*(1.-smoothstep(204.,222.,p.y))
	var far=smoothstep(196.,213.,p.x)*(1.-smoothstep(234.,246.,p.x))
	far*=smoothstep(143.,163.,p.y)*(1.-smoothstep(197.,202.,p.y))
	return Vector2(near,far)

func hare_marker(key,parent,offset):
	var marker=Marker2D.new()
	marker.name=key
	bones[parent].add_child(marker)
	marker.owner=actor
	marker.position=offset
	return marker

func build_hare():
	waist=Vector2(0,-175)
	neck=Vector2(9,-309)
	bone("Hip",waist)
	part("Body",[28,280,259,484],[152,450],.90,waist,6,[],"Hip")
	part("Skirt",[258,299,521,504],[402,344],.77,[1,-181],7,[["Hem",403,402,Vector2.DOWN,38.]],"Hip")
	part("Cape",[524,237,808,531],[737,276],.96,[-58,-278],0,[["Silk",659,351],["Tip",582,432],["Fold",744,349],["Tail",751,442]],"Body")
	part("Quiver",[812,242,996,502],[904,377],.79,[-109,-259],1,[],"Body")
	part("Head",[22,32,264,265],[145,235],1.02,neck,9,[["Lid",146,186],["FarLid",226,185]],"Body")
	part("Ear",[265,29,440,248],[407,216],1.,[-42,-451],8,[["EarTip",365,139,Vector2.UP,56.]],"Head")
	part("FarEar",[433,26,576,241],[537,210],.97,[25,-451],8,[["FarTip",504,125,Vector2.UP,58.]],"Head")
	part("Ribbon",[607,54,685,234],[661,110],.72,[-72,-483],10,[["RibbonTip",654,162,Vector2.DOWN,29.]],"Ear")
	for lead in [false,true]:
		var k="Lead" if lead else "Rear"
		var hip=Vector2(47 if lead else -47,-146)
		var start=Vector2(376,730) if lead else Vector2(212,726)
		var end=Vector2(452,790) if lead else Vector2(178,801)
		var knee=hip+(end-start)*.77
		var cuff=Vector2(888,709) if lead else Vector2(696,709)
		var ankle=Vector2(882,790) if lead else Vector2(667,790)
		part(k,[339,685,488,829] if lead else [134,681,261,838],start,.77,hip,5 if lead else 3,[],"Hip")
		part(k+"Knee",[834,680,977,841] if lead else [627,680,743,848],cuff,.81,knee,4 if lead else 2,[[k+"Foot",ankle.x,ankle.y,Vector2.DOWN,15.]],k)
		feet[k]=Vector2(86 if lead else -85,-34 if lead else -42)
	var shoulder=Vector2(61,-247)
	part("FarArm",[579,533,721,657],[617,565],.88,shoulder,3,[],"Body")
	var elbow=shoulder+Vector2(68,58)*.88
	part("FarElbow",[746,566,921,662],[783,613],.80,elbow,4,[],"FarArm")
	var grip=elbow+Vector2(107,-3)*.80
	part("FarHand",[956,566,1046,645],[1001,605],.86,grip,12,[],"FarElbow")
	part("Bow",[996,18,1125,547],BOW_PIVOT,BOW_SCALE,grip,11,[["Upper",1072,231,Vector2.DOWN,30.],["Lower",1072,350,Vector2.DOWN,30.]],"FarHand")
	shoulder=Vector2(-80,-227)
	part("Arm",[56,524,195,660],[150,565],.86,shoulder,14,[],"Body")
	elbow=shoulder+Vector2(-64,53)*.86
	part("Elbow",[208,558,404,654],[249,605],.84,elbow,15,[["Hand",361,602,Vector2.RIGHT,19.]],"Arm")
	part("Arrow",[707,90,994,140],[721,115],1.10,rest.Hand,13,[],"Hand")
	var string=preload("res://art/characters/06_雪兔弓手/动画/bowstring.gd").new()
	string.name="Bowstring"
	actor.add_child(string)
	string.owner=actor
	string.z_index=12
	string.width=3.2
	string.default_color=Color("ffcd6b")
	string.antialiased=true
	string.top=hare_marker("StringTop","Upper",(UPPER_NOCK-BOW_PIVOT)*BOW_SCALE-bones.Upper.rest.origin)
	string.bottom=hare_marker("StringBottom","Lower",(LOWER_NOCK-BOW_PIVOT)*BOW_SCALE-bones.Lower.rest.origin)
	string.pull=hare_marker("StringPull","Hand",Vector2.ZERO)
	string.free_string=hare_marker("Rebound","Arrow",Vector2.ZERO)
	string.arrow=actor.get_node("ArrowArt")

# Solve a two-link chain in the actor plane. Projected segment lengths allow
# the archer's drawing elbow to fold towards the camera. Compensate at the
# child joint so boots, fists and bow keep their original scale.
func hare_limb(parent,key,joint,tip,start,end,angle,bend_side,depth=1.):
	var upper=rest[joint]-rest[key]
	var lower=rest[tip]-rest[joint]
	var span=start.distance_to(end)
	var a=upper.length()*depth
	var b=lower.length()
	var stretch=maxf(1.,span/(a+b))
	a*=stretch
	b*=stretch
	var along=clampf((span*span+a*a-b*b)/(2.*span),-a,a)
	var height=sqrt(maxf(0.,a*a-along*along))
	var axis=start.direction_to(end)
	var mid=start+axis*along+Vector2(-axis.y,axis.x)*height*bend_side
	var first=Transform2D(upper.angle_to(mid-start),Vector2.ONE*start.distance_to(mid)/upper.length(),0.,start)
	var second=Transform2D(lower.angle_to(end-mid),Vector2.ONE*mid.distance_to(end)/lower.length(),0.,mid)
	var last=Transform2D(deg_to_rad(angle),end)
	pose[key]=parent.affine_inverse()*first
	pose[joint]=first.affine_inverse()*second
	pose[tip]=second.affine_inverse()*last
	return last



func hare_pose(clip,t):
	var idle=clip=="idle"
	var run=clip=="walk"
	var volley=clip=="special"
	var a=t if clip=="attack" or volley else 0.
	var death=t if clip=="fall" else 0.
	var flinch=pulse(t,0.,.2,.23,1.) if clip=="hurt" else pulse(death,0.,.14,.19,.55)
	var drop=smoothstep(.21,.73,death)
	var bounce=pulse(death,.68,.75,.76,.94)
	var p=TAU*t
	var breath=sin(p*2.) if idle else 0.
	var sway=sin(p-.7) if idle else 0.
	# Ear catches a sound, head follows, then the aim settles.
	var listen=pulse(t,.36,.48,.61,.85) if idle else 0.
	var flick=pulse(t,.306,.354,.363,.445)-.42*pulse(t,.395,.46,.47,.53) if idle else 0.
	var track=pulse(t,.403,.49,.55,.75) if idle else 0.
	var bound=float(run)
	var land=pulse(t,.0,.168,.18,.4)*bound
	var air=clampf((t-.4)/.6,0.,1.) if run else 0.
	var lift=4.*air*(1.-air)
	var push=pulse(t,.19,.38,.4,.645)*bound
	var wave=sin(p-.48)*bound
	var brace=pulse(a,0.,.16,.185,.35)
	var aim=pulse(a,.083,.37,.972 if volley else .6,1.)
	var pull=pulse(a,.12,.393,.489,.5)
	var recoil=pulse(a,.489,.5,.55,.85)
	var loose=a>=.5 and a<.84
	var pitch=0.
	if volley:
		# Arrow two climbs above the pack, arrow three skims the line.
		var age=(a-.5)*.46
		pitch=-11.*pulse(age,.007,.083,.105,.17)+6.*pulse(age,.119,.189,.21,.23)
		if age>=0.:
			var phase=fposmod(age+.000001,.105)
			pull=pulse(phase,.035,.077,.10,.105)
			recoil=1.-smoothstep(.013,.047,phase)+smoothstep(.1,.105,phase)
			loose=phase<.05
	var lean=12.*bound+7.*push-4.*lift+1.9*sway-5.*listen+6.*brace-7.*aim-13.*flinch+4.*drop
	var sink=8.*breath-11.*listen+32.*land-77.*lift+23.*brace-8.*aim+6.*recoil-25.*flinch+20.*drop+12.*bounce
	var dx=4.*sway+9.*listen+8.*wave-13.*brace-15.*recoil-45.*flinch-21.*drop
	var body=Transform2D(deg_to_rad(lean),waist+Vector2(dx,sink))
	var attach=func(key):return body*(rest[key]-waist)
	pose.Hip=Transform2D(deg_to_rad(lean*.26),body.origin)
	pose.Body=pose.Hip.affine_inverse()*body
	bend("Skirt",Vector2.ZERO,2.*wave+3.*sway)
	bend("Hem",Vector2.ZERO,7.*sway+14.*wave-9.*push+9.*flinch-8.*recoil)
	var look=2.*breath-7.*listen+4.*track+4.*wave+5.*land+3.*brace-4.*aim+pitch*.45-12.*flinch+8.*drop+9.*bounce
	pose.Head=body.affine_inverse()*Transform2D(deg_to_rad(look),attach.call("Head")+Vector2(5.*track,3.*breath))
	var blink=pulse(t,.738,.758,.775,.802) if idle else maxf(flinch,drop)
	for lid in ["Lid","FarLid"]:
		var closure=maxf(blink,aim*.19 if lid=="Lid" else aim*.44)
		pose[lid]=Transform2D(0.,Vector2(1.,1.-.925*closure),0.,bones[lid].rest.origin)
	var sweep=-40.*bound-14.*push+13.*land+7.*wave-12.*brace-10.*aim+10.*recoil+18.*flinch-27.*drop
	bend("Ear",Vector2.ZERO,-4.+sweep*.76+4.*sway+22.*flick+15.*listen)
	bend("FarEar",Vector2.ZERO,24.+sweep*.86+5.*breath+17.*track-7.*flick-14.*push)
	bend("EarTip",Vector2.ZERO,-9.*flick-8.*track+4.*breath-15.*wave+9.*land-14.*flinch-21.*drop)
	bend("FarTip",Vector2.ZERO,5.*sway+11.*flick-13.*wave-8.*push+5.*recoil-12.*drop)
	bend("Ribbon",Vector2.ZERO,12.+10.*sway+24.*bound-18.*flick+12.*recoil)
	bend("RibbonTip",Vector2.ZERO,9.*breath+12.*wave+9.*track-13.*recoil)
	var trail=4.*breath+6.*listen+25.*bound-7.*wave+10.*push-9.*land+14.*recoil+16.*flinch-38.*drop
	bend("Cape",Vector2.ZERO,18.+trail-lean)
	bend("Silk",Vector2.ZERO,4.*sway+9.*wave+12.*lift-8.*brace+6.*aim-13.*flinch)
	bend("Tip",Vector2.ZERO,-6.*breath-10.*wave+7.*push-8.*recoil+12.*flinch)
	bend("Fold",Vector2.ZERO,5.*breath-9.*wave+12.*bound+9.*recoil)
	bend("Tail",Vector2.ZERO,8.*sway-16.*wave+8.*land-12.*aim)
	bend("Quiver",Vector2.ZERO,-53.-lean*.4+3.*wave-9.*aim)
	for key in ["Rear","Lead"]:
		var lead=key=="Lead"
		var hip=pose.Hip*bones[key].rest.origin
		var foot=feet[key]
		var toe=0.
		if run:
			# Two close footfalls, then a shared flight phase. Planted feet
			# travel back by the actual world distance covered during contact.
			var u=fposmod(t-(0. if lead else .082),1.)
			var swing=clampf((u-.318)/.682,0.,1.)
			var tuck=sin(PI*swing)
			foot.x=(132. if lead else 9.)-STRIDE[id]*minf(u,.318)+STRIDE[id]*.318*smoothstep(.08,.94,swing)-37.*sin(TAU*swing)+(21. if lead else -18.)*tuck
			foot.y-=tuck*(122. if lead else 88.)
			toe=tuck*(59.-81.*swing)
		else:
			foot+=Vector2((20. if lead else -17.)*aim,(-8. if lead else -14.)*flinch-9.*drop)
			toe=(12. if lead else -14.)*flinch-14.*drop
		hip.x+=clampf((foot.x-hip.x)*.26,-42.,42.)
		hare_limb(pose.Hip,key,key+"Knee",key+"Foot",hip,foot,toe,-1.)
	var angle=deg_to_rad(9.+2.*sway-6.*listen+4.*bound+3.*wave+5.*brace-12.*aim+pitch-3.*recoil-7.*flinch-8.*drop)
	var grip=Vector2(220+dx,-234+sink)+Vector2(14.*bound+7.*aim+12.*push,-6.*listen-23.*land-19.*aim-8.*recoil-22.*drop)
	var bow=Transform2D(angle,grip)
	var shoulder=attach.call("FarArm")
	var hold=hare_limb(body,"FarArm","FarElbow","FarHand",shoulder,grip,rad_to_deg(angle),1.)
	pose.Bow=hold.affine_inverse()*bow
	var flex=10.*pull-3.*recoil
	bend("Upper",Vector2.ZERO,-flex)
	bend("Lower",Vector2.ZERO,flex)
	var nock=bow*Vector2(-130.-111.*pull+94.*recoil,-27.)
	var draw_hand=nock-Vector2(221.*recoil,0.).rotated(angle)
	var draw=clampf(pull+recoil,0.,1.)
	shoulder=attach.call("Arm")
	var hand=hare_limb(body,"Arm","Elbow","Hand",shoulder,draw_hand,-9.*aim+pitch-5.*recoil,-1.,1.-.18*draw)
	pose.Arrow=hand.affine_inverse()*Transform2D(angle,nock)
	extra["ArrowArt:visible"]=not loose and death<.145
	if death>0.:
		var roll=smoothstep(.19,.736,death)
		var down=Transform2D(-1.43*roll+.09*bounce,Vector2(211.*roll,-247.*roll-13.*bounce))
		pose.Hip=down*pose.Hip

func animate(clip):
	var anim=Animation.new()
	anim.resource_name=clip
	var attack_length={4:.42,5:.54,6:.46,8:.58}[id]
	anim.length={"idle":PERIOD[id],"walk":STRIDE[id]*HEIGHT[id]/600./SPEED[id],"attack":attack_length,"special":attack_length,"hurt":.32,"fall":.64,"RESET":.001}[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count={"idle":44,"walk":32,"attack":40,"special":60,"hurt":14,"fall":25,"RESET":1}[clip]
	if id==6:count={"idle":90,"special":92,"attack":92}.get(clip,count)
	var frames=[]
	var aux=[]
	for j in range(count+(0 if looping else 1)):
		pose={}
		extra={}
		for k in bones:pose[k]=bones[k].rest
		perform(clip,float(j)/count)
		frames.append(pose)
		aux.append(extra)
	for k in bones:
		for prop in (["position","rotation","scale"] if id==6 else ["position","rotation"]):
			var values=[]
			for frame in frames:
				var x=frame[k]
				values.append(x.origin if prop=="position" else (x.get_scale() if prop=="scale" else x.get_rotation()))
			var track=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath("Skeleton2D/"+str(skeleton.get_path_to(bones[k]))+":"+prop))
			anim.track_set_interpolation_type(track,Animation.INTERPOLATION_CUBIC_ANGLE if prop=="rotation" else Animation.INTERPOLATION_CUBIC)
			for j in (1 if values.count(values[0])==values.size() else values.size()):anim.track_insert_key(track,anim.length*j/count,values[j])
	for key in extra:
		var track=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track,NodePath(key))
		anim.track_set_interpolation_type(track,Animation.INTERPOLATION_NEAREST)
		if key.ends_with(":visible"):anim.value_track_set_update_mode(track,Animation.UPDATE_DISCRETE)
		for j in aux.size():
			if j and key.ends_with(":visible") and aux[j][key]==aux[j-1][key]:continue
			anim.track_insert_key(track,anim.length*j/count,aux[j][key])
	if id in [4,5,8]:
		var targets=[["ScarfArt",17.,25.,12.,28.]] if id==4 else ([["CapeArt",21.,30.,14.,34.]] if id==5 else [["RibbonArt",17.,25.,10.,26.],["BodyArt",5.,8.,3.,8.]])
		var mult=2.0 if clip in ["idle","walk"] else 1.5
		for spec in targets:
			var np=spec[0]
			var ct=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(ct,NodePath(np+":material:shader_parameter/flow_phase"))
			anim.track_set_interpolation_type(ct,Animation.INTERPOLATION_LINEAR)
			var at=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(at,NodePath(np+":material:shader_parameter/flow_amp"))
			anim.track_set_interpolation_type(at,Animation.INTERPOLATION_LINEAR)
			var pt=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(pt,NodePath(np+":material:shader_parameter/wind_push"))
			anim.track_set_interpolation_type(pt,Animation.INTERPOLATION_LINEAR)
			for j in count+(0 if looping else 1):
				var u=float(j)/count
				var ti=anim.length*u
				anim.track_insert_key(ct,ti,TAU*mult*u)
				var gust=sin(PI*u) if clip in ["attack","special"] else 0.0
				var damp=(1.0-smoothstep(0.18,0.75,u)) if clip=="fall" else 1.0
				anim.track_insert_key(at,ti,(spec[1] if clip=="idle" else (spec[2] if clip=="walk" else spec[1]+spec[1]*0.7*gust))*damp+2.0*(1.0-damp))
				anim.track_insert_key(pt,ti,(spec[3] if clip=="idle" else (spec[4] if clip=="walk" else spec[3]+spec[4]*0.7*gust))*damp)
	library.add_animation(clip,anim)
