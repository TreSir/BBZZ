extends SceneTree

var game
var mix
var errors=0

func _initialize():
	call_deferred("test")

func expect(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

# Every option uses the same UI click, once, on press. Release and empty clicks stay silent.
func click_at(pos,button=MOUSE_BUTTON_LEFT,hold=.095,expect_click=false):
	mix.next_allowed.clear()
	var event=InputEventMouseButton.new()
	event.position=pos
	event.button_index=button
	event.pressed=true
	root.push_input(event,true)
	expect(mix.next_allowed.has("click")==(expect_click and not game.mute),"click "+str(pos))
	expect(mix.next_allowed.size()<=1,"extra sound "+str(pos))
	await create_timer(hold).timeout
	var count=mix.next_allowed.size()
	event.pressed=false
	root.push_input(event,true)
	expect(mix.next_allowed.size()==count,"release sound "+str(pos))
	await create_timer(.23).timeout

func test():
	if not "--scratch" in OS.get_cmdline_user_args():
		quit(1)
		return
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.audio_path="user://test_mouse_sfx.cfg"
	game.tower.save_path="user://test_mouse_tower.cfg"
	game.tower.roster=game.Tower.DEFAULT.duplicate()
	game.mute=false
	game.volume=100
	game.music_mute=true
	game.apply_audio()
	mix=game.sfx
	await process_frame
	await RenderingServer.frame_post_draw
	var bus=AudioServer.get_bus_index("Effects")
	var capture=AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus,capture)
	capture.set_recording_active(true)
	await create_timer(.15).timeout
	await click_at(Vector2(20,20))
	await click_at(Vector2(765,639),MOUSE_BUTTON_LEFT,.095,true)
	expect(game.screen=="modes","menu transition")
	await click_at(Vector2(300,450),MOUSE_BUTTON_RIGHT)
	await click_at(Vector2(300,450),MOUSE_BUTTON_MIDDLE)
	game.reset(false)
	game.countdown=0.
	game.b.start()
	game.set_battle_paused(true)
	await click_at(Vector2(450,450),MOUSE_BUTTON_LEFT,.42)
	game.set_battle_paused(false)
	await click_at(Vector2(800,460))
	await click_at(Vector2(275,820),MOUSE_BUTTON_LEFT,.095,true)
	expect(game.b.bought[0]==1,"recruit")
	game.handle("mute")
	await click_at(Vector2(900,390))
	game.handle("mute")
	mix.next_allowed.clear()
	var wheel=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	root.push_input(wheel,true)
	expect(mix.next_allowed.is_empty(),"wheel")
	capture.set_recording_active(false)
	var audio=capture.get_recording()
	if audio and audio.get_length()>1.:
		audio.save_to_wav(ProjectSettings.globalize_path("res://../WarTests/mouse-audio.wav"))
	else:expect(false,"recording")
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	print("Mouse audio check ",errors," errors")
	quit(errors)

