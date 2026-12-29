extends SceneTree

func _initialize():call_deferred("inspect")

func inspect():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.tools/lynx"))
	var view=SubViewport.new()
	view.size=Vector2i(840,795)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var actor=load("res://art/characters/15_萤灯灵猫/动画/Model.tscn").instantiate()
	view.add_child(actor)
	var player=actor.get_node("AnimationPlayer")
	actor.position=Vector2(392,720)
	var sheet=Image.create(1260,1590,false,Image.FORMAT_RGBA8)
	var shots=[["idle",0.],["idle",.174],["idle",.48],["walk",.08],["walk",.26],["walk",.45],["walk",.67],["walk",.90],["attack",.31],["attack",.5],["attack",.68],["hurt",.25],["special",.35],["special",.50],["special",.69],["fall",.92]]
	for i in shots.size():
		player.play(shots[i][0])
		player.pause()
		player.seek(shots[i][1]*player.current_animation_length,true)
		await RenderingServer.frame_post_draw
		var img=view.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		if i in [0,1,7,9]:
			img.save_png(ProjectSettings.globalize_path("res://../.tools/lynx/pose-%d.png"%i))
		img.fix_alpha_edges()
		img.resize(315,397)
		sheet.blit_rect(img,Rect2i(0,0,315,397),Vector2i(i%4*315,floori(i/4.)*397))
	sheet.save_png(ProjectSettings.globalize_path("res://../.tools/lynx/poses.png"))
	view.free()
	quit()
