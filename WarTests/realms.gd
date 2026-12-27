extends SceneTree
var game
var failures=[]
var capture=false

func _initialize():call_deferred("run")
func expect(ok,what):
	if not ok:failures.append(what)

func shot(key):
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	if capture:root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-realm-"+key+".png")

func run():
	var args=OS.get_cmdline_user_args()
	if "--scratch" not in args:
		printerr("Use --scratch to isolate save data")
		quit(1)
		return
	capture="--capture" in args
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	var t=game.tower
	t.save_path="user://realm_preview.cfg"
	t.unlocked=13
	t.level=13
	t.page=2
	t.roster=t.DEFAULT.duplicate()
	t.free_select=true
	game.land.set_ambience(true)
	game.route("world")
	if "--tour" in args:
		root.title="暴兵战争 · 新区域试玩 · 独立进度"
		return
	game.check=true
	game.music_mute=true
	game.music.stop()
	await shot("world")
	for page in [2,3]:
		game.route("region_"+str(page))
		await shot("map"+str(page))
		for i in 6:
			var level=page*6+i+1
			var key="forge" if page==2 else "aerie"
			if i==3:
				game.route("area_1")
				game.ui.expedition.update(t,1.)
				await shot("mapB"+str(page))
			expect(game.ui.boxes.has("level_%d_pin"%level),"pin "+str(level))
			game.route("level_"+str(level))
			if i==0:
				game.ui.camp.advance(.8,0)
				await shot("camp"+str(page))
			game.reset(false)
			var land=game.land
			expect(land.terrain==key and land.stronghold.visible and not land.snow_ground.visible and not land.valley.visible,key)
			expect(not land.flakes[0].emitting and not land.petals.visible,"weather")
			game.countdown=0.
			game.b.start()
			game.follow=false
			game.set_scroll([0.,440.,1040.,1460.,1830.,2080.][i])
			game.update_battle_clock()
			game.render_units(.01)
			await shot(str(level))
			game.check=false
			game._process(.08)
			var clock=land.stronghold.clock
			game.set_battle_paused(true)
			game._process(.1)
			expect(land.stronghold.clock==clock,"pause")
			game.set_battle_paused(false)
			game.handle("speed")
			game._process(.1)
			expect(is_equal_approx(land.stronghold.clock-clock,.2),"2x")
			game.check=true
			land.set_ambience(false)
			expect(not land.stronghold.motes.visible and not land.stronghold.moving,"ambience")
			land.set_ambience(true)
			game.route("stages")
			await shot("return"+str(level))
	t.level=25
	game.reset(false)
	expect(game.land.snow_ground.visible and game.land.flakes[0].emitting and not game.land.stronghold.visible,"snow reset")
	t.level=31
	game.reset(false)
	expect(game.land.spring and game.land.valley.visible and not game.land.stronghold.visible,"spring reset")
	t.free_select=false
	t.unlocked=12
	t.level=12
	game.route("climb")
	game.route("region_2")
	expect(game.screen=="world" and t.level==12,"progress lock")
	for n in [12,18,24]:
		t.unlocked=n
		t.level=n
		expect(t.win() and t.unlocked==n+1,"unlock "+str(n+1))
	print("Realms: ",failures)
	game.queue_free()
	await process_frame
	quit(failures.size())
