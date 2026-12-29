extends "res://../WarTests/rig_company.gd"
# Godot 4.8 --path War --script ../WarTests/rig_porcupine.gd
# Then bake.gd -- 14 and --headless --import.
const ROOT="res://art/characters/14_棘刺豪猪/"
const Q_TIPS=[
	Vector2(95,-535),Vector2(8,-611),Vector2(-109,-596),
	Vector2(-201,-565),Vector2(-282,-491),Vector2(-303,-412),
	Vector2(-312,-342),Vector2(-290,-270),Vector2(-261,-199),Vector2(-224,-166)]
const DURATION={"RESET":.001,"idle":2.4,"walk":355.*80./600./120.,"attack":.48,"special":.46,"fall":.64,"hurt":.32}
const SAMPLES={"RESET":1,"idle":48,"walk":40,"attack":48,"special":60,"fall":32,"hurt":20}

func _initialize():call_deferred("assemble")

func assemble():
	id=14
	texture=load(ROOT+"动画/部件.png")
	actor=Node2D.new()
	actor.name="Bramble"
	skeleton=Skeleton2D.new()
	skeleton.name="Skeleton2D"
	actor.add_child(skeleton)
	skeleton.owner=actor
	library=AnimationLibrary.new()
	build()
	for clip in DURATION:animate(clip)
	var player=AnimationPlayer.new()
	player.name="AnimationPlayer"
	actor.add_child(player)
	player.owner=actor
	player.add_animation_library("",library)
	player.autoplay="idle"
	var packed=PackedScene.new()
	var err=packed.pack(actor)
	if err==OK:err=ResourceSaver.save(packed,ROOT+"动画/Model.tscn")
	print("Bramble ",bones.size()," bones ",error_string(err))
	if err==OK and "--review" in OS.get_cmdline_user_args():await review(player)
	else:actor.free()
	quit(err)

func build():
	waist=Vector2(-8,-237)
	neck=Vector2(114,-307)
	part("Body",[369,10,654,336],[510,197],.98,waist,5,[["Bib",512,145,Vector2.UP,49.]])
	part("Head",[9,38,332,317],[175,254],1.025,neck,11,[["Crest",179,120,Vector2.UP,40.]])
	part("Mane",[703,379,1006,650],[901,517],1.09,[-31,-317],1,[["Tuft",818,475,Vector2.LEFT,49.]])
	for i in Q_TIPS.size():
		var root_point=Vector2(33.-13.*i,-327.+11.*i)
		var relative=Q_TIPS[i]-root_point
		part("Quill"+str(i),[710,32,998,311],[941,253],relative.length()/299.,root_point,0)
	part("FarArm",[395,351,632,677],[462,429],.86,[119,-272],4,[["FarElbow",507,496,Vector2(.52,.85),29.],["FarHand",554,571,Vector2(.48,.88),24.]])
	part("Arm",[32,380,316,647],[158,446],.93,[-92,-295],10,[["Elbow",120,501,Vector2(-.2,.98),29.],["Hand",209,549,Vector2.RIGHT,28.]])
	part("Rear",[43,703,303,997],[207,786],.686,[-116,-139],3,[["RearKnee",170,850,Vector2.DOWN,35.],["RearFoot",133,916,Vector2.DOWN,24.]])
	part("Lead",[383,712,640,993],[509,811],1.0,[68,-169],2,[["LeadKnee",524,868,Vector2.DOWN,32.],["LeadFoot",529,919,Vector2.DOWN,24.]])
	feet.Rear=rest.RearFoot
	feet.Lead=rest.LeadFoot

func perform(clip,t):
	var p=t*TAU
	var jog=clip=="walk"
	var idle=clip=="idle"
	var step=sin(p) if jog else 0.
	var lift=sin(p)*sin(p) if jog else 0.
	var breath=sin(p) if idle else 0.
	var look=pulse(t,.55,.68,.75,.93) if idle else 0.
	var a=t if clip=="attack" else 0.
	var windup=pulse(a,0.,.24,.30,.49)
	var jab=pulse(a,.31,.49,.54,.82)
	var settle=pulse(a,.60,.79,.82,1.)
	var s=t if clip=="special" else 0.
	var tuck=pulse(s,0.,.083,.108,.245)
	var burst=pulse(s,.08,.185,.255,.60)
	var recoil=pulse(s,.23,.44,.52,.8)
	var pain=pulse(t,0.,.22,.28,1.) if clip in ["hurt","fall"] else 0.
	var drop=smoothstep(.2,.85,t) if clip=="fall" else 0.
	var bounce=pulse(t,.7,.82,.87,1.) if clip=="fall" else 0.
	var shift=Vector2(5.*breath+10.*step-42.*windup+78.*jab+12.*settle-15.*tuck-20.*burst-57.*pain-38.*drop,
		8.*breath-18.*lift+16.*windup+5.*jab+10.*settle+36.*tuck-24.*burst+23.*recoil+17.*pain+63.*drop-12.*bounce)
	var lean=1.8*breath+5.*float(jog)-8.*windup+16.*jab+3.*settle+10.*tuck-4.*burst+4.*recoil-14.*pain-50.*drop
	var torso=Transform2D(deg_to_rad(lean),waist+shift)
	var attach=func(k):return torso*(rest[k]-waist)
	pose.Body=torso
	bend("Bib",Vector2(3.*breath,-3.*breath),-4.*jab)
	var nod=lean*.59+2.*step-5.*look+12.*tuck+4.*pain-18.*drop
	pose.Head=Transform2D(deg_to_rad(nod),attach.call("Head")+Vector2(6.*look-10.*tuck,-5.*breath+9.*lift+23.*tuck+26.*burst+28.*pain+47.*drop))
	bend("Crest",Vector2(-5.*step-11.*jab,3.*breath),5.*windup-6.*jab+6.*burst-4.*pain)
	pose.Mane=Transform2D(deg_to_rad(lean),attach.call("Mane"))
	bend("Tuft",Vector2(-3.*breath,8.*step),-4.*burst)
	# Raise the fan in a travelling wave. Middle quills lead, low tips
	# spring back half a beat later and continue to flex on the recovery.
	for i in Q_TIPS.size():
		var key="Quill"+str(i)
		var base=rest[key]
		var fan=1.-float(i)/4.5
		var delay=.05*absf(fan)
		var spring=pulse(s,.08+delay,.185+delay,.28+delay,.63+delay)
		var flutter=sin(p*2.-i*.29)*4.1 if jog else sin(p-i*.27)*2.6 if idle else 0.
		var deg=flutter+lean*.74+4.*windup-12.*jab+5.*settle-13.*fan*tuck+28.*fan*spring-9.*fan*recoil
		var v=Q_TIPS[i]-base
		var angle=Vector2(-216.,-205.).angle_to(v)+deg_to_rad(deg)
		var spike=Transform2D(angle,attach.call(key)+v.normalized()*(52.*spring-25.*tuck))
		pose[key]=spike
	var anchor=attach.call("Arm")
	var guard=lean+19.*step-24.*windup+14.*jab-34.*tuck-12.*burst-7.*pain
	var raise=Transform2D(deg_to_rad(guard),anchor)
	var elbow=raise*(rest.Elbow-rest.Arm)
	var hand=raise*(rest.Hand-rest.Arm)
	chain("Arm","Elbow","Hand",anchor,elbow,hand,guard-9.*windup+6.*settle)
	anchor=attach.call("FarArm")
	var angle=deg_to_rad(-59.*jab-21.*windup-8.*settle+15.*step-12.*tuck-19.*burst+17.*pain-38.*drop)
	var axis=Transform2D(angle,anchor)
	var push=Vector2(39.*jab,9.*jab+5.*breath+7.*step)
	elbow=axis*(rest.FarElbow-rest.FarArm)+push*.4
	hand=axis*(rest.FarHand-rest.FarArm)+push
	chain("FarArm","FarElbow","FarHand",anchor,elbow,hand,rad_to_deg(angle)+5.*jab)
	for k in ["Rear","Lead"]:
		var f=fposmod(t+(.5 if k=="Lead" else 0.),1.)
		var flight=smoothstep(.49,.985,f)
		var stride_x=(.25-f+flight)*355. if jog else 0.
		var up=sin(PI*flight) if jog else 0.
		var pad=feet[k]+Vector2(stride_x,-47.*up)
		pad.x+=(-19. if k=="Rear" else 19.)*(burst+recoil)
		var hip=attach.call(k).lerp(rest[k],.42)
		var knee=hip.lerp(pad,.49)+Vector2(8.*up+18.*(settle+windup+recoil+tuck),0.)
		if drop>0.:
			hip=hip.lerp(Vector2(-39.,-105.) if k=="Rear" else Vector2(54.,-136.),drop)
			pad=pad.lerp(Vector2(61. if k=="Rear" else 211.,-62.),drop)
			knee=knee.lerp(hip.lerp(pad,.56)-Vector2(0.,29.),drop)
		chain(k,k+"Knee",k+"Foot",hip,knee,pad,11.*up+13.*drop)

func animate(clip):
	var anim=Animation.new()
	anim.resource_name=clip
	anim.length=DURATION[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count=SAMPLES[clip]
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
	library.add_animation(clip,anim)

func review(player):
	var view=SubViewport.new()
	view.transparent_bg=true
	view.size=Vector2i(1000,880)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(actor)
	actor.position=Vector2(436,760)
	var sheet=Image.create(1200,1408,false,Image.FORMAT_RGBA8)
	var shots=[["idle",0.],["idle",.65],["walk",.27],["walk",.5],["attack",.31],["attack",.5],["attack",.68],["hurt",.25],["special",.08],["special",.21],["special",.49],["fall",.92]]
	for i in shots.size():
		player.play(shots[i][0])
		player.pause()
		player.seek(shots[i][1]*player.current_animation_length,true)
		await RenderingServer.frame_post_draw
		var pic=view.get_texture().get_image()
		pic.convert(Image.FORMAT_RGBA8)
		print(shots[i]," ",pic.get_used_rect())
		pic.fix_alpha_edges()
		pic.resize(400,352,Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(pic,Rect2i(0,0,400,352),Vector2i(i%3*400,floori(i/3.)*352))
	sheet.save_png(OS.get_environment("TEMP")+"/porcupine-review.png")
	view.free()
