extends SceneTree
var game
func _initialize():
	call_deferred("test")

func test():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.mute=true
	var args=OS.get_cmdline_user_args()
	if args.size()>2:game.tower.level=maxi(1,int(args[2]))
	if "screen" in game:
		game.screen="battle"
		game.reset()
	game.countdown=0.
	var b=game.b
	b.rng.seed=897
	b.start()
	b.release()
	var count=int(args[0]) if args.size()>0 else 160
	var types=clampi(int(args[1]),1,b.UNITS.size()) if args.size()>1 else 4
	# Include the eleventh unit even when the saved roster only has ten slots.
	b.allowed=range(mini(types,b.SLOTS))
	for t in 2:
		while b.team[t].size()<count/2:
			var k=b.team[t].size()%types
			b.gold[t]=600
			b.left[t]=60
			b.cooldown[t]=0.
			if t==0:
				if k>=b.SLOTS-1:b.allowed[-1]=k
				b.press(k)
			else:
				b.selected[1]=k
				b.recruit(1)
		for i in b.team[t].size():
			var s=b.team[t][i]
			s.x=b.WORLD*.5-s.dir*(48+floori(i/7.)*57.)
			s.y=450+(i%7)*40.
			s.hp*=20.
			s.cap=s.hp
			if s.type==3 and i%3==0:s.evo=1
		b.gold[t]=0
	b.release()
	game.set_scroll(b.WORLD/2-800)
	game.follow=false
	Engine.max_fps=0
	var start=Time.get_ticks_usec()
	var last=start
	var samples=[]
	var rendered=0
	var prev=time_of_battle()
	var steps=0
	var t0=0
	while (Time.get_ticks_usec()-start)<6300000:
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		if now-start>1200000:
			if not t0:t0=last
			samples.append((now-last)/1000.)
			if time_of_battle()!=prev:steps+=1
			prev=time_of_battle()
			rendered+=1
		last=now
	samples.sort()
	var shown=0
	for o in game.sprites.values():
		if o.visible:shown+=1
	print("WINDOW ",root.size," targets ",count," alive ",game.sprites.size()," onscreen ",shown," FPS ",snappedf(rendered*1e6/(last-t0),.1)," battle ticks/s ",snappedf(steps*1e6/(last-t0),.1)," median ms ",samples[int(.5*rendered)]," p95 ms ",samples[int(.95*rendered)]," p99 ms ",samples[int(.99*rendered)]," nodes ",get_node_count()," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
func time_of_battle():
	return game.b.ticks
