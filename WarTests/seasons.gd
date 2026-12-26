extends SceneTree

var game
var failed=false
func _initialize():
	call_deferred("test")

func expect(ok,msg):
	if not ok:
		failed=true
		push_error(msg)

func shot(key):
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../WarTests/"+key+".png"))

func test():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.check=true
	game.music_mute=true
	game.music.stop()
	game.tower.save_path="user://season_check.cfg"
	game.tower.roster=game.Tower.DEFAULT.duplicate()
	game.tower.unlocked=1
	game.tower.free_select=true
	game.route("climb")
	game.route("region_1")
	game.ui.expedition.update(game.tower,1.)
	await shot("spring-map")
	game.route("level_7")
	await shot("spring-camp")
	for level in [1,7,9,12,13]:
		game.tower.level=level
		var spring=level>=7 and level<=12
		var start=Time.get_ticks_msec()
		game.reset(false)
		print("level ",level," setup ms ",Time.get_ticks_msec()-start)
		var land=game.land
		expect(land.spring==spring and land.valley.visible==spring and land.snow_ground.visible!=spring,"season")
		expect(land.tracks.count==0 and land.flakes[0].emitting!=spring,"reset")
		if spring:expect(land.meadow.contact.strides.is_empty(),"grass reset")
		if level==13:break
		var b=game.b
		b.rng.seed=321
		game.countdown=0.
		b.start()
		game.follow=false
		game.set_scroll(0.)
		for k in [0,1,4,6,7,8,3,9]:
			b.gold[0]=600
			b.press(k)
			b.release()
			for j in 18:game.tick()
		RenderingServer.global_shader_parameter_set("battle_clock",game.seconds+3.)
		game.render_units(.2)
		expect((land.tracks.count==0)==spring,"snow prints")
		var key="spring" if spring else "snow"
		if level in [1,7]:await shot(key+"-home")
		game.set_scroll(2080.)
		game.render_units(.2)
		if level==12:await shot("spring-away")
		for j in 212:
			game.tick()
			if j%14==0:game.render_units(.25)
		game.set_scroll(1040.)
		game.render_units(.2)
		if level==9:
			var contact=land.meadow.contact
			expect(not contact.strides.is_empty(),"grass footprints")
			var previous=contact.now
			game.check=false
			game.set_battle_paused(true)
			game._process(.1)
			expect(contact.now==previous,"grass pause")
			game.set_battle_paused(false)
			game.handle("speed")
			game._process(.1)
			expect(is_equal_approx(contact.now-previous,.2),"grass accelerated")
			game.check=true
			await shot("spring-mill")
			continue
		if level!=12:await shot(key+"-battle")
		if level==12:continue
		var frames=[]
		var clock=Time.get_ticks_usec()
		for j in 120:
			if j%3==0:
				game.tick()
				game.render_units(.033)
			RenderingServer.global_shader_parameter_set("battle_clock",game.seconds+3.+(j%3)*.011)
			await process_frame
			var end=Time.get_ticks_usec()
			if j>=20:frames.append((end-clock)/1000.)
			clock=end
		frames.sort()
		print(key," frame ms median ",frames[50]," p95 ",frames[95]," units ",game.all_actors.size())
	game.music.stop()
	game.queue_free()
	await create_timer(.15).timeout
	quit(1 if failed else 0)
