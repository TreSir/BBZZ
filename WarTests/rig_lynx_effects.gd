extends SceneTree
const F=preload("res://fx/skills/lynx.gd")
const ART=preload("res://art/characters/15_萤灯灵猫/资源.tres")
const Brush=preload("res://fx/skills/warband.gd")
const Poses=preload("res://scripts/poses.gd")
var b=Brush.new()
var floor_fx=Node2D.new()
var top_fx=Node2D.new()
var u=0.

func _initialize():call_deferred("run")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.tools/lynx"))
	root.add_child(b)
	root.add_child(floor_fx)
	root.add_child(top_fx)
	floor_fx.draw.connect(draw.bind(floor_fx,true))
	top_fx.draw.connect(draw.bind(top_fx,false))
	for n in 61:
		u=float(n)/61.
		b.vfx.clear()
		floor_fx.queue_redraw()
		top_fx.queue_redraw()
		await RenderingServer.frame_post_draw
		if n in [13,29,47]:
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/lynx/fx-%d.png"%n))
	print("61 frames x mirrored casts and compact effects OK")
	quit()

func draw(c,ground):
	if ground:c.draw_rect(Rect2(0,0,1600,900),Color("243455"))
	for i in 3:
		var d=-1 if i==1 else 1
		var sparse=i==2
		var p=Vector2(130 if d>0 else 1470,210+i*270)
		var along=Vector2(d,0.)
		var q=p+along*260.
		if not ground:
			var n=Poses.sample(Poses.SPECIAL,Poses.END,u)
			c.draw_set_transform(p,0.,Vector2(d,1.)*.74)
			c.draw_texture_rect_region(ART.battle,Rect2(-117,-168,256,208),Rect2(n%10*256,int(n/10)*208,256,208))
			c.draw_set_transform(Vector2.ZERO)
		F.paint(b,c,"summon_cast",p,q,d,u,ground,sparse)
		F.paint(b,c,"ember",q+along*90.,q+along*340.-Vector2(0.,46.),d,u,ground,sparse)
		F.paint(b,c,"ember_wind",q+along*60.,q+along*60.,d,u,ground,sparse)
		for j in 4:
			var a=q+along*(430.+155.*j)-Vector2(0.,13.)
			F.paint(b,c,["ember_hit","wisp_hit","summon_pop","wisp_mist"][j],a,a,d,u,ground,sparse)
