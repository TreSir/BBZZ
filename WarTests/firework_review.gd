extends SceneTree
# Run in Godot 4.8 with --script ../WarTests/firework_review.gd to exercise
# the field's detailed and compact visual paths without changing campaign data.
const Firework=preload("res://fx/skills/firework.gd")
const Art=preload("res://art/characters/11_赤焰炮狸/资源.tres")
const Brush=preload("res://fx/skills/warband.gd")
var brush=Brush.new()
var layer=Node2D.new()
var t=0.

func _initialize():call_deferred("run")

func run():
	root.add_child(brush)
	root.add_child(layer)
	layer.draw.connect(paint)
	var rig=Art.model.instantiate()
	assert(rig.find_children("*","Bone2D").size()==24)
	for key in ["idle","walk","attack","special","fall","hurt"]:
		assert(rig.get_node("AnimationPlayer").has_animation(key))
	rig.free()
	assert(Art.battle.get_size()==Vector2(2560,3072))
	for f in 61:
		t=f/60.
		layer.queue_redraw()
		await RenderingServer.frame_post_draw
		if f in [18,32,43]:
			root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/firework-"+str(f)+".png")
	print("Red panda rig and effect paths complete")
	quit()

func paint():
	layer.draw_rect(Rect2(0.,0.,1600.,900.),Color("244154"))
	# Dense samples of the first expanding ring at sub-frame render times.
	for n in 20:
		Firework.paint(brush,layer,"fireworks",Vector2.ZERO,Vector2(-80,-80),1,(20*fmod(t*60.,61.)+n)/12000.,true,false)
	for row in 3:
		var d=-1 if row==1 else 1
		var compact=row==2
		var p=Vector2(148 if d>0 else 1452,227+row*285)
		var toward=Vector2.RIGHT*d
		for i in 2:
			var at=p+toward*i*421.
			layer.draw_set_transform(at,0.,Vector2(d,1.)*85./114.)
			var idx=mini(25,int(t*26.))+134 if i else mini(29,int(t*30.))+80
			layer.draw_texture_rect_region(Art.battle,Rect2(-125,-151,256,192),Rect2((idx%10)*256,floori(idx/10.)*192,256,192))
			layer.draw_set_transform(Vector2.ZERO)
			if t<.5:
				Firework.paint(brush,layer,"lit_fuse" if i else "fuse",at,at,d,t*2.,false,compact)
			else:
				Firework.paint(brush,layer,"festival" if i else "shell",at,at+toward*280.-Vector2(0.,42.),d,t*2.-1.,false,compact)
		Firework.paint(brush,layer,"pop",p,p+toward*770.-Vector2(0.,60.),d,t,false,compact)
		for ground in [true,false]:
			Firework.paint(brush,layer,"bounce",p+toward*864.-Vector2(0.,39.),p+toward*997.,d,t,ground,compact)
			Firework.paint(brush,layer,"fireworks",p,p+toward*1211.,d,t,ground,compact)
