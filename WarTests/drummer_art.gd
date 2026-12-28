extends SceneTree
# Render one cycle of the drummer's visual vocabulary at both quality levels.
const FX=preload("res://fx/skills/drummer.gd")
const Art=preload("res://art/characters/12_青鼓蛙师/资源.tres")
const Brush=preload("res://fx/skills/warband.gd")
const Poses=preload("res://scripts/poses.gd")
var canvas=Node2D.new()
var brush=Brush.new()
var phase=0.

func _initialize():call_deferred("run")

func run():
	var view=SubViewport.new()
	view.size=Vector2i(1240,720)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(brush)
	view.add_child(canvas)
	canvas.draw.connect(paint)
	assert(Art.battle.get_size()==Vector2(Poses.COMPANY[12].cell)*Vector2(10,16))
	var rig=Art.model.instantiate()
	assert(rig.find_children("*","Bone2D").size()==21)
	var player=rig.get_node("AnimationPlayer")
	for clip in ["idle","walk","attack","special","hurt","fall"]:assert(player.has_animation(clip))
	rig.free()
	assert(Art.portrait and Art.illustration and Art.skill)
	for i in 36:
		phase=i/36.
		canvas.queue_redraw()
		await RenderingServer.frame_post_draw
		if i in [12,18] and "--capture" in OS.get_cmdline_user_args():
			view.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/drum-phase-%s.png"%i)
	view.free()
	print("Drummer art: 21 bones, six clips, mirrored regular and compact FX")
	quit()

func paint():
	canvas.draw_rect(Rect2(0,0,1240,720),Color("292744"))
	for i in 4:
		var d=1 if i%2==0 else -1
		var compact=i>=2
		var p=Vector2(197 if d==1 else 1043,150.+i*174.)
		var q=p+Vector2(262.*d,0.)
		var f=Poses.sample(Poses.SPECIAL if i<2 else Poses.ATTACK,Poses.END if i<2 else Poses.HURT,phase)
		var uv=Vector2i(f%10,floori(f/10.))*Poses.COMPANY[12].cell
		canvas.draw_set_transform(p,0.,Vector2(d,1.)*1.23)
		canvas.draw_texture_rect_region(Art.battle,Rect2(-Poses.COMPANY[12].origin,Poses.COMPANY[12].cell),Rect2i(uv,Poses.COMPANY[12].cell))
		canvas.draw_set_transform(Vector2.ZERO)
		var k=["beat","echo"][i%2]
		var point=q-Vector2(0,39)
		FX.paint(brush,canvas,k,p,point,d,phase,false,compact)
		FX.paint(brush,canvas,k+"_hit",p,point,d,phase,false,compact)
		var owner=p+Vector2(455.*d,0.)
		var ally=owner+Vector2(154.*d,0.)
		for floor_pass in [true,false]:FX.paint(brush,canvas,"resonate",owner,ally,d,phase,floor_pass,compact)
