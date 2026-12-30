extends SceneTree
# Start two independent game processes with --scratch --host and --scratch --guest.
var game
var d
var side=0
var errors=0
var args=OS.get_cmdline_user_args()

func check(ok,msg):
	if not ok:
		errors+=1
		printerr("FAIL ",msg)

func _initialize():
	if not "--scratch" in args:
		quit(1)
		return
	call_deferred("run")

func wait_for(condition,seconds=10.):
	var time=Time.get_ticks_msec()+seconds*1000
	while not condition.call():
		if Time.get_ticks_msec()>time:
			printerr("Timeout ",d.phase," ",d.message," ",game.screen," ",game.b.ticks)
			quit(2)
			return
		await process_frame

func shot(key):
	await process_frame
	await RenderingServer.frame_post_draw
	if "--capture" in args:
		root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbnet-%d-%s.png"%[side,key])

func tap(key):
	await shot("before-"+str(key).get_slice("_",0))
	if not game.ui.boxes.has(key):
		check(false,"missing button "+str(key))
		return
	var p=game.ui.boxes[key].get_center()
	if side and key in ["pause","lanaccept","landecline","lanwithdraw","lanresume"]:
		press_at(p,true)
		press_at(p,false)
		return
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=p
		e.pressed=down
		game._dispatch_input(e)

func press_at(p,down):
	var e
	if side:
		e=InputEventScreenTouch.new()
		e.index=2
	else:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
	e.position=p
	e.pressed=down
	game._input(e)

func check_tools(b):
	var bar=game.ui.test_bar
	var centre=bar.PAY_CLOCK.get_center()
	var before=b.gold.duplicate()
	var start=Time.get_ticks_msec()
	press_at(centre,true)
	await create_timer(.3).timeout
	check(not bar.opened,"early hold")
	await wait_for(func():return bar.opened,5.)
	var elapsed=Time.get_ticks_msec()-start
	print("hold ms ",elapsed)
	check(elapsed>=2000 and elapsed<2850,"two second hold")
	press_at(centre,false)
	for action in [0,1,2,3,4,5]:
		var point=bar.area(action).get_center()
		press_at(point,true)
		press_at(point,false)
	await wait_for(func():return bar.active==5 and b.shout==[0.,0.],5.)
	for t in 2:
		check(b.gold[t]==before[t]+1000+b.income[t] and b.left[t]==b.FOOD,"test orders both sides")
	press_at(Vector2(1410,157),true)
	press_at(Vector2(1410,157),false)
	check(not bar.opened,"close test bar")
	print("Matched test orders ",b.gold," ",b.left," ",b.shout)

func check_pause(b):
	if not side:await tap("pause")
	await wait_for(func():return d.requester==0)
	var start=b.ticks
	await wait_for(func():return b.ticks>=start+6)
	check(not game.pause,"request alone does not freeze play")
	if side:await tap("landecline")
	await wait_for(func():return d.requester<0)
	check(not game.pause,"declined")
	await create_timer(.2).timeout
	if side:await tap("pause")
	await wait_for(func():return d.requester==1)
	if side:
		await create_timer(.25).timeout
		await tap("lanwithdraw")
	await wait_for(func():return d.requester<0)
	check(not game.pause,"withdrawn")
	if "--expiry" in args:
		await create_timer(.25).timeout
		if not side:await tap("pause")
		await wait_for(func():return d.requester==0)
		var until=d.deadline
		await wait_for(func():return d.requester<0,15.)
		check(not game.pause and Time.get_ticks_msec()>=until-300,"expired without consent")
		print("expired ",b.ticks)
	for initiator in 2:
		await create_timer(.25).timeout
		if side==initiator:
			game.choose(0,"mouse")
			game.handle("pause")
		await wait_for(func():return d.requester==initiator)
		await shot("offer")
		if side!=initiator:
			await create_timer(.35).timeout
			await tap("lanaccept")
		await wait_for(func():return game.pause)
		await shot("paused")
		var frozen=b.ticks
		var signature=d.fingerprint(b)
		check(frozen==d.freeze_at,"same numbered frame")
		game.choose(0,"mouse")
		await create_timer(.35).timeout
		check(game.pause and b.ticks==frozen and signature==d.fingerprint(b),"frozen simulation")
		print("paused ",frozen," ",signature)
		if side==initiator:
			await create_timer(.2).timeout
			await tap("lanresume")
		await wait_for(func():return not game.pause and b.ticks>frozen)
		check(b.holding==[false,false] and d.requester<0,"clear held orders")

func run():
	side=int("--guest" in args)
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.music.stop()
	game.tower.save_path="user://lan_fixture_%d.cfg"%side
	game.tower.level=4
	game.tower.unlocked=4
	game.tower.roster=[15,14,5,13,1,8,11,6] if side else [13,3,0,11,7,9,12,4]
	game.tower.active_skill="ward" if side else "rally"
	d=game.duel
	game.menu("modes")
	await tap("duel")
	check(game.screen=="lan","duel entry")
	if not side:
		await tap("lanhost")
		await shot("host")
		print("room ",d.link.room," ",d.link.local_ips)
	else:
		await create_timer(1.5).timeout
		if "--direct" in args:
			await tap("lanip")
			for x in "127.0.0.1":await tap("digit_"+x)
			await tap("lanjoin")
		else:
			await wait_for(func():return not d.link.rooms.is_empty(),7.)
			print("discovered ",d.link.rooms)
			await tap("join_"+d.link.rooms.keys()[0])
	await wait_for(func():return d.phase=="camp",18.)
	check(d.side==side,"side")
	await create_timer(.7).timeout
	await shot("camp")
	if "--siege" in args:
		if side:
			await tap("lanready")
			await create_timer(.3).timeout
			await tap("lanready")
			await wait_for(func():return not d.ready[1])
		else:
			await wait_for(func():return d.ready[1])
			await wait_for(func():return not d.ready[1])
		await create_timer(.15).timeout
	await tap("lanready")
	await wait_for(func():return game.screen=="battle")
	await wait_for(func():return game.b.wave>0)
	var b=game.b
	if "--disconnect" in args:
		if side:
			await create_timer(.4).timeout
			game.queue_free()
			await process_frame
			print("Guest closed")
		else:
			await wait_for(func():return d.phase=="browse")
			check(d.message!="" and game.screen=="lan" and game.tower.unlocked==4,"disconnect returns to lobby")
			await shot("disconnect")
			print("Host returned ",d.message)
		quit(errors)
		return
	check(b.allowed==game.tower.roster and b.legion_skill==game.tower.active_skill,"private loadout")
	check(b.team[0].is_empty() and b.team[1].is_empty() or b.ticks<5,"no AI")
	check(b.local_side==side and not b.automatic_enemy and not b.encounter,"duel setup")
	game.choose(0,"mouse")
	await create_timer(.27).timeout
	game.release_order()
	await tap(1)
	await wait_for(func():return b.ticks>=36)
	print("recruits ",b.bought," gold ",b.gold," seed ",d.match_seed)
	check(b.bought[side]>=3 and b.history[side][b.allowed[1]]==1 and b.history[side][b.allowed[0]]>=2,"orders")
	await shot("army")
	if "--pause" in args:await check_pause(b)
	if "--tools" in args:await check_tools(b)
	game.handle("speed")
	game.handle("settings")
	await create_timer(.15).timeout
	check(not game.pause and game.rate==1,"fixed speed")
	game.handle("settings")
	await wait_for(func():return b.ticks>=550,22.)
	game.handle("act")
	await wait_for(func():return b.ticks>=590)
	print("skill ",b.shout," kills ",b.kills," towers ",b.towers)
	await shot("field")
	if "--pause" in args:
		if side:await tap("pause")
		await wait_for(func():return d.requester==1)
		if not side:
			await wait_for(func():return game.ui.boxes.has("lanaccept"),1.)
			await tap("lanaccept")
		await wait_for(func():return game.pause)
	if side:
		await tap("lanquit")
		await tap("lanquit")
	await wait_for(func():return game.result)
	check(b.won==0 and d.surrender==1 and game.tower.unlocked==4,"surrender no progression")
	print("end ",b.ticks," ",b.towers," ",b.gold," ",b.kills)
	await create_timer(.8).timeout
	await tap("lanagain")
	await wait_for(func():return d.phase=="camp")
	await create_timer(.4).timeout
	if "--siege" in args:
		game.tower.roster=[9,4] if side else [4]
		game.tower.active_skill="renew" if side else "bastion"
		await tap("lanready")
		await wait_for(func():return game.screen=="battle" and game.b.wave==1)
		b=game.b
		check(b.ticks<15 and b.gold[side]==600 and b.kills==[0,0],"rematch fresh state")
		if side:game.choose(0,"mouse")
		game.set_process(false)
		var start=Time.get_ticks_msec()
		while not game.result and Time.get_ticks_msec()-start<40000:
			game._process(.125)
			if d.phase=="browse":break
			await process_frame
		check(game.result and b.won==1 and b.towers[0]==0 and game.tower.unlocked==4,"crystal victory")
		print("siege ",b.ticks," ",b.towers," ",d.message)
		game.set_process(true)
		await create_timer(1.7).timeout
		await shot("siege")
		if side:await tap("lanback")
		else:
			await wait_for(func():return d.offline)
			await tap("lanback")
	elif side:await tap("lanback")
	await wait_for(func():return d.phase=="browse")
	print("LAN test side ",side," errors ",errors)
	game.queue_free()
	await process_frame
	quit(errors)
