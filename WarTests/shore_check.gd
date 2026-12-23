extends SceneTree
# Render the battle at 1600x900, then track the same bank pixels across a drag.
func _initialize():call_deferred("run")

func run():
	var game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.check=true
	game.music.stop()
	var failed=false
	for level in [7,9,12]:
		game.tower.level=level
		game.reset(false)
		game.countdown=0.
		game.b.start()
		game.set_scroll(0.)
		RenderingServer.global_shader_parameter_set("battle_clock",5.)
		await process_frame
		await RenderingServer.frame_post_draw
		var first=root.get_texture().get_image()
		var mouse=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.position=Vector2(1030,538)
		mouse.pressed=true
		game._dispatch_input(mouse)
		var motion=InputEventMouseMotion.new()
		var offset=0.
		for delta in [-360,-174,-514,-278,-754,432,630,280,738]:
			motion.relative=Vector2(delta,0.)
			game._dispatch_input(motion)
			offset-=delta
			if not is_equal_approx(game.cam_display,offset):failed=true
			await process_frame
			await RenderingServer.frame_post_draw
			if offset==360.:
				var frame=root.get_texture().get_image()
				var drift=0.
				var count=0
				for x in range(112,1184,2):
					var shore=game.land.meadow.shore
					var y=floori(shore.height_at(shore.water,x+360))
					for j in range(y-4,y+26):
						var diff=first.get_pixel(x+360,j)-frame.get_pixel(x,j)
						drift+=absf(diff.r)+absf(diff.g)+absf(diff.b)
						count+=3
				print("Level ",level," mean 8-bit RGB drift after 360px pan: ",drift*255/count)
				if drift*255/count>1.:failed=true
		mouse.pressed=false
		game._dispatch_input(mouse)
		var last=root.get_texture().get_image()
		var rect=Rect2i(0,304,1600,173)
		if first.get_region(rect).get_data()!=last.get_region(rect).get_data():failed=true
	print("Pan checks ", "FAILED" if failed else "passed")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
