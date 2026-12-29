extends SceneTree
# Exercise every shader batch against the actual atlas, on both facing sides.
const Thorn=preload("res://fx/skills/porcupine.gd")
const Art=preload("res://art/characters/14_棘刺豪猪/资源.tres")
const Brush=preload("res://fx/skills/warband.gd")
const Poses=preload("res://scripts/poses.gd")
var brush=Brush.new()
var low=Node2D.new()
var high=Node2D.new()
var actors=Node2D.new()
var t=0.
var feet=Vector2(176,205)
var spec=Poses.COMPANY[14]

func _initialize():call_deferred("run")

func run():
	var rig=Art.model.instantiate()
	assert(rig.find_children("*","Bone2D").size()==28)
	for clip in ["idle","walk","attack","special","fall","hurt"]:
		assert(rig.get_node("AnimationPlayer").has_animation(clip))
	rig.free()
	assert(Art.battle.get_size()==Vector2(spec.cell)*Vector2(10,16))
	root.add_child(brush)
	for layer in [low,actors,high]:
		root.add_child(layer)
		layer.scale=Vector2(1.58,1.58)
	low.draw.connect(paint.bind(low,true))
	high.draw.connect(paint.bind(high,false))
	actors.draw.connect(paint_actor)
	for f in 61:
		t=f/60.
		for layer in [low,actors,high]:layer.queue_redraw()
		await RenderingServer.frame_post_draw
		if f in [5,12,19,33,44] and "--capture" in OS.get_cmdline_user_args():
			root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/quill-fx-"+str(f)+".png")
	print("Bramble front, back, compact, mirrored and idle checks complete")
	quit()

func paint_actor():
	for j in 2:
		for i in 3:
			var d=-1 if i==1 else 1
			var p=feet+Vector2(312*i,280*j)
			var clip=Poses.sample(Poses.SPECIAL,Poses.END,t*.62/.46) if j==0 else Poses.sample(Poses.ATTACK,Poses.HURT,t)
			actors.draw_set_transform(p,0.,Vector2(d,1.)*80./(spec.scale*600.))
			actors.draw_texture_rect_region(Art.battle,Rect2(-spec.origin,spec.cell),Rect2(Vector2i(clip%10,floori(clip/10.))*spec.cell,spec.cell))
			actors.draw_set_transform(Vector2.ZERO)

func paint(c,ground):
	if ground:
		brush.vfx.clear_back()
		c.draw_rect(Rect2(0,0,1100,600),Color("e1e2f7"))
		c.draw_rect(Rect2(0,290,1100,350),Color("303954"))
	else:brush.vfx.clear_front()
	for i in 3:
		var p=feet+Vector2(312*i,0.)
		var d=-1 if i==1 else 1
		Thorn.paint(brush,c,"thorns_burst",p,p,d,t,ground,i==2)
		if ground:continue
		p.y+=280.
		var q=p+Vector2(92.*d,-39.)
		if t<.5:Thorn.paint(brush,c,"thorn_wind",p,p,d,2.*t,false,i==2)
		else:Thorn.paint(brush,c,"thorn_hit",p,q,d,2.*t-1.,false,i==2)
		Thorn.paint(brush,c,"toxic",p,q,d,t,false,i==2)
