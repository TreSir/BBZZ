extends "res://../WarTests/rig_company.gd"
# Run with --script ../WarTests/rig_lynx.gd, then bake.gd -- 15 and import.
const DIR="res://art/characters/15_萤灯灵猫/"
const Gem=preload("res://fx/skills/lynx_gem.gdshader")

func _initialize():call_deferred("assemble")

func assemble():
	id=15
	texture=load(DIR+"动画/部件.png")
	assert(texture.get_size()==Vector2(1254,1254))
	actor=Node2D.new()
	actor.name="LanternLynx"
	skeleton=Skeleton2D.new()
	skeleton.name="Skeleton2D"
	actor.add_child(skeleton)
	skeleton.owner=actor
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
	if err==OK:err=ResourceSaver.save(packed,DIR+"动画/Model.tscn")
	print(actor.name," ",bones.size()," bones ",error_string(err))
	actor.free()
	quit(err)

func build():
	part("Spine",[40,44,814,474],[505,300],.56,[-20.,-239.],4,[["Rump",355,264,Vector2.LEFT,148.]])
	part("Bob",[107,964,310,1195],[242,1116],.65,[-197.,-271.],0,[["Curl",186,1060,Vector2.UP,51.]])
	part("Mask",[793,4,1238,473],[1015,405],.786,[111.,-299.],10,[
		["NearEar",967,255,Vector2.UP,61.],["FarEar",1112,228,Vector2.UP,61.]])
	# Two independent ear fans across the V-shaped notch between them.
	var mask=actor.get_node("MaskArt")
	var mask_uv=mask.uv
	var verts_mask=mask.polygon
	for i in mask_uv.size():
		var p=mask_uv[i]
		p.x+=32.*smoothstep(116.,196.,p.y)*(1.-smoothstep(793.,878.,p.x))
		mask_uv[i]=p
		verts_mask[i]=rest.Mask+(p-Vector2(1015.,405.))*.786
	mask.uv=mask_uv
	mask.polygon=verts_mask
	var weights=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	for p in mask.uv:
		var w=1.-smoothstep(198.,303.,p.y)
		var right=smoothstep(1011.,1060.,p.x)
		weights[0].append(1.-w)
		weights[1].append(w*(1.-right))
		weights[2].append(w*right)
	for i in 3:mask.set_bone_weights(i,weights[i])
	part("Chain",[492,732,740,1249],[618,760],.435,[100.,-239.],8,[
		["Link",618,856,Vector2.DOWN,21.],["Lamp",618,950,Vector2.DOWN,21.]])
	# The chain is narrower than the lantern. Pinch its upper UV window so
	# neither of the adjacent feet can appear when the chain swings out.
	var links=actor.get_node("ChainArt")
	var atlas=links.uv
	var verts=links.polygon
	for i in atlas.size():
		var p=atlas[i]
		p.x=618.+(p.x-618.)*lerpf(.31,1.,smoothstep(906.,938.,p.y))
		atlas[i]=p
		verts[i]=rest.Chain+(p-Vector2(618.,760.))*.435
	links.uv=atlas
	links.polygon=verts
	var chain_weights=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	for v in atlas:
		var link=smoothstep(832.,879.,v.y)
		var lamp=smoothstep(924.,964.,v.y)
		chain_weights[0].append(1.-link)
		chain_weights[1].append(link-lamp)
		chain_weights[2].append(lamp)
	for i in 3:links.set_bone_weights(i,chain_weights[i])
	for panel in [mask,links]:
		panel.material=ShaderMaterial.new()
		panel.material.shader=Gem
		panel.material.set_shader_parameter("face",panel==mask)
	limb("FarHind",[51,490,302,910],200,590,120,746,143,846,Vector2(-128.,-237.),Vector2(-72.,-48.),1)
	limb("Hind",[359,486,582,919],477,585,431,741,480,850,Vector2(-155.,-225.),Vector2(-213.,-31.),5)
	limb("FarPaw",[655,492,879,913],764,584,736,701,778,845,Vector2(4.,-233.),Vector2(88.,-53.),2)
	limb("Paw",[900,488,1211,915],1041,575,996,702,1092,851,Vector2(-8.,-217.),Vector2(7.,-32.),6)

func limb(k,box,x,y,bx,by,px,py,root_at,foot_at,z):
	part(k,box,[x,y],.72,root_at,z,[[k+"Joint",bx,by,Vector2.DOWN,60.],[k+"Pad",px,py,Vector2.DOWN,39.]])
	# Start paw influence upstream of the toes. A horizontal mask would fold
	# the bent ankle across the leading toes as the planted paw flattens.
	var mesh=actor.get_node(k+"Art")
	var w=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	for v in mesh.uv:
		var ankle=smoothstep(-86.,14.,v.y-py+(.56 if k=="Paw" else .24)*(v.x-px))
		var joint=smoothstep(-78.,58.,v.y-by)
		w[0].append((1.-joint)*(1.-ankle))
		w[1].append(joint*(1.-ankle))
		w[2].append(ankle)
	for i in 3:mesh.set_bone_weights(i,w[i])
	feet[k]=foot_at

func perform(clip,t):
	var loop=t*TAU
	var idle=clip=="idle"
	var walk=clip=="walk"
	var cast=clip=="special"
	var attack=clip=="attack"
	var prone=clip=="fall"
	var breath=sin(loop) if idle else 0.
	var step=sin(loop*2.-.65) if walk else 0.
	var trot=cos(loop) if walk else 0.
	var look=pulse(t,.29,.41,.51,.76) if idle else 0.
	var charge=pulse(t,.0,.27,.32,.46) if attack or cast else 0.
	var launch=pulse(t,.29,.49,.51,.72) if attack or cast else 0.
	var settle=pulse(t,.52,.7,.74,.97) if attack or cast else 0.
	var lift=launch if cast else 0.
	var hit=pulse(t,0.,.19,.28,.86) if clip=="hurt" or prone else 0.
	var down=smoothstep(.14,.75,t) if prone else 0.
	var skid=sin(t*PI) if prone else 0.
	var shift=Vector2(4.*breath-7.*trot-23.*charge+13.*launch-8.*settle-27.*hit-24.*down,
		5.*breath-14.*step+9.*charge-47.*lift-24.*launch+8.*settle+10.*hit+110.*down)
	var pitch=1.2*breath-3.6*trot+3.*charge-6.*lift-8.*launch+4.*settle-7.*hit+7.*skid
	var body=Transform2D(deg_to_rad(pitch),rest.Spine+shift)
	var at=func(k):return body*(rest[k]-rest.Spine)
	pose.Spine=body
	bend("Rump",Vector2(-3.*step,7.*trot-2.*breath-13.*skid),3.*trot+4.*down)
	var bob=-8.*breath+9.*look+21.*trot-12.*step-12.*charge+19.*launch-43.*down+18.*hit
	pose.Bob=Transform2D(deg_to_rad(bob),at.call("Bob")+Vector2(0.,7.*trot-2.*breath-13.*skid))
	bend("Curl",Vector2.ZERO,6.*breath-15.*step+13.*settle-8.*look)
	var tilt=-1.8*breath-5.*look+2.*trot+8.*charge-5.*lift-12.*launch+7.*settle-8.*hit+17.*down
	pose.Mask=Transform2D(deg_to_rad(tilt),at.call("Mask")+Vector2(8.*look+6.*launch,5.*step-11.*look+8.*down))
	var ear=2.*breath+5.*step-17.*charge-11.*hit+6.*launch-7.*settle-19.*down
	bend("NearEar",Vector2.ZERO,ear-(12.*pulse(t,.64,.661,.68,.73) if idle else 0.))
	bend("FarEar",Vector2.ZERO,ear+(9.*pulse(t,.67,.695,.71,.78) if idle else 0.))
	# Angles are in world space. Each link follows the collar a fraction
	# later, then the heavy glass swings through vertical on the return.
	var a=t if attack or cast else 0.
	var pendulum=loop*(2. if idle else 1.)
	var amplitude=12. if idle else (23. if walk else 0.)
	var pull=pulse(a,.0,.20,.22,.395)
	var snap=pulse(a,.225,.44,.485,.715)
	var sling=pulse(a,.29,.49,.525,.765)
	var weight=pulse(a,.336,.52,.565,.804)
	var back=pulse(a,.55,.755,.78,.921)
	var catch_up=pulse(a,.735,.88,.9,1.)
	var root_angle=-23.+amplitude*sin(pendulum)+4.*look+32.*pull-69.*snap+29.*back-14.*catch_up-17.*hit-54.*down
	var lower=-18.+amplitude*sin(pendulum-.39)+5.*step+29.*pull-70.*sling+22.*back-8.*catch_up-12.*hit-57.*down
	var glass=-8.+amplitude*.81*sin(pendulum-.78)+7.*step+22.*pull-65.*weight+17.*back-57.*down
	if cast:
		root_angle+=12.*snap
		lower+=24.*sling
		glass+=47.*weight
	var anchor=at.call("Chain")
	var mid=anchor+Vector2.DOWN.rotated(deg_to_rad(root_angle))*41.76
	var end=mid+Vector2.DOWN.rotated(deg_to_rad(lower))*40.89
	chain("Chain","Link","Lamp",anchor,mid,end,glass)
	for k in feet:
		var hind=k.ends_with("Hind")
		var far=k.begins_with("Far")
		var hip=at.call(k)
		if hind:hip+=Vector2(0.,7.*trot-2.*breath-13.*skid)
		var foot=feet[k]
		var toe=0.
		var up=0.
		if walk:
			# Light diagonal trot. The contact segment travels backwards
			# exactly as quickly as the actor travels over the ground.
			var f=fposmod(t+(.5 if far==hind else 0.)+(.065 if hind else 0.),1.)
			var air=clampf((f-.41)/.59,0.,1.)
			var swing=smoothstep(0.,1.,air)
			var center=-160. if hind else 3.
			up=sin(air*PI)
			foot.x=center+603.*(.205-f+swing)
			foot.y-=up*(72. if hind else 101.)
			toe=up*(43.-90.*air)
		else:
			var reach=launch*(1. if far else .48) if not hind else 0.
			foot.x+=(-31. if hind else 44.)*down+27.*reach-12.*hit
			foot.y-=reach*(119. if cast else 53.)
			toe=-26.*reach+13.*down
			if k=="FarPaw":
				foot+=Vector2(12.*look,-25.*look)
		var knee=hip.lerp(foot,.48)+Vector2((-38. if hind else -27.)-17.*up-(34. if hind else 9.)*down,14.*down)
		chain(k,k+"Joint",k+"Pad",hip,knee,foot,toe)
	extra.glow=.18+.1*breath+.13*step+.51*charge+.82*launch+.27*settle-.17*down
	extra.blink=pulse(t,.157,.174,.179,.215) if idle else maxf(down,hit)

func animate(clip):
	var anim=Animation.new()
	anim.resource_name=clip
	anim.length={"idle":2.8,"walk":603.*80./600./114.,"attack":.64,"special":.66,"hurt":.32,"fall":.64,"RESET":.001}[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count={"idle":78,"walk":40,"attack":40,"special":48,"hurt":16,"fall":24,"RESET":1}[clip]
	var frames=[]
	var aux=[]
	for i in count+(0 if looping else 1):
		pose={}
		extra={}
		perform(clip,float(i)/count)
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
	for panel in ["MaskArt","ChainArt"]:
		for prop in (["blink","ignition"] if panel=="MaskArt" else ["ignition"]):
			var n=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(n,NodePath(panel+":material:shader_parameter/"+prop))
			for j in aux.size():anim.track_insert_key(n,anim.length*j/count,aux[j].blink if prop=="blink" else aux[j].glow)
	library.add_animation(clip,anim)
