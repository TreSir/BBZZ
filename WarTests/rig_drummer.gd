extends "res://../WarTests/rig_company.gd"
const ROOT="res://art/characters/12_青鼓蛙师/"

# Build the frog only. Reuse company's native weighted mesh and joint tools.
# godot --path War --script ../WarTests/rig_drummer.gd
# godot --path War --script ../WarTests/bake.gd -- 12
func _initialize():call_deferred("assemble")

func assemble():
	texture=load(ROOT+"动画/部件.png")
	var img=texture.get_image()
	assert(img.get_size()==Vector2i(1254,1254))
	var icon=img.get_region(Rect2i(825,828,425,425))
	icon.save_png(ProjectSettings.globalize_path(ROOT+"技能.png"))
	actor=Node2D.new()
	actor.name="LotusDrummer"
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
	print("青鼓蛙师 ",bones.size()," bones ",error_string(err))
	if err!=OK:
		actor.free()
		quit(1)
		return
	var view=SubViewport.new()
	view.transparent_bg=true
	view.size=Vector2i(1000,880)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(actor)
	actor.position=Vector2(555,790)
	actor.scale=Vector2.ONE*1.04
	var sheet=Image.create(1500,1760,false,Image.FORMAT_RGBA8)
	var shots=[["idle",0.],["idle",.65],["walk",.27],["walk",.5],["attack",.31],["attack",.5],["attack",.68],["hurt",.25],["special",.35],["special",.50],["special",.69],["fall",.92]]
	for i in shots.size():
		player.play(shots[i][0])
		player.pause()
		player.seek(shots[i][1]*player.current_animation_length,true)
		await RenderingServer.frame_post_draw
		var pic=view.get_texture().get_image()
		pic.convert(Image.FORMAT_RGBA8)
		print(shots[i]," ",pic.get_used_rect())
		pic.fix_alpha_edges()
		if i==0:pic.get_region(Rect2i(110,83,845,756)).save_png(ProjectSettings.globalize_path(ROOT+"立绘.png"))
		pic.resize(500,440,Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(pic,Rect2i(0,0,500,440),Vector2i(i%3*500,floori(i/3.)*440))
	sheet.save_png(OS.get_environment("TEMP")+"/drum-check.png")
	view.free()
	quit()

func build():
	waist=Vector2(-14,-201)
	neck=Vector2(-33,-335)
	leg("Rear",[28,843,301,1240],170,922,1012,1092,1234,Vector2(-74,-148),Vector2(-90,-67))
	leg("Lead",[450,843,764,1240],561,922,1007,1092,1234,Vector2(36,-148),Vector2(52,-67))
	part("Body",[434,27,820,421],[630,239],.648,waist,5,[["Hem",636,291,Vector2.DOWN,62.]])
	part("Head",[15,47,420,408],[230,349],.965,neck,8,[["Chin",236,304,Vector2.DOWN,42.]])
	part("Ribbon",[818,504,1250,764],[1193,570],.50,[-195,-475],0,[["Silk",1082,580,Vector2.LEFT,57.],["Tip",950,602,Vector2.LEFT,76.]],"Head")
	actor.get_node("RibbonArt").material=make_cloth_mat(Vector2(1193.,570.)/TEX_SIZE_1254,Vector2(380.,210.)/TEX_SIZE_1254,Vector2(-0.98,0.16),0.08,0.92,1.25,-1.,628./TEX_SIZE_1254.y,0.12,0.035,1.30,19.,9.0,5.8,Vector2(-0.98,0.18),0.20,0.15,Color(1.0,0.88,0.48,1.0))
	part("FarArm",[423,424,810,828],[495,706],.61,[56,-267],4,[["FarElbow",574,701,Vector2.RIGHT,26.],["FarHand",660,661,Vector2(.76,-.65),41.]])
	part("Arm",[30,425,408,828],[98,707],.67,[-98,-258],11,[["Elbow",174,706,Vector2.RIGHT,28.],["Hand",251,659,Vector2(.81,-.59),41.]])
	part("Drum",[838,16,1246,416],[1044,219],.62,[161,-191],9,[["Tassel",1166,260,Vector2(-.15,.98),58.]])

func perform(clip,t):
	var p=t*TAU
	var jog=clip=="walk"
	var soft=clip=="idle"
	var big=clip=="special"
	var play=big or clip=="attack"
	var a=t if play else 0.
	var rest_beat=sin(p*2.) if soft else 0.
	var drift=sin(p-.74) if soft else 0.
	var look=pulse(t,.54,.63,.66,.82) if soft else 0.
	var raise=pulse(a,.04,.26,.31,.47)
	var crash=pulse(a,.35,.5,.51,.69)
	var after=pulse(a,.51,.644,.69,.9)
	var land=pulse(a,.7,.796,.82,.962)
	var vault=pulse(a,.15,.30,.33,.49) if big else 0.
	var roll=smoothstep(.16,.91,t) if clip=="fall" else 0.
	var pain=pulse(t,.0,.20,.28,1.) if clip=="hurt" or clip=="fall" else 0.
	var spring=(1.-cos(p*2.))*.5 if jog else 0.
	var step=sin(p) if jog else 0.
	var stride_lean=4.*cos(p)+7. if jog else 0.
	var lean=1.7*drift+stride_lean-9.*raise+9.*crash-4.*after-9.*pain-29.*roll
	var shift=Vector2(4.*drift+8.*step-19.*raise+21.*crash-24.*pain-45.*roll,
		9.*rest_beat-44.*spring+13.*float(jog)-68.*vault-9.*raise+(42. if big else 27.)*crash-11.*after+8.*land+20.*pain+63.*roll)
	var torso=Transform2D(deg_to_rad(lean),waist+shift)
	var attach=func(k):return torso*(rest[k]-waist)
	pose.Body=torso
	bend("Hem",Vector2(-6.*step,0.),8.*step+9.*vault-8.*after-4.*drift)
	var nod=lean*.52+1.8*rest_beat+2.*step-5.*look+6.*crash-5.*after
	pose.Head=Transform2D(deg_to_rad(nod),attach.call("Head")+Vector2(6.*look,-5.*rest_beat+6.*crash+8.*pain))
	bend("Chin",Vector2(0.,5.*rest_beat-4.*crash+5.*after+8.*look),1.2*drift)
	var silk=-14.*raise+13.*crash+4.*drift+12.*float(jog)+7.*step-9.*pain
	bend("Ribbon",Vector2.ZERO,silk)
	bend("Silk",Vector2.ZERO,7.*rest_beat+6.*step-8.*vault+13.*after)
	bend("Tip",Vector2.ZERO,-8.*drift+8.*step+18.*land-11.*after)
	var barrel=Transform2D(deg_to_rad(14.+1.5*drift+2.*step+3.*raise-4.*crash+2.*after-11.*roll),rest.Drum+shift+Vector2(0.,3.*rest_beat-3.*spring+6.*crash+2.*pain))
	pose.Drum=barrel
	bend("Tassel",Vector2.ZERO,6.*drift+10.*step-11.*raise+10.*after-5.*crash)
	# Each strike aligns the tip with a separate point of the sloped drumhead.
	for near in [true,false]:
		var k="Arm" if near else "FarArm"
		var anchor=attach.call(k)
		var lead=crash if near or big else pulse(a,.05,.22,.24,.4)
		var lift=raise if near or big else after
		var lift_arm=(47. if not big else 81.)*lift
		var grip=anchor+Vector2(95. if near else 103.,-5. if near else -13.)
		grip+=Vector2((-89. if near else 23.)*lift,-lift_arm+7.*step-15.*after+7.*drift+32.*roll)
		var angle=(-32. if near else -58.)+4.*rest_beat+(4. if near else -4.)*step
		angle+=(-128. if big else -105.)*lift if near else 39.*lift
		angle+=19.*pain-11.*after
		var marker=barrel*(Vector2(-61.,-120.) if near else Vector2(40.,-115.))-Vector2(0.,14.)
		# The far hand circles the rear edge of the barrel.
		var finish=-12. if near else 25.
		var reach=Vector2(84.,-191.)*.67 if near else Vector2(90.,-191.)*.61
		grip=grip.lerp(marker-Vector2.from_angle(deg_to_rad(finish))*reach.length(),lead)
		var stick=lerpf(angle,finish,lead)-rad_to_deg(reach.angle())
		arm(k,anchor,grip,Vector2(-4.*lift,9.-4.*lead+3.*lift),stick)
	for k in ["Rear","Lead"]:
		var f=fposmod(t+(.5 if k=="Lead" else 0.),1.)
		var flight=smoothstep(.49,.98,f)
		var stride_x=(.25-f+flight)*420. if jog else 0.
		var up=sin(PI*flight) if jog else 0.
		var pad=feet[k]+Vector2(stride_x, -57.*up-62.*vault-8.*after)
		pad.x+=(-18. if k=="Rear" else 21.)*(vault+crash)
		var hip=attach.call(k)
		var knee=hip.lerp(pad,.53)+Vector2(5.+21.*up+14.*crash+8.*roll,0.)
		chain(k,k+"Knee",k+"Foot",hip,knee,pad,14.*up-12.*vault+10.*roll)

func animate(clip):
	var anim=Animation.new()
	anim.resource_name=clip
	anim.length={"idle":2.18,"walk":420.*77./600./118.,"attack":.58,"special":.58,"hurt":.32,"fall":.64,"RESET":.001}[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count={"idle":48,"walk":40,"attack":40,"special":52,"hurt":16,"fall":24,"RESET":1}[clip]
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
	anim.track_set_path(ct,NodePath("RibbonArt:material:shader_parameter/flow_phase"))
	anim.track_set_interpolation_type(ct,Animation.INTERPOLATION_LINEAR)
	var at=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(at,NodePath("RibbonArt:material:shader_parameter/flow_amp"))
	anim.track_set_interpolation_type(at,Animation.INTERPOLATION_LINEAR)
	var pt=anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(pt,NodePath("RibbonArt:material:shader_parameter/wind_push"))
	anim.track_set_interpolation_type(pt,Animation.INTERPOLATION_LINEAR)
	var mult=2.0 if clip in ["idle","walk"] else 1.5
	for j in count+(0 if looping else 1):
		var u=float(j)/count
		var ti=anim.length*u
		anim.track_insert_key(ct,ti,TAU*mult*u)
		var gust=sin(PI*u) if clip in ["attack","special"] else 0.0
		var damp=(1.0-smoothstep(0.18,0.75,u)) if clip=="fall" else 1.0
		anim.track_insert_key(at,ti,(19. if clip=="idle" else (27. if clip=="walk" else 19.+18.*gust))*damp+2.5*(1.-damp))
		anim.track_insert_key(pt,ti,(10. if clip=="idle" else (28. if clip=="walk" else 12.+24.*gust))*damp)
	library.add_animation(clip,anim)
