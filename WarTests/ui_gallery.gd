extends SceneTree
var game
func _initialize():call_deferred("run")
func shot(key):
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../WarTests/ui-"+key+".png"))
func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.check=true
	game.set_process_input(false)
	game.music_mute=true
	game.music.stop()
	game.tower.free_select=false
	game.ui.mouse=Vector2.ZERO
	game.tower.unlocked=1
	game.tower.active_preset=0
	game.tower.saves=[[],[3,5,6,8],[]]
	game.tower.roster=game.Tower.DEFAULT.duplicate()
	await shot("title")
	game.route("play")
	await shot("modes")
	for j in 3:
		game.ui.mouse=game.ui.modes.AREAS[j].get_center()
		await create_timer(.24).timeout
		await shot("mode-"+str(j))
	game.ui.mouse=Vector2.ZERO
	game.route("climb")
	await shot("world")
	game.ui.world.arrow(1)
	game.ui.world.update(game.ui,1.)
	await shot("east")
	game.route("region_0")
	await shot("start")
	game.tower.unlocked=4
	game.route("climb")
	game.route("region_0")
	await shot("map")
	game.tower.unlocked=9
	game.route("climb")
	game.route("region_1")
	await shot("spring")
	game.route("level_9")
	game.ui.preview=3
	await create_timer(.6).timeout
	await shot("camp")
	game.route("level_1")
	game.ui.preview=0
	await create_timer(.6).timeout
	await shot("prep")
	game.route("filter_3")
	await shot("filtered")
	game.route("filter_0")
	game.route("preset_1")
	await shot("second")
	game.route("preset_0")
	game.ui.presets_open=true
	await shot("preset")
	game.toggle_settings()
	await shot("settings")
	game.toggle_settings()
	game.reset(false)
	await shot("countdown")
	game.countdown=2.55
	await shot("three")
	game.countdown=0.
	game.b.rng.seed=314
	game.b.start()
	for k in [0,1,3,2,0,1]:
		game.b.press(k)
		game.b.release()
		for j in 46:game.tick()
		game.render_units(.1)
	game.set_scroll(950.)
	await shot("fight")
	game.b.gold[0]=600
	game.ui.mouse=Vector2(657,790)
	game.b.press(4)
	await create_timer(.16).timeout
	await shot("recruit")
	game.b.release()
	game.ui.mouse=Vector2.ZERO
	game.b.shout[0]=0.
	await shot("ready")
	game.ui.mouse=game.ui.legion.CENTER
	await shot("hot")
	assert(game.ui.last_hover=="act")
	game.ui.hover_since-=250
	await shot("rally")
	game.ui.mouse=Vector2.ZERO
	game.b.towers[0]=2311
	game.b.towers[1]=0
	game.result=true
	game.b.won=0
	await create_timer(.55).timeout
	await shot("result")
	game.b.towers[0]=0
	game.b.towers[1]=2130
	game.b.won=1
	await shot("defeat")
	game.music.stop()
	game.menu("title")
	game.queue_free()
	await create_timer(.18).timeout
	quit()
