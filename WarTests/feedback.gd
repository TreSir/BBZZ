extends "res://../WarTests/festival_combat.gd"

func press_at(pos,down,device=-1,cancel=false):
	var e
	if device>=0:
		e=InputEventScreenTouch.new()
		e.index=device
	else:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
	e.position=pos
	e.pressed=down
	e.canceled=cancel
	game._input(e)

func tap(pos):
	press_at(pos,true)
	press_at(pos,false)

func switches():
	return [game.land.ambience,game.shake,game.show_damage,game.show_fps]

func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.set_process(false)
	game.audio_path="user://feedback_scratch.cfg"
	game.tower.save_path="user://feedback_scratch_save.cfg"
	game.tower.roster=[0,1,2,3,4,9,10,12,13,15]
	game.tower.level=1
	game.reset(false)
	game.countdown=0.
	b=game.b
	b.automatic_enemy=false
	b.start()
	game.handle("settings")
	await RenderingServer.frame_post_draw
	var before=switches()
	for key in ["ambience","shake","damage","fps"]:
		tap(game.ui.boxes[key].get_center())
	var changed=switches()
	for i in 4:check(changed[i]!=before[i],"toggle "+str(i))
	game.show_damage=before[2]
	game.show_fps=before[3]
	game.load_audio()
	check(changed==switches(),"reload")
	tap(game.ui.boxes.done.get_center())
	check(not game.settings_open and not game.pause,"resume")
	await RenderingServer.frame_post_draw
	var bar=game.ui.test_bar
	check(bar.HOLD_MS==2000,"two second hold")
	var p=bar.PAY_CLOCK.get_center()
	for i in 4:press_at(Vector2(300+100*i,400),true,i)
	for i in 4:press_at(Vector2(300+100*i,400),false,i)
	check(not bar.opened and bar.pressed_at<0,"no multi-touch shortcut")
	for device in [-1,0]:
		press_at(p,true,device)
		press_at(p,false,device)
		check(not bar.opened and bar.pressed_at<0,"early release")
		press_at(p,true,device)
		var drag
		if device<0:drag=InputEventMouseMotion.new()
		else:
			drag=InputEventScreenDrag.new()
			drag.index=device
		drag.position=Vector2(940,44)
		game._input(drag)
		check(bar.pressed_at<0,"out of bounds")
		press_at(drag.position,false,device)
		press_at(p,true,device)
		game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(bar.pressed_at<0,"focus loss")
		press_at(p,false,device)
		press_at(p,true,device)
		if Time.get_ticks_msec()<bar.HOLD_MS:await create_timer(bar.HOLD_MS*.001).timeout
		bar.pressed_at=Time.get_ticks_msec()-bar.HOLD_MS
		bar.poll(game)
		press_at(p,false,device)
		check(bar.opened,"open")
		var amount=b.gold[0]
		tap(bar.area(0).get_center())
		check(b.gold[0]==amount+1000,"local gold")
		tap(Vector2(1410,157))
		check(not bar.opened,"close")
	var key=InputEventKey.new()
	key.keycode=KEY_F8
	key.pressed=true
	game._input(key)
	check(bar.opened,"F8")
	game._input(key)
	check(not bar.opened,"F8 close")
	game.mute=false
	game.apply_audio()
	var s=place(3,300.,550.)
	var foe=place(9,410.,565.,true)
	game.sfx.stop_all()
	s.barrier=99.
	b.hurt(s,70.,foe)
	check(not game.sfx.next_allowed.has("weight_hit"),"shield absorbed")
	b.hurt(s,99.,foe)
	game.render_units(.01)
	var actor=game.sprites[s.id]
	check(game.sfx.next_allowed.has("weight_hit") and actor.incoming<0.,"heavy contact")
	check(actor.art.material.get_shader_parameter("flash")>.8,"flash")
	s.chilled=true
	s.toxic_until=2.
	s.flash=0.
	game.render_units(.12)
	check(actor.art.material.get_shader_parameter("flash")==0. and actor.art.material.get_shader_parameter("chilled")==1. and actor.art.material.get_shader_parameter("venom")==1.,"chill and poison")
	game.set_battle_paused(true)
	for player in game.sfx.pools[game.sfx.CONTACT]:
		check(not player.playing or player.stream_paused,"paused contact")
	game.set_battle_paused(false)
	var mix=game.sfx
	var drummer=place(12,325.,565.)
	var wolf=place(10,380.,565.)
	mix.stop_all()
	drummer.target=weakref(foe)
	for i in 3:
		drummer.special_attack=drummer.strike%3==2
		b.impact(drummer)
		check(mix.next_allowed.has("call_frog")== (i==2),"third beat croak")
	mix.animal_event("guard_up",s,null,0.)
	check(not mix.next_allowed.has("call_goat"),"no competing animal call")
	mix.stop_all()
	wolf.target=weakref(foe)
	b.impact(wolf)
	check(not mix.next_allowed.has("call_wolf"),"no howl on ordinary hit")
	foe.hp=1.
	b.impact(wolf)
	check(foe.dead and mix.next_allowed.has("call_wolf"),"kill howl")
	game.set_battle_paused(true)
	check(mix.pools[mix.ANIMAL][0].stream_paused,"paused howl")
	game.set_battle_paused(false)
	mix.stop_all()
	mix.animal_event("evolve",s,null,2000.)
	check(not mix.next_allowed.has("call_yeti"),"distant roar culled")
	await RenderingServer.frame_post_draw
	game.queue_free()
	await process_frame
	print("Feedback errors ",errors)
	quit(errors)
