# Render the UI showcase at 30 fps with --fixed-fps 30 --audio-driver Dummy -- --scratch.
extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	if not "--scratch" in OS.get_cmdline_user_args():
		quit(1)
		return
	var folder=ProjectSettings.globalize_path("res://../.tools/ui-motion/")
	DirAccess.make_dir_recursive_absolute(folder)
	var game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.check=true
	game.mute=true
	game.music_mute=true
	game.music.stop()
	game.ui.mouse=Vector2.ZERO
	game.tower.unlocked=2
	game.tower.level=1
	game.tower.active_preset=0
	game.tower.saves=[[],[3,5,6,8],[]]
	game.tower.roster=game.Tower.DEFAULT.duplicate()
	game.route("play")
	var closeup="--fire" in OS.get_cmdline_user_args()
	if closeup:
		game.reset(false)
		game.countdown=0.
		game.b.start()
		game.b.shout[0]=0.
		for i in 180:
			if i==125:game.ui.mouse=Vector2(1210,813)
			game.ui.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img=root.get_texture().get_image().get_region(Rect2i(1061,610,320,288))
			img.save_png(folder+"fire%04d.png"%i)
		quit()
		return
	for frame in 450:
		match frame:
			9,33,57:game.ui.mouse=game.ui.modes.AREAS[(frame-9)/24].get_center()
			80:game.ui.mouse=Vector2.ZERO
			90:game.route("level_1")
			102:game.route("presets")
			125:game.route("preset_1")
			151:game.route("preset_0")
			180:
				game.reset(false)
				game.b.rng.seed=314
				game.check=false
			296:
				# Jump to a skirmish with the horn off cooldown.
				for k in [0,1,3,2,0,1]:
					game.b.press(k)
					game.b.release()
					for j in 88:game.tick()
					game.render_units(.1)
				game.set_scroll(950.)
				game.follow=false
				game.b.shout[0]=0.
				game.ui.mouse=game.ui.legion.CENTER
			303:game.ui.hover_since-=250
			356:game.ui.mouse=Vector2.ZERO
			360:
				game.check=true
				game.result=true
				game.b.towers[1]=0
				game.b.won=0
		game.ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var error=root.get_texture().get_image().save_jpg(folder+"frame%04d.jpg"%frame,.95)
		if error!=OK:
			quit(1)
			return
	game.check=true
	game.menu("title")
	game.queue_free()
	await process_frame
	quit()
