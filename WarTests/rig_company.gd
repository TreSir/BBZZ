extends SceneTree
# Rebuild native, editable cutout rigs with: godot --headless --path War --script ../WarTests/rig_company.gd
const NAMES={4:"04_雪球鼠",5:"05_冰角鹿枪兵",6:"06_雪兔弓手",8:"08_铃兰灵羊"}
const PERIOD={4:1.85,5:2.48,6:2.16,8:2.75}
const STRIDE={4:427.,5:402.,6:384.,8:317.}
const SPEED={4:152.,5:122.,6:122.,8:114.}
const HEIGHT={4:56.,5:95.,6:82.,8:83.}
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
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	var faces=[]
	var masks=[]
	for n in names:masks.append(PackedFloat32Array())
	var cols=ceili((box[2]-box[0])/21.) if links or key=="Arrow" else 1
	var rows=ceili((box[3]-box[1])/21.) if links or key=="Arrow" else 1
	for j in rows+1:
		for i in cols+1:
			var u=float(i)/cols
			var v=float(j)/rows
			var p=Vector2(lerpf(box[0],box[2],u),lerpf(box[1],box[3],v))
			# Follow the angled gaps around the islands of the atlas.
			if id==4 and key=="Head":p.y-=38.*(1.-smoothstep(120.,255.,p.x))*v
			if id==4 and key=="ClubArm":p.y+=39.*smoothstep(150.,235.,p.x)*(1.-v)
			if id==8 and key=="Staff":p.x+=354.*(1.-smoothstep(768.,1107.,p.y))*(1.-u)
			if id==6 and key=="Bow":p.x+=30.*smoothstep(960.,1020.,p.y)*(1.-u)
			if id==6 and key=="Lead":p.x-=42.*(1.-smoothstep(1097.,1140.,p.y))*u
			if id==8 and key=="Lead":p.x-=58.*smoothstep(812.,864.,p.y)*u
			if id==5 and key=="Lead":p.y-=14.*smoothstep(792.,876.,p.x)*v
			var idx=points.size()
			uv.append(p)
			points.append(base+(p-uv0)*factor)
			var remaining=1.
			for q in links.size():
				var joint=links[q]
				var distance=joint[3].dot(p-Vector2(joint[1],joint[2]))
				var w=minf(remaining,smoothstep(-joint[4],joint[4],distance))
				if joint[0]=="Bell":w*=smoothstep(1048.,1081.,p.x)
				masks[q].append(remaining-w)
				remaining=w
			masks[-1].append(remaining)
			if i and j:faces.append(PackedInt32Array([idx-cols-2,idx-cols-1,idx,idx-1]))
	mesh.polygon=points
	mesh.uv=uv
	mesh.polygons=faces
	for i in names.size():mesh.add_bone(skeleton.get_path_to(bones[names[i]]),masks[i])
	if key in ["Rear","FarArm","FarEar"]:mesh.self_modulate=Color(.84,.82,.91)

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
		6:
			waist=Vector2(0,-171)
			neck=Vector2(0,-313)
			leg("Rear",[36,930,254,1234],113,1000,1081,1152,1221,Vector2(-51,-143),Vector2(-105,-44))
			leg("Lead",[256,930,517,1234],349,1000,1081,1152,1221,Vector2(54,-143),Vector2(95,-44))
			part("Cape",[0,432,514,929],[355,635],.58,[-51,-283],0,[["Silk",255,746,Vector2(-.3,.9),84.],["Tip",145,822,Vector2(-.76,.68),90.]])
			part("Body",[852,34,1224,463],[1043,277],.63,waist,5,[["Hem",1024,322,Vector2.DOWN,56.]])
			part("Head",[14,60,403,413],[212,359],.526,neck,8)
			part("Ear",[414,44,624,431],[544,396],.443,[-50,-444],7,[["EarTip",509,227,Vector2.UP,113.]],"Head")
			part("FarEar",[626,41,822,433],[724,398],.428,[12,-452],6,[["FarTip",726,231,Vector2.UP,114.]],"Head")
			part("FarArm",[532,718,938,870],[594,789],.52,[61,-254],3,[["FarElbow",723,789,Vector2.RIGHT,45.],["FarHand",877,783,Vector2.RIGHT,41.]])
			part("Arm",[534,534,940,685],[603,598],.47,[-66,-250],13,[["Elbow",730,611,Vector2.RIGHT,50.],["Hand",873,597,Vector2.RIGHT,43.]])
			part("Bow",[968,468,1246,1208],[1171,831],.452,[208,-248],10,[["Bend",1171,823,Vector2.UP,75.]])
			part("Arrow",[481,1020,1000,1100],[534,1061],.705,[-5,-261],11)
			var string=Line2D.new()
			string.name="Bowstring"
			string.z_index=12
			string.default_color=Color("572722")
			string.width=3.6
			string.antialiased=true
			actor.add_child(string)
			string.owner=actor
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
	var ears=0.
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
		6:
			hop=26.*(1.-beat) if run else 0.
			if skill:
				recoil=pulse(a,.465,.50,.516,.644)+pulse(a,.69,.728,.742,.864)+pulse(a,.92,.956,.965,1.)
			ears=16.*beat-32.*float(run)-18.*strain+9.*follow+13.*recoil-18.*death_hit
			tilt+=12.*float(run)+3.*step-6.*strain+5.*snap-7.*recoil
			sink+=8.*step+19.*strain-13.*snap
			dx+=5.*step-14.*strain+5.*snap-24.*recoil
		8:
			cast=pulse(a,.085,.437,.55,.97) if skill else 0.
			tilt+=4.*float(run)+2.*step-9.*strain+12.*snap-17.*cast+4.*follow
			hop=cast*64.+9.*follow-9.*settle
			sink+=9.*beat+21.*strain+12.*follow
			dx+=9.*step-25.*strain+32.*snap-36.*cast
	# Distinct loss-of-balance poses before ground contact.
	dx-=death_hit*{4:31.,5:15.,6:21.,8:10.}[id]
	sink-=death_hit*{4:35.,5:12.,6:41.,8:7.}[id]
	tilt+=drop*{4:9.,5:24.,6:-5.,8:14.}[id]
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
			var contact={4:.405,5:.5,6:.398,8:.54}[id]
			var swing=clampf((u-contact)/(1.-contact),0.,1.)
			var kick=sin(PI*swing)
			var reach=STRIDE[id]*contact
			pad.x=reach*.5-STRIDE[id]*minf(u,contact)+reach*smoothstep(.08,.90,swing)+side*19.
			pad.y-={4:58.,5:57.,6:72.,8:40.}[id]*kick
			toe=kick*(44.-72.*swing)
			if id==6:pad.x-=29.*sin(swing*TAU)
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
	if id in [5,6]:
		bend("Cape",attach.call("Cape")-rest.Cape,tilt*.32+wave*.55+float(run)*(16. if id==6 else 3.))
	if id in [5,6,8]:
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
		6:
			bend("Ear",Vector2.ZERO,ears-11.+4.*sway+18.*twitch)
			bend("EarTip",Vector2.ZERO,-7.*beat+9.*step-12.*follow+6.*breath)
			bend("FarEar",Vector2.ZERO,ears*.7+11.+7.*breath-13.*twitch)
			bend("FarTip",Vector2.ZERO,6.*step+8.*sway+9.*follow)
			var pull=pulse(a,.04,.42,.465,.501)
			var kick=pulse(a,.468,.50,.53,.78)
			var released=a>=.499 and a<.88
			if skill and a>=.5:
				# Follow the three projectile deadlines in battle.gd, 105 ms apart.
				var phase=fposmod((a-.5)*.46,.105)
				pull=pulse(phase,.008,.068,.078,.104)
				kick=pulse(phase,-.015,0.,.011,.049)
				released=phase<.046
			var focus=pulse(a,.02,.31,.958 if skill else .63,1.)
			var angle=deg_to_rad(8.-11.*focus+3.*beat+2.*sway+16.*hurt-4.*recoil+41.*drop)
			var grip=Vector2(189,-240)+drift+Vector2(48.*focus+22.*step+11.*recoil,-44.*focus+6.*beat-11.*recoil)
			var bow=Transform2D(angle,grip)
			pose.Bow=bow
			bend("Bend",Vector2.ZERO,-5.*pull+2.*kick)
			var nock=bow*Vector2(-151.-113.*pull+93.*kick,0.)
			var fist=bow*Vector2(-151.-125.*pull-151.*kick,0.)
			pose.Arrow=Transform2D(angle,nock)
			arm("Arm",attach.call("Arm"),fist,Vector2(-34.*pull,35.-63.*pull-39.*kick),-10.*pull)
			arm("FarArm",attach.call("FarArm"),grip,Vector2(-5.,23.-21.*focus),-4.*focus)
			extra["Bowstring:points"]=PackedVector2Array([bow*Vector2(-72.,-150.).rotated(pose.Bend.get_rotation()),nock,bow*Vector2(-59,150)])
			extra["ArrowArt:visible"]=not released and death<.15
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
		var angle={4:-1.36,5:-1.18,6:-1.42,8:-1.24}[id]
		var floor_offset={4:-220.,5:-202.,6:-271.,8:-198.}[id]
		var down=Transform2D(angle*roll+.12*bounce,Vector2(78.*roll,floor_offset*roll-29.*bounce+6.*landing))
		for k in bones:
			if bones[k].get_parent()==skeleton:pose[k]=down*pose[k]
		if id==6:
			var points=extra["Bowstring:points"]
			for i in points.size():points[i]=down*points[i]
			extra["Bowstring:points"]=points

func animate(clip):
	var anim=Animation.new()
	anim.resource_name=clip
	var attack_length={4:.42,5:.54,6:.46,8:.58}[id]
	anim.length={"idle":PERIOD[id],"walk":STRIDE[id]*HEIGHT[id]/600./SPEED[id],"attack":attack_length,"special":attack_length,"hurt":.32,"fall":.64,"RESET":.001}[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count={"idle":44,"walk":32,"attack":40,"special":60,"hurt":14,"fall":25,"RESET":1}[clip]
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
		for prop in ["position","rotation"]:
			var values=[]
			for frame in frames:
				var x=frame[k]
				values.append(x.origin if prop=="position" else x.get_rotation())
			var track=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath("Skeleton2D/"+str(skeleton.get_path_to(bones[k]))+":"+prop))
			anim.track_set_interpolation_type(track,Animation.INTERPOLATION_CUBIC_ANGLE if prop=="rotation" else Animation.INTERPOLATION_CUBIC)
			for j in (1 if values.count(values[0])==values.size() else values.size()):anim.track_insert_key(track,anim.length*j/count,values[j])
	for key in extra:
		var track=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track,NodePath(key))
		anim.track_set_interpolation_type(track,Animation.INTERPOLATION_NEAREST)
		for j in aux.size():anim.track_insert_key(track,anim.length*j/count,aux[j][key])
	library.add_animation(clip,anim)
