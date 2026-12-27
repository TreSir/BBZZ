extends SceneTree
var game
var failed=false

func _initialize():call_deferred("test")

func expect(ok,message):
	if not ok:
		failed=true
		push_error(message)

func capture():
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func difference(a:Image,b:Image,area:Rect2i,shift:=0):
	var total=0.
	for y in range(area.position.y,area.end.y,2):
		for x in range(area.position.x,area.end.x,2):
			var delta=a.get_pixel(x,y)-b.get_pixel(x+shift,y)
			total+=absf(delta.r)+absf(delta.g)+absf(delta.b)
	return total*4./area.get_area()

func test():
	root.size=Vector2i(1600,900)
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.check=true
	game.music.stop()
	game.set_process_input(false)
	for level in [1,8,13,19]:
		game.tower.level=level
		game.tower.roster=[0]
		game.reset(false)
		game.land.set_weather(false)
		game.countdown=0.
		game.follow=false
		game.b.start()
		game.b.press(0)
		game.b.release()
		var s=game.b.team[0][0]
		s.x=920.
		s.y=570.
		game.set_scroll(120.)
		game.render_units(.03)
		# Full-health strips are hidden until inspected. Measure the actual opaque strip.
		var actor=game.sprites[s.id]
		actor.inspect(true)
		var strip=Rect2i(779,roundi(s.y+actor.bar_y())+1,42,4)
		var area=Rect2i(775,505,48,55)
		var base=await capture()
		game.set_scroll(220.)
		var moved=await capture()
		var drift=difference(base,moved,area,-100)
		expect(drift<.012,"lighting must travel with the terrain")
		game.set_scroll(120.)
		game.add_fx("chain",s,s,.23)
		game.fx.queue_redraw()
		var lit=await capture()
		game.spell_lights.hide()
		var unlit=await capture()
		var on_unit=difference(unlit,lit,area)
		var on_ground=difference(unlit,lit,Rect2i(837,504,25,34))
		print("level ",level," pan drift ",drift," spell on unit ",on_unit," on ground ",on_ground)
		expect(on_unit>.012 and on_ground>.004,"spell must illuminate both terrain and actor")
		expect(difference(lit,unlit,strip)<.001,"health bar isolation")
		game.spell_lights.show()
		game.effects.clear()
		game.fx.queue_redraw()
		var ended=await capture()
		expect(difference(base,ended,area)<.001,"spell must leave no light")
	game.queue_free()
	await create_timer(.12).timeout
	quit(1 if failed else 0)
