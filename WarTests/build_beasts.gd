extends SceneTree
# Regenerate the two native animation scenes from the corresponding 3x3 cutout sheets.
# godot --headless --path War --script ../WarTests/build_beasts.gd
const CLIPS=["idle","walk","attack","special","hurt","fall"]
const CLOTH=preload("res://fx/cloth_wave.gdshader")
const TEX_SIZE=Vector2(1254.0,1254.0)
var model:Node2D
var sk:Skeleton2D
var tex:Texture2D
var avatars={}
var positions={}
var joins={}
var links={}

func _initialize():call_deferred("run")

func run():
	for id in [7,9]:
		var folder="res://art/characters/"+("07_暗影鼬" if id==7 else "09_冰川巨象")+"/动画/"
		tex=load(folder+"部件.png")
		model=Node2D.new()
		model.name="ShadowMarten" if id==7 else "SiegeMammoth"
		root.add_child(model)
		sk=Skeleton2D.new()
		sk.name="Skeleton2D"
		model.add_child(sk)
		sk.owner=model
		avatars.clear()
		positions.clear()
		joins.clear()
		links.clear()
		if id==7:marten()
		else:mammoth()
		var player=AnimationPlayer.new()
		player.name="AnimationPlayer"
		player.autoplay="idle"
		model.add_child(player)
		player.owner=model
		var lib=AnimationLibrary.new()
		for key in CLIPS:
			var times=[2.4,.224,.38,.38,.32,.64] if id==7 else [3.2,.93,1.02,1.02,.32,.64]
			var sequence=motion(id,key,times[CLIPS.find(key)])
			lib.add_animation(key,sequence)
		if id==9:lib.add_animation("siege",motion(9,"siege",1.02))
		player.add_animation_library("",lib)
		var scene=PackedScene.new()
		var err=scene.pack(model)
		assert(err==OK)
		err=ResourceSaver.save(scene,folder+"Model.tscn")
		assert(err==OK)
		model.free()
	quit()

# Joint coordinates are in actor space. Local coordinates are derived from the parent.
func joint(key,where:Vector2,parent=""):
	var j=Bone2D.new()
	j.name=key
	j.set_autocalculate_length_and_angle(false)
	j.length=48.
	j.bone_angle=PI*.5
	var host=sk if parent=="" else avatars[parent]
	host.add_child(j)
	j.owner=model
	j.position=where-positions.get(parent,Vector2.ZERO)
	j.rest=j.transform
	avatars[key]=j
	positions[key]=where
	joins[key]=j.position

func part(key,crop,pivot:Vector2,zoom:Vector2,z:int,darken=1.,bend="",axis=Vector2.ZERO):
	var box=Rect2(crop[0],crop[1],crop[2]-crop[0],crop[3]-crop[1])
	var shade=Color(darken,darken,.35+.65*darken)
	if bend=="":
		var piece=Sprite2D.new()
		piece.name="Art"
		piece.z_index=z
		piece.texture=tex
		piece.region_enabled=true
		piece.region_rect=box
		piece.region_filter_clip_enabled=true
		piece.centered=false
		piece.offset=box.position-pivot
		piece.scale=zoom
		piece.self_modulate=shade
		avatars[key].add_child(piece)
		piece.owner=model
		return
	# Skin a regular grid to proximal and distal joints with a smooth transition.
	var layer=Polygon2D.new()
	layer.name=key+"Skin"
	model.add_child(layer)
	layer.owner=model
	layer.z_index=z
	layer.texture=tex
	layer.self_modulate=shade
	layer.skeleton=layer.get_path_to(sk)
	var points=PackedVector2Array()
	var uvs=PackedVector2Array()
	var quads=[]
	var a=PackedFloat32Array()
	var b=PackedFloat32Array()
	var c=PackedFloat32Array()
	var mid=positions[bend]
	if bend.ends_with("Paw") and avatars.has("Castle"):mid-=Vector2(0,65)
	var n=22 if key in ["Scarf","Flag"] else (16 if key in ["Cut","Trunk"] else 12)
	for j in n+1:
		for i in n+1:
			var uv=box.position+box.size*Vector2(i,j)/float(n)
			var pt=positions[key]+(uv-pivot)*zoom
			var weight=smoothstep(-axis.length(),axis.length(),(pt-mid).dot(axis.normalized()))
			uvs.append(uv)
			points.append(pt)
			if key=="Trunk":
				var curl=smoothstep(-45.,45.,pt.x-positions["Tip"].x)*weight
				c.append(curl)
				weight-=curl
				a.append(1.-weight-curl)
			else:a.append(1.-weight)
			b.append(weight)
			if i<n and j<n:
				var k=i+j*(n+1)
				quads.append(PackedInt32Array([k,k+1,k+n+2,k+n+1]))
	layer.polygon=points
	layer.uv=uvs
	layer.polygons=quads
	layer.add_bone(sk.get_path_to(avatars[key]),a)
	layer.add_bone(sk.get_path_to(avatars[bend]),b)
	if key=="Trunk":layer.add_bone(sk.get_path_to(avatars["Tip"]),c)
	if key=="Scarf" or key=="Flag":
		var mat=ShaderMaterial.new()
		mat.shader=CLOTH
		if key=="Scarf":
			mat.set_shader_parameter("uv_origin",Vector2(1193.,668.)/TEX_SIZE)
			mat.set_shader_parameter("uv_span",Vector2(370.,240.)/TEX_SIZE)
			mat.set_shader_parameter("pin_axis",Vector2(-0.96,-0.26))
			mat.set_shader_parameter("pin_start",0.08)
			mat.set_shader_parameter("pin_end",0.92)
			mat.set_shader_parameter("fork_uv_y",602./TEX_SIZE.y)
			mat.set_shader_parameter("fork_skew",0.18)
			mat.set_shader_parameter("fork_spread",0.035)
			mat.set_shader_parameter("fork_phase",1.30)
			mat.set_shader_parameter("flow_amp",18.0)
			mat.set_shader_parameter("flutter_amp",9.0)
			mat.set_shader_parameter("wave_freq",5.6)
			mat.set_shader_parameter("flow_dir",Vector2(-0.98,0.18))
			mat.set_shader_parameter("sheen_strength",0.18)
			mat.set_shader_parameter("shadow_strength",0.15)
			mat.set_shader_parameter("sheen_color",Color(0.96,0.64,1.0,1.0))
		else:
			mat.set_shader_parameter("uv_origin",Vector2(1184.,608.)/TEX_SIZE)
			mat.set_shader_parameter("uv_span",Vector2(342.,250.)/TEX_SIZE)
			mat.set_shader_parameter("pin_axis",Vector2(-1.0,0.0))
			mat.set_shader_parameter("pin_start",0.22)
			mat.set_shader_parameter("pin_end",0.94)
			mat.set_shader_parameter("pin_power",1.35)
			mat.set_shader_parameter("fork_uv_y",610./TEX_SIZE.y)
			mat.set_shader_parameter("fork_skew",0.08)
			mat.set_shader_parameter("fork_spread",0.03)
			mat.set_shader_parameter("fork_phase",1.15)
			mat.set_shader_parameter("flow_amp",22.0)
			mat.set_shader_parameter("flutter_amp",11.0)
			mat.set_shader_parameter("wave_freq",6.2)
			mat.set_shader_parameter("flow_dir",Vector2(-1.0,0.08))
			mat.set_shader_parameter("sheen_strength",0.22)
			mat.set_shader_parameter("shadow_strength",0.16)
			mat.set_shader_parameter("sheen_color",Color(1.0,0.88,0.45,1.0))
		layer.material=mat

# The ankle counter-rotates while the shin changes length to plant the paw flat.
func leg(key,x,y,foot:Vector2,box,pivot:Vector2,toe:Vector2,w,z,shade):
	var hip=Vector2(x,y)
	joint(key,hip,"Spine")
	joint(key+"Paw",foot,key)
	var v=foot-hip
	var zoom=v/(toe-pivot)
	if toe.x==pivot.x or avatars.has("Castle"):zoom.x=w
	part(key,box,pivot,zoom,z,shade,key+"Paw",Vector2(0,100 if avatars.has("Castle") else 39))
	links[key]=[hip,foot]

func marten():
	joint("Spine",Vector2(0,-185))
	joint("Chest",Vector2(0,-190),"Spine")
	joint("Head",Vector2(80,-314),"Chest")
	joint("Tail",Vector2(-74,-147),"Spine")
	joint("Curl",Vector2(-213,-206),"Tail")
	joint("Scarf",Vector2(-49,-299),"Chest")
	joint("Silk",Vector2(-186,-332),"Scarf")
	joint("Cut",Vector2(-53,-270),"Chest")
	joint("Kris",Vector2(-149,-185),"Cut")
	joint("Parry",Vector2(52,-267),"Chest")
	joint("Knife",Vector2(121,-165),"Parry")
	leg("Rear",-41,-176,Vector2(-155,0),[17,834,410,1241],Vector2(310,912),Vector2(110,1221),1.,-2,.96)
	leg("Lead",47,-171,Vector2(166,-6),[422,847,810,1234],Vector2(507,918),Vector2(709,1207),1.,-5,.83)
	part("Tail",[865,10,1230,414],Vector2(1194,322),Vector2(.84,.77),-7,1.,"Curl",Vector2(-100,-60))
	part("Scarf",[825,454,1247,751],Vector2(1193,668),Vector2(.75,.67),-6,1.,"Silk",Vector2(-83,-8))
	part("Chest",[455,11,818,418],Vector2(625,236),Vector2(.72,.7),1)
	part("Parry",[417,421,823,805],Vector2(495,505),Vector2(.65,.65),-3,.82,"Knife",Vector2(25,30))
	part("Cut",[20,425,408,820],Vector2(304,507),Vector2(.6,.59),5,1.,"Kris",Vector2(0,19))
	part("Head",[14,12,447,410],Vector2(197,340),Vector2(.946,.944),3)

func mammoth():
	joint("Spine",Vector2(-85,-280))
	joint("Head",Vector2(150,-321),"Spine")
	joint("Castle",Vector2(-149,-371),"Spine")
	joint("Flag",Vector2(-104,-513),"Castle")
	joint("Cloth",Vector2(-183,-586),"Flag")
	joint("Tail",Vector2(-325,-241),"Spine")
	joint("Tusk",Vector2(190,-285),"Head")
	joint("FarTusk",Vector2(268,-300),"Head")
	joint("Trunk",Vector2(257,-304),"Head")
	joint("Snout",Vector2(304,-194),"Trunk")
	joint("Tip",Vector2(371,-148),"Snout")
	joint("Ear",Vector2(140,-341),"Head")
	for i in 4:
		var fore=i%2==1
		var near=i<2
		var key=["Hind","Fore","FarHind","FarFore"][i]
		var x=[-253,35,-141,146][i]
		var y=-221. if near else -212.
		var foot=Vector2(x+(6 if fore else -6),0. if near else -17.)
		if fore:leg(key,x,y,foot,[69,837,337,1239],Vector2(193,919),Vector2(203,1224),.7,0 if near else -6,1. if near else .57)
		else:leg(key,x,y,foot,[456,827,790,1235],Vector2(646,913),Vector2(635,1222),.67,0 if near else -6,1. if near else .57)
	part("Tail",[882,868,1215,1226],Vector2(1172,919),Vector2(.49,.49),-5)
	part("Spine",[1,50,420,382],Vector2(212,228),Vector2(1.42,1.025),1)
	part("Castle",[858,14,1245,404],Vector2(1042,377),Vector2(.67,.56),-2)
	part("Flag",[841,441,1249,782],Vector2(1203,735),Vector2(.57,.49),-3,1.,"Cloth",Vector2(-70,0))
	part("Head",[429,8,829,419],Vector2(576,247),Vector2(.87,.87),4,1.,"Ear",Vector2(-75,32))
	part("Trunk",[425,421,830,816],Vector2(517,513),Vector2(.71,.72),5,1.,"Snout",Vector2(37,70))
	part("FarTusk",[5,452,410,807],Vector2(90,515),Vector2(.69,.64),2,.82)
	part("Tusk",[5,452,410,807],Vector2(90,515),Vector2(.76,.69),6)

var pose={}

func set_joint(key,degrees,move=Vector2.ZERO,stretch=Vector2.ONE):
	pose[key]=Transform2D(deg_to_rad(degrees),stretch,0,joins[key]+move)

func plant(key,step,roll=0.):
	var leg_data=links[key]
	var hip=pose["Spine"]*joins[key]
	var orig=leg_data[1]-leg_data[0]
	var required=(leg_data[1]+step-hip).rotated(-pose["Spine"].get_rotation())
	var length=clampf(required.length()/orig.length(),.63,1.34)
	var angle=Vector2(orig.x,orig.y*length).angle_to(required)
	var sx=1.
	var sy=required.length()/maxf(1.,Vector2(orig.x,orig.y*length).length())
	var local=Transform2D(angle,Vector2(sx*sy,length*sy),0.,joins[key])
	pose[key]=local
	var ankle=pose["Spine"]*local
	var no_roll=Transform2D(deg_to_rad(roll),leg_data[1]+step)
	pose[key+"Paw"]=ankle.affine_inverse()*no_roll

func beat(t,start,apex,end):
	return smoothstep(start,apex,t)*(1.-smoothstep(apex,end,t))

func stride(t,cycle,stance,height):
	var u=fposmod(t,1.)
	var x=cycle*stance*.5
	if u<stance:return Vector2(x-u*cycle,0)
	var f=(u-stance)/(1.-stance)
	return Vector2(lerpf(-x,x,smoothstep(0.,1.,f)),-height*sin(PI*f))

func rogue(key,t):
	var a=t*TAU
	var breathe=sin(a)
	var base=Vector2(3.*cos(a),-6.*breathe)
	var lean=1.5*cos(a)
	var nod=-3.*sin(a+.37)
	var tail=7.*sin(a+.4)
	var curl=9.*sin(a-.64)
	var wind=6.*sin(a*2.)
	var loose=11.*sin(a*2.-1.1)
	var cut=-4.+4.*sin(a-.6)
	var block=-11.+4.*cos(a-.3)
	var knife=5.*sin(a+.64)
	var kris=-7.+3.*cos(a)
	var reach=0.
	var feet=[Vector2.ZERO,Vector2.ZERO]
	var tilt=[0.,0.]
	var compress=1.
	if key=="walk":
		base=Vector2(11.+4.*cos(2.*a),-4.+13.*sin(2.*a-.33))
		lean=10.+4.*sin(a*2.)
		nod=-6.+3.*cos(a*2.)
		tail=6.+10.*sin(a*2.-.8)
		curl=-6.+13.*sin(a*2.-1.5)
		wind=3.+6.*cos(a*2.)
		loose=11.*sin(a*2.-.63)
		cut=-14.-28.*sin(a+.84)
		block=-11.+25.*sin(a+.84)
		knife=-8.-8.*cos(a)
		kris=9.+9.*sin(a)
		for i in 2:
			var step=stride(t+i*.5,314.,.44,53.)
			feet[i]=step+Vector2(71. if i==0 else -74.,0)
			tilt[i]=-step.y*.27*sin(fposmod(t+i*.5-.47,1.)*TAU/.53)
	elif key=="attack" or key=="special":
		var special=key=="special"
		var load_up=beat(t,0.,.26,.46)
		var strike=beat(t,.315,.5,.81)
		var snap=beat(t,.43,.54,.68)
		var follow=beat(t,.51,.665,1.)
		var feint=beat(t,.01,.14,.28)
		base=Vector2(-39.*load_up+(124. if special else 52.)*strike+17.*follow,30.*load_up+6.*snap+13.*follow-(47. if special else 12.)*strike)
		lean=-13.*load_up+(22. if special else 12.)*strike+12.*follow
		nod=12.*load_up-15.*strike
		tail=-12.*load_up+21.*strike-14.*follow
		curl=16.*load_up-15.*snap+26.*follow
		wind=-13.*load_up+13.*strike+8.*follow
		loose=21.*load_up-18.*snap+14.*follow
		cut=31.*load_up-(117. if special else 82.)*strike-25.*follow-6.*snap
		block=-20.*load_up-(73. if special else 38.)*strike-61.*follow-18.*feint
		knife=12.*load_up+23.*strike+48.*follow
		kris=-11.*load_up+(57. if special else 44.)*strike+16.*follow-3.*snap
		reach=(62. if special else 50.)*strike
		feet[0]=Vector2(12.*load_up+32.*follow,-17.*strike)
		feet[1]=Vector2(-12.*load_up+89.*strike+15.*follow,-35.*beat(t,.24,.41,.53))
		tilt[0]=18.*strike
		compress=1.-.084*load_up+.062*strike
	elif key=="hurt":
		var hit=beat(t,0.,.24,1.)
		base=Vector2(-51.,12.)*hit
		lean=-13.*hit
		nod=-14.*hit
		cut=11.*hit
		block=-37.*hit
		wind=15.*hit
		loose=21.*beat(t,.14,.4,1.)
	elif key=="fall":
		var fly=beat(t,0.,.25,.72)
		var down=smoothstep(.21,.78,t)
		var bounce=beat(t,.7,.827,.99)
		base=Vector2(-48.*fly-66.*down,-39.*fly+55.*down-18.*bounce)
		lean=-13.*fly+64.*down-7.*bounce
		nod=-15.*fly-24.*down
		tail=23.*fly-17.*down
		curl=14.*down
		wind=34.*fly-28.*down
		cut=22.*fly-53.*down
		block=-26.*fly-102.*down
		compress=1.-.21*down
		feet[0]=Vector2(-79.*down,-33.*fly)
		feet[1]=Vector2(-75.*down,-65.*fly)
	set_joint("Spine",0.,base)
	set_joint("Chest",lean,Vector2.ZERO,Vector2(1.,compress))
	set_joint("Head",nod)
	set_joint("Tail",tail)
	set_joint("Curl",curl)
	set_joint("Scarf",wind)
	set_joint("Silk",loose)
	set_joint("Cut",cut,Vector2(reach*.86,reach*.34),Vector2.ONE*(1.+reach*.0028))
	set_joint("Kris",kris)
	set_joint("Parry",block,Vector2(reach*.97,reach*.44))
	set_joint("Knife",knife)
	for i in 2:plant(["Rear","Lead"][i],feet[i],tilt[i])

func giant(key,t):
	var a=t*TAU
	var base=Vector2(4.*sin(a),-9.*sin(a))
	var lean=1.1*sin(a-.8)
	var head=3.5*sin(a-.81)
	var trunk=-6.-10.*sin(a+.41)
	var snout=15.*sin(a-.79)
	var tip=13.*sin(a-1.5)
	var ear=4.*sin(a)+11.*beat(t,.45,.49,.57)-7.*beat(t,.51,.58,.7)
	var tail=14.*sin(a*2.)
	var tower=.8*cos(a+.4)
	var flag=2.*sin(a*3.)
	var cloth=13.*sin(a*3.-.89)+4.*cos(a*2.)
	var neck=Vector2.ZERO
	var feet=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
	var tilt=[0.,0.,0.,0.]
	if key=="walk":
		# Lateral sequence gait. Alternate hind/fore contacts, carrying weight
		# on each planted foot for two thirds of a stride.
		var rhythm=a*2.
		base=Vector2(6.*sin(rhythm),11.*cos(rhythm-.35)+3.*cos(rhythm*2.))
		lean=2.1*cos(rhythm-.8)
		head=3.5*cos(rhythm-1.15)
		trunk=-7.-12.*cos(a-.45)
		snout=13.*sin(a-1.2)
		tip=13.*sin(a-2.1)
		ear=6.*sin(rhythm-1.4)
		tail=19.*sin(a+.63)
		tower=-2.4*cos(rhythm+.4)
		flag=3.*sin(rhythm+1.)
		cloth=11.*sin(rhythm-.39)
		for i in 4:
			var f=fposmod(t+[.288,0.,.788,.5][i],1.)
			var swing=clampf((f-.66)/.34,0.,1.)
			feet[i]=stride(f,320.,.66,62. if i%2 else 51.)
			feet[i].x+=24. if i<2 else -24.
			tilt[i]=11.*sin(swing*TAU)
	elif key in ["attack","siege","special"]:
		var load_up=beat(t,0.,.295,.46)
		var hit=beat(t,.324,.50,.83)
		var recoil=beat(t,.50,.64,.84)
		var settle=beat(t,.62,.79,1.)
		var shock=beat(t,.46,.535,.64)
		var lift=beat(t,.055,.315,.5)
		if key=="special":
			# Rock back on the hind pair, suspend both forefeet, then stamp.
			var rear=beat(t,.036,.28,.51)+.13*beat(t,.25,.36,.47)
			base=Vector2(-41.*rear+20.*hit,-52.*rear+43.*hit-23.*recoil+9.*settle)
			lean=-19.*rear+2.*hit-1.8*recoil
			head=-9.*load_up+3.*hit-6.*recoil
			neck=Vector2(-11.*rear+12.*hit,-18.*load_up+9.*shock)
			trunk=-25.*lift-21.*hit+12.*recoil
			snout=-28.*lift-16.*hit+25.*recoil
			tip=-29.*beat(t,.14,.4,.58)+27.*shock-15.*settle
			for i in [1,3]:
				var paw=beat(t,.045 if i==1 else .096,.328,.50 if i==1 else .49)
				feet[i]=Vector2(49.*paw+23.*hit,-paw*(197. if i==1 else 169.))
				tilt[i]=-24.*paw
		elif key=="siege":
			# Level the tusks. Lunge through the gate and absorb the stop.
			var push=beat(t,.287,.5,.945)
			var brace=beat(t,.38,.50,.91)
			base=Vector2(-54.*load_up+89.*push-25.*recoil,17.*load_up+14.*push+13.*shock-8.*recoil)
			lean=-3.*load_up+3.*push
			head=6.*load_up-16.*push+5.*shock
			neck=Vector2(-21.*load_up+39.*push-14.*shock,14.*load_up+14.*push)
			trunk=-11.*load_up-28.*push+14.*shock
			snout=-6.*push-9.*shock+18.*recoil
			tip=8.*push+17.*recoil
			for i in [1,3]:
				var offset=.047 if i==1 else 0.
				feet[i]=Vector2(93.*beat(t,.265+offset,.47+offset,.96),-56.*beat(t,.24+offset,.346+offset,.46+offset)-24.*beat(t,.65+offset,.78+offset,.91+offset))
				tilt[i]=-12.*beat(t,.28,.39,.5)
			feet[0].x=10.*brace
		else:
			# Dip, scoop up sharply with the tusks, then ease back to guard.
			var scoop=beat(t,.364,.537,.91)
			base=Vector2(-31.*load_up+44.*hit,17.*load_up-19.*scoop+8.*settle)
			lean=3.*load_up-5.*scoop
			head=7.*load_up-22.*scoop+6.*settle
			neck=Vector2(-11.*load_up+36.*hit,9.*load_up-15.*scoop)
			trunk=-20.*load_up-4.*hit+12.*recoil
			snout=-16.*load_up-13.*hit+21.*recoil
			tip=-22.*hit+18.*settle
			feet[1]=Vector2(54.*hit,-52.*beat(t,.25,.44,.62))
			tilt[1]=-13.*hit
		tower=-.47*lean-5.*shock+4.*recoil-2.*settle
		ear=6.*load_up-8.*hit+12.*shock-7.*recoil
		tail=22.*load_up-22.*hit+15.*recoil
		flag=4.*load_up+6.*shock-5.*recoil
		cloth=-21.*hit+16.*recoil-8.*settle
	elif key=="hurt":
		var hit=beat(t,0.,.26,1.)
		base=Vector2(-32.,14.)*hit
		lean=-3.*hit
		head=-9.*hit
		trunk=13.*hit
		snout=16.*beat(t,.1,.43,1.)
		tower=-5.*beat(t,.04,.4,.82)
		ear=12.*hit
	elif key=="fall":
		var up=beat(t,0.,.159,.39)
		var knees=smoothstep(.18,.54,t)
		var down=smoothstep(.37,.79,t)
		var settle=beat(t,.73,.83,.98)
		base=Vector2(-34.*up-21.*down,-18.*up+65.*knees+61.*down-11.*settle)
		lean=-4.*up+9.*knees-8.*down
		head=-12.*up-21.*knees+9.*down
		neck=Vector2(12.*knees,-17.*knees)
		trunk=13.*up-17.*knees+13.*down
		snout=12.*up+11.*down
		tip=12.*down
		tower=-18.*down+6.*settle
		flag=-8.*down+5.*settle
		cloth=18.*down-17.*settle
		tail=12.*down
		ear=-11.*down
		for i in 4:
			var fold=knees if i%2 else down
			feet[i]=Vector2((81. if i%2 else -74.)*fold,-43.*fold)
			tilt[i]=(-36. if i%2 else 29.)*fold
	set_joint("Spine",lean,base)
	set_joint("Head",head,neck)
	set_joint("Ear",ear)
	set_joint("Tail",tail)
	set_joint("Castle",tower)
	set_joint("Flag",flag)
	set_joint("Cloth",cloth)
	set_joint("Tusk",0.)
	set_joint("FarTusk",0.)
	set_joint("Trunk",trunk)
	set_joint("Snout",snout)
	set_joint("Tip",tip)
	for i in 4:plant(["Hind","Fore","FarHind","FarFore"][i],feet[i],tilt[i])

func motion(id,key,duration):
	var sequence=Animation.new()
	sequence.length=duration
	sequence.resource_name=key
	sequence.step=duration/32.
	if key in ["idle","walk"]:sequence.loop_mode=Animation.LOOP_LINEAR
	var tracks={}
	for n in avatars:
		if n in ["Tusk","FarTusk"]:continue
		tracks[n]=sequence.add_track(Animation.TYPE_VALUE)
		sequence.track_set_path(tracks[n],NodePath(str(model.get_path_to(avatars[n]))+":transform"))
		sequence.track_set_interpolation_type(tracks[n],Animation.INTERPOLATION_LINEAR)
		sequence.track_set_interpolation_loop_wrap(tracks[n],false)
	for frame in 33:
		var t=frame/32.
		if id==7:rogue(key,t)
		else:giant(key,t)
		if id==9:pose["Spine"].origin.x-=11.
		for n in tracks:sequence.track_insert_key(tracks[n],t*duration,pose[n])
	var cloth_node="ScarfSkin" if id==7 else "FlagSkin"
	var ct=sequence.add_track(Animation.TYPE_VALUE)
	sequence.track_set_path(ct,NodePath(cloth_node+":material:shader_parameter/flow_phase"))
	sequence.track_set_interpolation_type(ct,Animation.INTERPOLATION_LINEAR)
	var amp_t=sequence.add_track(Animation.TYPE_VALUE)
	sequence.track_set_path(amp_t,NodePath(cloth_node+":material:shader_parameter/flow_amp"))
	sequence.track_set_interpolation_type(amp_t,Animation.INTERPOLATION_LINEAR)
	var push_t=sequence.add_track(Animation.TYPE_VALUE)
	sequence.track_set_path(push_t,NodePath(cloth_node+":material:shader_parameter/wind_push"))
	sequence.track_set_interpolation_type(push_t,Animation.INTERPOLATION_LINEAR)
	var mult=2.0 if key in ["idle","walk"] else 1.5
	for frame in 33:
		var u=frame/32.
		var ti=u*duration
		sequence.track_insert_key(ct,ti,TAU*mult*u)
		var gust=sin(PI*u) if key in ["attack","special","siege"] else 0.0
		var damp=(1.0-smoothstep(0.18,0.75,u)) if key=="fall" else 1.0
		var base_amp=22.0 if id==9 else 17.0
		var walk_amp=30.0 if id==9 else 25.0
		sequence.track_insert_key(amp_t,ti,(base_amp if key=="idle" else (walk_amp if key=="walk" else base_amp+16.0*gust))*damp+3.0*(1.0-damp))
		sequence.track_insert_key(push_t,ti,(12.0 if key=="idle" else (30.0 if key=="walk" else 14.0+24.0*gust))*damp)
	return sequence
