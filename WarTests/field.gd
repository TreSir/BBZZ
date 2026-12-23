extends SceneTree
var game
func _initialize():call_deferred("test")
func shot(key):
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../WarTests/field-"+key+".png"))
func test():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.check=true
	game.music.stop()
	game.tower.roster=game.Tower.DEFAULT.duplicate()
	game.tower.level=6
	game.reset()
	var b=game.b
	b.rng.seed=321
	game.countdown=0.
	b.start()
	for k in [0,3,5,6,7,8,9]:
		b.gold[0]=600
		b.press(k)
		b.release()
		for j in 14:game.tick()
	game.render_units(.2)
	game.show_camera(0.)
	await shot("home")
	game.follow=false
	game.set_scroll(2080.)
	await shot("away")
	for j in 264:
		game.tick()
		if j%14==0:game.render_units(.25)
	game.set_scroll(1040.)
	game.render_units(.2)
	await shot("line")
	game.ui.mouse=Vector2(476,769)
	var panel=Node2D.new()
	game.add_child(panel)
	panel.z_index=3276
	panel.draw.connect(func():
		var q=game.ui
		# Test only the lookup, actual popup is rendered by UI in a later frame.
		print("hit ",q.at(Vector2(476,769))),CONNECT_ONE_SHOT)
	await process_frame
	game.set_scroll(2080.)
	var lead=b.team[0][0]
	lead.x=3200.
	lead.y=566.
	lead.previous=Vector2(lead.x,lead.y)
	for j in 7:game.tick()
	game.render_units(.2)
	game.fx.queue_redraw()
	await shot("crystal")
	var event=InputEventMouseMotion.new()
	event.position=Vector2(920,810)
	event.global_position=event.position
	root.push_input(event,true)
	game.ui.queue_redraw()
	await RenderingServer.frame_post_draw
	await create_timer(.3).timeout
	await shot("hover")
	print("at ",game.ui.mouse," last ",game.ui.last_hover)
	var click=InputEventMouseButton.new()
	click.button_index=1
	click.position=event.position
	click.pressed=true
	root.push_input(click,true)
	click.pressed=false
	root.push_input(click,true)
	await shot("dismiss")
	game.queue_free()
	await create_timer(.12).timeout
	quit()
