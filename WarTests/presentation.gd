extends SceneTree
var g
var errors:=0
func _initialize():call_deferred("test")
func check(ok,why):
	if not ok:
		errors+=1
		push_error(why)
func shot(name_=""):
	g.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	if name_!="":
		root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-"+name_+".png")
func test():
	g=load("res://Battle.tscn").instantiate()
	g.check=true
	if "--scratch" not in OS.get_cmdline_user_args():
		g.free()
		quit(1)
		return
	root.add_child(g)
	g.set_process_input(false)
	g.music.stop()
	g.mute=true
	g.tower.level=8
	g.tower.free_select=true
	g.route("prepare")
	var ui=g.ui
	var roster=g.tower.roster.duplicate()
	ui.camp.age=1.
	ui.camp.pulse=0.
	var sheet=Image.create(4*490,3*325,false,Image.FORMAT_RGBA8)
	var cell=Rect2i(790,151,490,325)
	for i in 11:
		ui.preview=i
		ui.mouse=Vector2.ZERO
		await shot()
		var actor=ui.models[i]
		var player=actor.get_node("AnimationPlayer")
		if i==2:actor.entrance=1.
		if i==3:
			await shot()
			sheet.blit_rect(root.get_texture().get_image(),cell,Vector2i(1470,0))
		ui.mouse=Vector2(1250,633)
		ui.camp.demonstrate(ui,.15)
		check(player.assigned_animation!="idle","preview "+str(i))
		player.advance(player.current_animation_length*.54)
		ui.camp.demonstrate(ui,.02)
		check(ui.camp.sample_time>=0.,"missing cue "+str(i))
		await shot()
		await shot("camp-review" if i==6 else ("mage-review" if i==2 else ""))
		var j=i+1 if i>=3 else i
		sheet.blit_rect(root.get_texture().get_image(),cell,Vector2i((j%4)*490,(j/4)*325))
		ui.mouse=Vector2.ZERO
		ui.camp.demonstrate(ui,.18)
		check(player.assigned_animation=="idle" and roster==g.tower.roster,"idle and roster")
	sheet.save_png(OS.get_environment("TEMP")+"/bbzz-cast-sheet.png")
	g.transition.begin(g,"world")
	for j in 26:
		if g.transition.active:g.transition.advance(g,.04)
		else:g.transition.advance_tail(g,.04)
		await RenderingServer.frame_post_draw
	check(g.screen=="world","world wipe")
	await shot("world-review")
	g.route("region_1")
	await shot("stage-review")
	g.tower.level=13
	g.transition.begin(g,"challenge")
	for j in 40:
		if g.transition.active:g.transition.advance(g,.04)
		if j==10:await shot("wipe-review")
		await RenderingServer.frame_post_draw
	check(g.screen=="battle","battle wipe")
	g.countdown=0.
	g.follow=false
	g.set_scroll(1040.)
	g.land.set_ambience(true)
	g.seconds=.12
	g.update_battle_clock()
	g.land.prints.stamp(Vector2(1840.,573.),1,0.,114.,1.)
	await shot()
	var dust=root.get_texture().get_image()
	g.land.prints.hide()
	await shot()
	var empty=root.get_texture().get_image()
	var ink=0.
	for y in range(410,506,2):
		for x in range(557,723,2):
			ink+=absf(dust.get_pixel(x,y).r-empty.get_pixel(x,y).r)
	check(ink>1.,"dust visible")
	g.land.prints.show()
	g.land.prints.clear()
	g.seconds=0.
	g.update_battle_clock()
	g.b.rng.seed=45
	g.b.wave=1
	for side in 2:
		for i in 72:
			g.b.gold[side]=900
			g.b.left[side]=60
			g.b.pressed=true
			g.b.selected[side]=[0,4,1,7,3,5,6,2,8,9][i%10]
			g.b.cooldown[side]=0.
			g.b.recruit(side)
			g.b.release()
			var s=g.b.team[side][-1]
			s.x=1840.-s.dir*(34.+(i/7)*59.+(i%7)*7.)
			s.y=451.+(i%7)*41.
			s.previous=Vector2(s.x,s.y)
			s.age=3.
			s.walk=true
			s.step=2.
			s.hp*=.58 if i%4==0 else 1.
	g.ui.orders.clear(g.b)
	g.render_units(.01)
	var actor=g.all_actors[1]
	check(actor.priority==0,"fresh unit")
	actor.s.hp-=11
	g.render_units(.04)
	check(actor.priority>0 and actor.trailing_hp>actor.s.hp,"damage delay")
	g.land.set_ambience(true)
	g.land.interact(g.b,0.)
	check(g.land.prints.multimesh.visible_instance_count>0,"ground contact")
	g.check=false
	g.set_process(false)
	var samples=[]
	var start=Time.get_ticks_usec()
	for f in 125:
		g._process(1./60.)
		await RenderingServer.frame_post_draw
		if f==32:await shot("ranks")
		if f>=45:samples.append((Time.get_ticks_usec()-start)*.001)
		start=Time.get_ticks_usec()
	samples.sort()
	print("144 starting units, ",g.all_actors.size()," left. 80 simulated frames: median ",samples[40]," ms, p95 ",samples[75]," ms")
	g.set_battle_paused(true)
	var time=g.seconds
	var slot=g.land.prints.cursor
	g._process(.1)
	check(time==g.seconds and slot==g.land.prints.cursor,"pause")
	g.set_battle_paused(false)
	g.handle("speed")
	g._process(.1)
	check(g.seconds>time+.15,"speed")
	g.reset(false)
	check(g.land.prints.multimesh.visible_instance_count==0,"stamp reset")
	g.result=true
	for side in 3:
		g.b.won=side
		for j in 28:
			ui.report.age=j/35.
			await shot()
	g.menu("title")
	g.queue_free()
	await create_timer(.3).timeout
	print("Presentation checks ",errors," failures")
	quit(errors)
