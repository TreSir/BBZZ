extends SceneTree
var game
var b
func _initialize():call_deferred("run")

func unit(t,k,x,y):
	b.gold[t]=900
	b.cooldown[t]=0.
	b.selected[t]=k
	b.pressed=true
	b.recruit(t)
	b.pressed=false
	var s=b.team[t].back()
	s.x=x
	s.y=y
	s.previous=Vector2(x,y)
	s.age=9.
	s.cd=0.
	s.hp=900.
	s.cap=900.
	return s

func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.mute=true
	game.music.stop()
	game.tower.level=1
	game.tower.roster=[4,5,6,7,8,9]
	game.reset(false)
	game.countdown=0.
	game.follow=false
	game.set_scroll(960.)
	b=game.b
	b.wave=1
	b.rng.seed=824
	var failures=[]
	for id in range(4,10):
		if id!=4:
			game.reset(false)
			b=game.b
			b.wave=1
			game.countdown=0.
			game.follow=false
			game.set_scroll(960.)
		var attacker=unit(0,id,1640.,570.)
		var victim=unit(1,9 if id==5 else 4,1640.+minf(b.UNITS[id].reach-3.,300.),570.)
		victim.stun=2.
		if id==4:
			unit(0,4,1590.,545.).stun=2.
			attacker.surround=1
		if id==6:attacker.strike=3
		if id==7:unit(1,6,1960.,560.).stun=2.
		if id==8:
			unit(0,5,1750.,487.).hp=110.
			attacker.cd=1.
			attacker.prayer=.01
		if id==9:attacker.strike=2
		b.gold[1]=0
		game.render_units(.01)
		if "--crowded" in OS.get_cmdline_user_args():
			# Keep the cache path active without obscuring any of the hits.
			for i in 19:game.warband.add("number",Vector2.ZERO,Vector2.ZERO,1,3.)
		var seen={}
		var special=false
		var shots=[]
		for frame in 68:
			game._process(1./60.)
			await RenderingServer.frame_post_draw
			var actor=game.sprites[attacker.id]
			if actor.art.frame>=actor.Poses.SPECIAL:special=true
			for e in game.warband.active:
				seen[e.kind]=true
				if e.kind=="arrow" and e.age>=0. and e.tier not in shots:shots.append(e.tier)
			if frame==14:
				var phase=actor.art.frame
				game.set_battle_paused(true)
				game._process(.2)
				if actor.art.frame!=phase:failures.append("pause")
				game.set_battle_paused(false)
			if frame==[17,21,32,15,21,43][id-4]:
				root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-fight"+str(id)+".png")
			if id==6 and frame in [12,36,60] and "--capture" in OS.get_cmdline_user_args():
				root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-volley-"+str(frame)+".png")
		var wanted=["club","lance","arrow","blink","bloom","stomp"][id-4]
		print(id," special ",special," events ",seen.keys()," shots ",shots)
		if not special or not seen.has(wanted):failures.append(wanted)
		if id==6 and shots!=[1,2,3]:failures.append("volley")
		if id==6 and not seen.has("pinions"):failures.append("third arrow wings")
		if id==7 and not seen.has("knife"):failures.append("knife")
	# A gate ram must not use the third-strike stomp, even with a primed combo.
	for team in 2:
		game.reset(false)
		game.countdown=0.
		game.follow=false
		b=game.b
		b.wave=1
		game.set_scroll(b.WORLD-b.VIEW if team==0 else 0.)
		var start=b.GATE+b.UNITS[9].reach-1.
		var elephant=unit(team,9,b.WORLD-start if team==0 else start,580.)
		elephant.strike=2
		b.gold[1]=0
		game.render_units(.01)
		var initial=b.towers[1-team]
		var contact=false
		for frame in 64:
			game._process(1./60.)
			await RenderingServer.frame_post_draw
			var actor=game.sprites[elephant.id]
			var hit=actor.Poses.END+16
			if elephant.pending and actor.art.frame>=hit:failures.append("early ram")
			if not contact and b.towers[1-team]<initial:
				contact=true
				print("ram ",team," frame ",actor.art.frame," damage ",initial-b.towers[1-team])
				if actor.art.frame not in [hit,hit+1] or not elephant.siege_attack or elephant.special_attack:failures.append("ram pose")
				if initial-b.towers[1-team]!=3*b.UNITS[9].siege:failures.append("damage")
				root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-ram"+str(team)+".png")
			if contact and frame==42 and actor.art.frame<hit:failures.append("lost recovery")
		if not contact:failures.append("gate not reached")
	game.reset(false)
	if not game.warband.active.is_empty():failures.append("stale fx")
	if not failures.is_empty():printerr("FAILED ",failures)
	game.queue_free()
	await process_frame
	quit(failures.size())
