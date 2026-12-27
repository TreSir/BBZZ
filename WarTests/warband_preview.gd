extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=load("res://WarbandPreview.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	await process_frame
	for i in 6:
		scene.restart(i)
		for age in [-.15,.0,.073,.22,.38,.53]:
			scene.pose(scene.HIT+age)
			await RenderingServer.frame_post_draw
			if is_equal_approx(age,[.073,.073,.38,.073,.38,.22][i]):
				root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-unit-fx"+str(i)+".png")
		scene.handle("weather")
		scene.handle("pause")
		scene.handle("replay")
	scene.queue_free()
	await process_frame
	quit()
