extends "res://../WarTests/rig_company.gd"
# Edit this rig, then rebuild the native scene and the battle atlas with:
# godot --path War --script ../WarTests/rig_penguin.gd
# godot --path War --script ../WarTests/bake.gd -- 13
const ROOT="res://art/characters/13_凝霜企鹅/"

func _initialize():call_deferred("assemble")

func assemble():
	id=13
	texture=load(ROOT+"动画/部件.png")
	assert(texture.get_size()==TEX_SIZE_1254)
	actor=Node2D.new()
	actor.name="FrostSkipper"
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
	if err==OK:err=ResourceSaver.save(packed,ROOT+"动画/Model.tscn")
	print("Frost Skipper ",bones.size()," bones ",error_string(err))
	if err!=OK:
		actor.free()
		quit(1)
		return
	if "--proof" in OS.get_cmdline_user_args():await review(player)
	else:actor.free()
	quit()

func build():
	waist=Vector2(-4,-201)
	neck=Vector2(40,-331)
	part("Rear",[60,900,366,1169],[276,943],.52,[-153,-103],2,[["Heel",265,1015,Vector2.DOWN,56.]])
	part("Lead",[464,901,774,1146],[550,937],.55,[121,-104],3,[["Sole",563,1012,Vector2.DOWN,56.]])
	part("Body",[428,54,839,426],[633,246],.91,waist,5,[["Belly",635,297,Vector2.DOWN,82.]])
	part("Head",[11,70,424,395],[222,353],.754,neck,8,[["Jaw",233,319,Vector2.DOWN,52.]])
	part("Crest",[846,911,1220,1144],[1190,1105],.554,[79,-514],9,[["Tuft",1096,1054,Vector2.LEFT,74.]],"Head")
	part("Scarf",[858,111,1238,364],[1040,184],.76,[44,-324],11,[["Fold",984,250,Vector2.DOWN,49.]])
	actor.get_node("ScarfArt").material=make_cloth_mat(Vector2(1050.,173.)/TEX_SIZE_1254,Vector2(360.,187.)/TEX_SIZE_1254,Vector2(-.18,.98),.1,.94,1.24,-1.,-1.,0.,.05,0.,4.,1.8,5.,Vector2(-.93,.25),.13,.05,Color(.7,.87,1.))
	part("FarArm",[37,525,397,760],[354,613],.577,[-85,-304],1,[["FarBlade",173,642,Vector2.LEFT,62.]])
	# The cuff overlaps a soft tapered flipper root tucked into the breast.
	part("Shoulder",[38,535,182,728],[112,638],1.1,[116,-293],6,[["ShoulderTip",140,631,Vector2.RIGHT,36.]])
	# A taper where the root disappears inside the brass cuff. This keeps both
	# exposed corners inside the silhouette even through the sharp downstroke.
	var shoulder=actor.get_node("ShoulderArt")
	var vertices=shoulder.polygon
	for i in vertices.size():
		var v=vertices[i]-rest.Shoulder
		v.y*=lerpf(.98,.49,smoothstep(5.,72.,v.x))
		vertices[i]=rest.Shoulder+v
	shoulder.polygon=vertices
	part("Arm",[449,529,826,770],[488,650],.65,[167,-309],7,[["Blade",649,662,Vector2.RIGHT,47.]])
	part("Orb",[867,466,1216,809],[1040,638],.444,[331,-434],14)

func perform(clip,t):
	var walk=clip=="walk"
	var p=t*TAU
	var breath=sin(p) if clip=="idle" else 0.
	var sway=sin(p-.69) if clip=="idle" else 0.
	var step=sin(p) if walk else 0.
	var pace=cos(p*2.) if walk else 0.
	var hop=sin(p)*sin(p) if walk else 0.
	var big=clip=="special"
	var a=t if big or clip=="attack" else 0.
	# Rock over the back foot, extend through the planted toe, let the blade
	# catch up last. The pool shot leaves the ground for a higher release.
	var dip=pulse(a,.0,.235,.255,.45)
	var thrust=pulse(a,.27,.505,.55,.87)
	var launch=pulse(a,.255,.452,.49,.715) if big else 0.
	var settle=pulse(a,.57,.735,.755,.975)
	var shake=pulse(a,.49,.58,.60,.735)
	var scoop=pulse(a,.025,.26,.29,.472)
	var whip=pulse(a,.365,.559,.578,.785)
	var drag=pulse(a,.075,.32,.345,.503)
	var check=pulse(a,.623,.785,.80,.995)
	var death=t if clip=="fall" else 0.
	var roll=smoothstep(.18,.81,death)
	var landing=pulse(death,.69,.82,.83,.95)
	var pain=pulse(t,0.,.19,.21,1.) if clip=="hurt" else pulse(death,0.,.17,.19,.51)
	var nod=pulse(t,.63,.68,.69,.8) if clip=="idle" else 0.
	var dx=4.*sway-31.*pain+8.*step-56.*dip+53.*thrust-12.*shake-12.*check-29.*roll
	var dy=6.*breath-18.*hop+9.*pain+28.*dip-99.*launch-16.*thrust+(32. if big else 22.)*settle-3.*roll+6.*landing
	var tilt=1.5*breath-4.*step-11.*pain-16.*dip+17.*thrust-10.*launch-5.*check-68.*roll
	var torso=Transform2D(deg_to_rad(tilt),waist+Vector2(dx,dy))
	var at=func(k):return torso*(rest[k]-waist)
	pose.Body=torso
	bend("Belly",Vector2(3.*sway,6.*pace-6.*dip+6.*thrust),2.*sway+5.*roll)
	pose.Head=Transform2D(deg_to_rad(.72*tilt-5.*nod+3.*pace-8.*launch-6.*thrust+10.*shake+4.*landing),at.call("Head")+Vector2(-6.*pain,3.*breath+4.*pace+2.*dip))
	bend("Jaw",Vector2(0,2.*sway+3.*shake),0.)
	bend("Crest",Vector2.ZERO,3.*sway+6.*pace-20.*drag+24.*whip-18.*check+16.*pain-8.*roll)
	bend("Tuft",Vector2.ZERO,5.*breath-8.*step+7.*shake-16.*launch+12.*roll)
	pose.Scarf=Transform2D(deg_to_rad(tilt+8.*dip-6.*whip),at.call("Scarf")+Vector2(0.,12.*dip))
	bend("Fold",Vector2(-6.*hop-14.*whip,6.*step+9.*drag),4.*sway+6.*step+16.*whip-12.*check)
	var far=3.*breath+13.*step+52.*dip-12.*thrust+29.*launch+16.*settle-21.*pain-42.*roll
	pose.FarArm=Transform2D(deg_to_rad(far),at.call("FarArm")-Vector2(48.*thrust,0.))
	bend("FarBlade",Vector2.ZERO,4.*sway+5.*pace+7.*shake)
	# Ball travels with the blade through a low wind-up. A small shoulder roll
	# compensates for the torso rotation so the actual release aligns with FX.
	var turn=2.*sway+5.*step+61.*scoop-(48. if big else 30.)*whip+19.*check-20.*pain-38.*roll
	pose.Shoulder=Transform2D(deg_to_rad(turn-10.),at.call("Shoulder"))
	bend("ShoulderTip",Vector2.ZERO,2.*sway)
	var joint=at.call("Shoulder")+Vector2(52,-15).rotated(deg_to_rad(turn))
	pose.Arm=Transform2D(deg_to_rad(turn),joint)
	var bend_angle=3.*sway+5.*pace+12.*drag-12.*shake+9.*check
	bend("Blade",Vector2.ZERO,bend_angle)
	var orb=pose.Arm*pose.Blade*Vector2(63.,-126.+6.*sway)
	var scale_ball=1.+.04*breath+.15*dip+(.43*thrust if big else 0.)
	if clip in ["attack","special"]:
		scale_ball*=1.-smoothstep(.493,.5,a)+smoothstep(.79,.985,a)
	if clip=="fall":scale_ball*=1.-smoothstep(.08,.42,t)
	pose.Orb=Transform2D((p if clip=="idle" else .1*step)+.55*dip-.72*thrust,Vector2.ONE*maxf(.001,scale_ball),0.,orb)
	for foot in ["Rear","Lead"]:
		var side=-1. if foot=="Rear" else 1.
		var f=fposmod(t+(.5 if side<0 else 0.),1.)
		var stride=0.
		var lift=0.
		if walk:
			var swing=clampf((f-.50)*2.,0.,1.)
			stride=85.-340.*minf(f,.50)+170.*smoothstep(0.,1.,swing)
			lift=sin(PI*swing)
		var kick=thrust if side<0. else dip
		var pad=rest[foot]+Vector2(stride*.76+side*(14.*settle+16.*launch)+(47.*thrust if side<0. else -35.*dip),-35.*lift-97.*launch-26.*kick)
		var angle=-side*10.*lift+side*(17.*launch-12.*kick)
		pad=pad.lerp(at.call(foot)+Vector2(0,-58.),roll)
		pose[foot]=Transform2D(deg_to_rad(angle-60.*roll),pad)
		bend("Heel" if foot=="Rear" else "Sole",Vector2.ZERO,-7.*lift-12.*roll)

func animate(clip):
	var anim=Animation.new()
	anim.resource_name=clip
	anim.length={"idle":2.28,"walk":340.*76./600./112.,"attack":.56,"special":.56,"hurt":.32,"fall":.64,"RESET":.001}[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count={"idle":52,"walk":40,"attack":48,"special":52,"hurt":16,"fall":28,"RESET":1}[clip]
	var frames=[]
	for j in range(count+(0 if looping else 1)):
		pose={}
		for k in bones:pose[k]=bones[k].rest
		perform(clip,float(j)/count)
		frames.append(pose)
		if clip in ["attack","special"] and j%(count/4)==0:print(clip," ",j, " orb=",pose.Orb.origin*76./600.)
	for k in bones:
		for prop in (["position","rotation","scale"] if k=="Orb" else ["position","rotation"]):
			var values=[]
			for frame in frames:
				var x=frame[k]
				values.append(x.origin if prop=="position" else (x.get_scale() if prop=="scale" else x.get_rotation()))
			var track=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath("Skeleton2D/"+str(skeleton.get_path_to(bones[k]))+":"+prop))
			anim.track_set_interpolation_type(track,Animation.INTERPOLATION_CUBIC_ANGLE if prop=="rotation" else Animation.INTERPOLATION_CUBIC)
			for j in (1 if values.count(values[0])==values.size() else values.size()):anim.track_insert_key(track,anim.length*j/count,values[j])
	var cloth=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(cloth,NodePath("ScarfArt:material:shader_parameter/flow_phase"))
	anim.track_set_interpolation_type(cloth,Animation.INTERPOLATION_LINEAR)
	for j in range(count+(0 if looping else 1)):anim.track_insert_key(cloth,anim.length*j/count,2.*TAU*j/count)
	library.add_animation(clip,anim)

func review(player):
	var view=SubViewport.new()
	view.transparent_bg=true
	view.size=Vector2i(920,820)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(actor)
	actor.position=Vector2(421,672)
	var sheet=Image.create(1380,1640,false,Image.FORMAT_RGBA8)
	var shots=[["idle",0.],["idle",.65],["walk",.27],["walk",.53],["attack",.23],["attack",.47],["attack",.6],["hurt",.25],["special",.28],["special",.45],["special",.69],["fall",.92]]
	for i in shots.size():
		player.play(shots[i][0])
		player.pause()
		player.seek(shots[i][1]*player.current_animation_length,true)
		await RenderingServer.frame_post_draw
		var pic=view.get_texture().get_image()
		pic.convert(Image.FORMAT_RGBA8)
		pic.fix_alpha_edges()
		pic.resize(460,410,Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(pic,Rect2i(0,0,460,410),Vector2i(i%3*460,floori(i/3.)*410))
	sheet.save_png(OS.get_environment("TEMP")+"/peng-check.png")
	view.free()
