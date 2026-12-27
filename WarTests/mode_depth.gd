extends SceneTree
var game
var errors=0

func _initialize():
	call_deferred("test")

func expect(ok,msg):
	if not ok:
		errors+=1
		printerr("FAIL ",msg)

func click(key):
	var e=InputEventMouseButton.new()
	e.position=game.ui.boxes[key].get_center()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func shot(key=""):
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	if key!="":im.save_png(OS.get_environment("TEMP")+"/bbzz-"+key+".png")
	return im

func test():
	game=load("res://Battle.tscn").instantiate()
	game.check=true
	root.add_child(game)
	game.set_process_input(false)
	game.audio_path="user://test_mode_theme.cfg"
	game.mute=true
	game.music.stop()
	game.menu("modes")
	var ui=game.ui
	ui.modes.select_theme(1)
	ui.mouse=Vector2(800,116)
	await shot("valley")
	expect(ui.at(Vector2(60,55))=="title" and ui.at(Vector2(1538,55))=="settings","nav above scenery")
	click("theme_0")
	await shot("castle")
	expect(ui.modes.theme_id==0 and not ui.modes.terrace.visible,"classic on")
	ui.modes.select_theme(1)
	game.load_audio()
	expect(ui.modes.theme_id==0,"persist classic")
	click("theme_1")
	ui.modes.select_theme(0)
	game.load_audio()
	expect(ui.modes.theme_id==1 and ui.modes.terrace.visible,"persist valley")
	ui.mouse=Vector2(360,400)
	await create_timer(.45).timeout
	await shot("branches")
	expect(ui.at(ui.mouse)=="climb" and ui.modes.hover[0]==1.,"hover on")
	click("settings")
	await shot("valley_settings")
	expect(game.settings_open,"settings modal")
	click("close_settings")
	await shot()
	click("climb")
	await shot()
	expect(game.screen=="world" and not ui.modes.visible,"leave menu")
	game.reset(false)
	game.countdown=0.
	game.b.start()
	game.set_process(false)
	ui.set_process(false)
	var sheet=Image.create(720,406,false,Image.FORMAT_RGBA8)
	var i=0
	for key in ["rally","ward","renew"]:
		game.b.legion_skill=key
		game.b.shout[0]=0.
		ui.mouse=Vector2.ZERO
		ui._process(.3)
		var im=await shot()
		var clip=Rect2i(855,516,240,203)
		sheet.blit_rect(im,clip,Vector2i(i*240,0))
		ui.mouse=ui.legion.CENTER
		ui._process(.3)
		expect(ui.legion.hover==1.,"legion hover "+key)
		await shot()
		ui.hover_since-=300
		im=await shot("focus-"+key)
		sheet.blit_rect(im,clip,Vector2i(i*240,203))
		i+=1
	sheet.save_png(OS.get_environment("TEMP")+"/bbzz-skill.png")
	game.b.shout[0]=12.
	click("act")
	expect(not ui.legion.cast and ui.legion.press_age==0.,"cooldown feedback")
	ui._process(.06)
	await shot("cooldown")
	game.b.legion_skill="rally"
	game.b.shout[0]=0.
	game.b.gold[0]=800
	game.b.press(0)
	game.b.release()
	click("act")
	expect(ui.legion.cast and game.b.shout[0]>0.,"cast")
	ui._process(.19)
	await shot("cast")
	game.stop_sounds()
	game.music.stop()
	game.menu("title")
	game.queue_free()
	await create_timer(.3).timeout
	print("Mode and legion checks: ",errors," failures")
	quit(1 if errors else 0)
