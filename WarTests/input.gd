extends SceneTree
var game
var errors=0
func _initialize():
	call_deferred("test")
func expect(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1
# Isolate pointer input when the desktop is in use during an automated run.
var isolated="--isolated" in OS.get_cmdline_user_args()
func inject(event):
	if isolated:game._input(event)
	else:root.push_input(event,true)

func click(x,y,r=false):
	var e=InputEventMouseButton.new()
	e.button_index=2 if r else 1
	e.position=Vector2(x,y)
	e.pressed=true
	inject(e)
	e.pressed=false
	inject(e)
func press(code):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	inject(e)
	e.pressed=false
	inject(e)
func shot(key):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../WarTests/play-"+key+".png"))

func inspect(pos,key):
	var motion=InputEventMouseMotion.new()
	motion.position=pos
	motion.global_position=pos
	inject(motion)
	await create_timer(.34).timeout
	await shot(key)
	print(key," hover ",game.ui.last_hover," pointer ",game.ui.mouse," expected ",pos)

func test():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	if isolated:game.set_process_input(false)
	await process_frame
	await RenderingServer.frame_post_draw
	game.tower.save_path="user://smoke_snow.cfg"
	game.tower.level=1
	game.tower.unlocked=1
	game.tower.saves=[[],[],[]]
	game.tower.roster=game.Tower.DEFAULT.duplicate()
	await shot("title")
	expect(game.ui.at(Vector2(1540,114))=="exit" and game.ui.at(Vector2(1540,82))==null,"stacked exit and gap")
	click(1540,50)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.screen=="title" and game.settings_open,"title settings")
	click(800,596)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(not game.settings_open and game.screen=="title","settings done")
	click(765,639)
	await shot("modes")
	expect(game.screen=="modes","mode selection")
	click(314,450)
	click(1264,465)
	expect(game.screen=="modes" and game.ui.at(Vector2(314,450))==null and game.ui.at(Vector2(1264,465))==null,"locked modes")
	click(112,58)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.screen=="title","back to title")
	press(KEY_ENTER)
	await process_frame
	await RenderingServer.frame_post_draw
	click(759,349)
	await shot("map")
	expect(game.screen=="stages","stage map")
	click(1224,321)
	click(489,596)
	expect(game.screen=="stages" and game.tower.level==1,"locked level")
	click(1241,215)
	await shot("prep")
	expect(game.screen=="prepare" and game.tower.level==1,"choose stage from list")
	click(101,53)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.screen=="stages","back to map")
	press(KEY_ESCAPE)
	expect(game.screen=="modes","back to modes")
	press(KEY_ESCAPE)
	expect(game.screen=="title","escape to title")
	press(KEY_ENTER)
	press(KEY_ENTER)
	await process_frame
	await RenderingServer.frame_post_draw
	click(172,790)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.screen=="prepare","choose stage from map")
	click(902,340)
	expect(game.tower.roster.size()==9,"remove member")
	click(120,708)
	click(215,708)
	click(1450,524)
	expect(game.tower.saves[0].size()==9 and game.tower.saves[0][0]==1,"save preset")
	await shot("saved")
	click(905,163)
	click(1346,530)
	expect(game.tower.roster==game.tower.saves[0],"load preset")
	click(905,163)
	click(1297,786)
	await shot("countdown")
	var b=game.b
	click(275,820)
	expect(not b.wave and b.bought==[0,0],"no early spawn")
	game.countdown=.01
	await create_timer(.12).timeout
	expect(b.bought==[0,1],"enemy first")
	click(275,820)
	click(275,820)
	press(KEY_R)
	expect(b.history[0][0]==2 and b.history[0][3]==1 and not b.pressed,"taps")
	var e=InputEventMouseButton.new()
	e.button_index=1
	e.position=Vector2(364,820)
	e.pressed=true
	inject(e)
	await create_timer(.63).timeout
	e.pressed=false
	inject(e)
	var count=b.bought[0]
	expect(count>=5,"hold")
	await create_timer(.54).timeout
	expect(b.bought[0]==count and not b.pressed,"release")
	b.gold[0]=5000
	for k in [KEY_T,KEY_Y,KEY_U,KEY_I,KEY_O,KEY_P]:press(k)
	expect(b.history[0].slice(4,10)==[1,1,1,1,1,1],"6 new hotkeys")
	await create_timer(1.05).timeout
	await shot("base")
	click(1408,40)
	expect(game.rate==2,"speed up")
	click(1408,40)
	expect(game.rate==1,"speed reset")
	click(1554,40)
	await shot("settings")
	var at_open=b.ticks
	expect(game.settings_open and game.pause,"gear freezes battle")
	click(726,392)
	expect(game.music_volume==25 and not game.music_mute and game.music.playing,"music volume and playback")
	click(562,375)
	expect(game.music_mute and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"music mute")
	click(562,375)
	expect(not game.music_mute and game.music_volume==25 and game.music.stream.loop,"music restore")
	click(620,504)
	expect(game.mute,"volume zero")
	var slider=InputEventMouseButton.new()
	slider.button_index=MOUSE_BUTTON_LEFT
	slider.position=Vector2(670,504)
	slider.pressed=true
	inject(slider)
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(832,504)
	inject(motion)
	slider.position=motion.position
	slider.pressed=false
	inject(slider)
	expect(game.volume==50 and not game.mute and game.drag=="","volume slider")
	expect(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effects"))),.5),"mixer volume")
	click(562,487)
	expect(game.mute,"speaker mute")
	click(562,487)
	expect(not game.mute and game.volume==50,"restore volume")
	game.volume=1
	game.music_volume=1
	game.load_audio()
	expect(game.volume==50 and game.music_volume==25 and game.music.playing,"audio saved")
	expect(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))),.25),"independent music volume")
	await shot("audio")
	expect(at_open==b.ticks,"settings freeze")
	press(KEY_ESCAPE)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(not game.settings_open and not game.pause,"settings resume")
	click(1496,40)
	await shot("pause")
	var ticks=b.ticks
	var money=b.gold[0]
	var roster_count=b.team[0].size()
	await inspect(Vector2(277,805),"paused-card")
	expect(is_same(game.ui.last_hover,0) and not game.ui.suppressed,"paused card hover")
	click(277,805)
	press(KEY_W)
	var actor=game.sprites[b.team[0][0].id]
	await inspect(actor.position-Vector2(game.cam_display,actor.h*.48),"paused-unit")
	expect(str(game.ui.last_hover).begins_with("soldier_") and not game.ui.suppressed,"paused field hover")
	expect(game.pause and b.ticks==ticks and b.gold[0]==money and b.team[0].size()==roster_count,"freeze")
	click(1554,40)
	await process_frame
	await RenderingServer.frame_post_draw
	click(277,805)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.pause and not game.settings_open and b.ticks==ticks,"return to pause without recruiting")
	click(1496,39)
	await create_timer(.1).timeout
	expect(not game.pause and b.ticks>ticks and not b.pressed,"resume")
	game.check=true
	for i in 285:
		game.tick()
		if i%10==0:game.render_units(.16)
	game.show_camera(game.scroll)
	game.render_units(.1)
	await shot("encounter")
	game.check=false
	b.towers[1]=0
	await create_timer(.1).timeout
	await shot("result")
	expect(game.tower.unlocked==2 and b.won==0,"unlock")
	click(1014,615)
	await shot("next")
	expect(game.tower.level==2 and game.screen=="prepare","next")
	var new_save=game.Tower.new()
	new_save.save_path=game.tower.save_path
	new_save.restore()
	expect(new_save.unlocked==2 and new_save.saves[0][0]==1 and new_save.saves[0].size()==9,"saved to disk")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	press(KEY_ENTER)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.screen=="stages" and game.tower.level==2,"highest floor on re-entry")
	click(172,790)
	expect(game.screen=="prepare" and game.tower.level==1,"replay completed level")
	game.tower.unlocked=8
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	press(KEY_ENTER)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.screen=="stages" and game.tower.page==1 and game.tower.level==8,"open latest chapter")
	click(1115,802)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.tower.page==0,"previous chapter")
	click(1290,321)
	expect(game.screen=="prepare" and game.tower.level==2,"choose from previous chapter")
	game.tower.unlocked=2
	print("Quick input check ",errors," errors")
	quit(errors)
