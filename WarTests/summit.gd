extends SceneTree
func _initialize():call_deferred("test")
func test():
	var g=load("res://Battle.tscn").instantiate()
	g.check=true
	root.add_child(g)
	g.set_process_input(false)
	g.music.stop()
	g.sfx.enabled=false
	var s=g.ui.summit
	g.ui.set_process(false)
	var frames=[0.,.48,.78,1.,1.27,1.64,2.7,4.3,6.4]
	var next=0
	for i in 420:
		var t=i/60.
		g.ui.mouse=Vector2(340,677) if t>4. else Vector2.ZERO
		s.advance(g.ui,1./60.)
		if t>=frames[next]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-title-"+str(next)+".png")
			next+=1
			if next==frames.size():break
		await process_frame
	g.menu("modes")
	await process_frame
	assert(not s.visible and not s.fox.can_process())
	g.menu("title")
	await process_frame
	assert(s.age>=s.FINAL and s.visible)
	await RenderingServer.frame_post_draw
	assert(g.ui.at(Vector2(334,308))=="replay_title")
	g.handle("replay_title")
	assert(s.age==0. and s.visible and g.screen=="title")
	await process_frame
	await RenderingServer.frame_post_draw
	assert(g.ui.at(Vector2(334,308))==null)
	assert(g.ui.at(Vector2(340,677))=="play")
	g.handle("play")
	assert(g.screen=="modes" and not s.visible)
	print("Title presentation, replay and early start passed")
	g.queue_free()
	await create_timer(.2).timeout
	quit()
