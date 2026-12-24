extends SceneTree

var game
func _initialize():call_deferred("run")

func shot(key):
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var path=ProjectSettings.globalize_path("res://../WarTests/goat-"+key+".png")
	assert(root.get_texture().get_image().save_png(path)==OK)

func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.check=true
	game.music.stop()
	game.tower.level=2
	game.tower.roster=[0,10,2,1,6,8,9,5,3,4]
	game.menu("prepare")
	game.ui.preview=0
	game.ui.mouse=Vector2(30,410)
	await shot("camp")
	assert(game.ui.models[0].visible and game.ui.models[0].get_node("AnimationPlayer").is_playing())
	assert(game.ui.portrait_texture(0)==game.ui.Characters.SETS[0].portrait)
	game.reset(false)
	game.countdown=0.
	var b=game.b
	b.rng.seed=514
	b.start()
	for k in [0,10,0,2,0,10]:
		b.press(k)
		b.release()
		for j in 14:game.tick()
	game.set_scroll(0.)
	game.render_units(.18)
	for actor in game.all_actors:
		if actor.s.type==0:assert(actor.art.texture==game.Actor.Characters.SETS[0].battle)
	await shot("march")
	for j in 255:
		game.tick()
		if j%6==0:game.render_units(.2)
	game.set_scroll(1040.)
	game.render_units(.05)
	await shot("line")
	print("GOAT PREVIEW OK")
	game.queue_free()
	await process_frame
	quit()
