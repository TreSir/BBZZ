extends SceneTree
var errors=0

func expect(ok,msg):
	if not ok:
		errors+=1
		push_error(msg)

func _initialize():
	call_deferred("test")

func test():
	var game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.check=true
	game.music_mute=true
	game.music.stop()
	var t=game.tower
	t.save_path="user://free_select_check.cfg"
	t.unlocked=1
	expect(not t.free_select,"normal play starts with progressive unlocking")
	t.free_select=true
	game.route("climb")
	game.route("region_%d"%t.page)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.ui.at(Vector2(539,469))=="level_2_pin","map pins")
	expect(game.ui.at(Vector2(502,52))=="area_1","next section")
	game.route("region_1")
	game.route("area_1")
	game.ui.expedition.update(t,1.)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.ui.at(Vector2(1223,357))=="level_12_pin","spring capital")
	expect(t.selected_on_page()==7,"keyboard choice")
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../WarTests/free-select.png"))
	game.route("level_12")
	expect(game.screen=="prepare" and t.level==12,"skip to 12")
	game.route("challenge")
	expect(game.b.level==12 and game.land.spring,"spring battle")
	expect(t.win(),"save")
	var saved=game.Tower.new()
	saved.save_path=t.save_path
	saved.restore()
	expect(saved.unlocked==1,"skip does not overwrite progress")
	game.route("next")
	expect(t.level==13,"next stage across seasons")
	game.route("region_24")
	game.route("level_150")
	expect(t.level==150 and t.page==24,"late loop")
	t.free_select=false
	t.level=1
	game.route("climb")
	game.route("region_%d"%t.page)
	game.route("region_1")
	game.route("level_12")
	expect(t.level==1 and t.page==0 and game.screen=="stages","normal locks")
	expect(t.win() and t.unlocked==2,"normal progress")
	game.route("climb")
	game.route("region_%d"%t.page)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.ui.at(Vector2(539,469))=="level_2_pin","unlock next node")
	expect(game.ui.at(Vector2(922,545))==null,"third node remains locked")
	var press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.position=Vector2(539,469)
	press.pressed=true
	game._input(press)
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(52,622)
	game._input(motion)
	press.position=motion.position
	press.pressed=false
	game._input(press)
	expect(t.page==0 and game.ui.expedition.area==1 and game.screen=="stages","drag across map without entering a stage")
	game.route("region_2")
	expect(t.page==0,"next circuit remains locked")
	t.unlocked=6
	t.level=6
	expect(t.win() and t.unlocked==7,"clear snow castle to unlock valley")
	game.route("climb")
	game.route("region_%d"%t.page)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(t.page==1 and game.ui.at(Vector2(310,669))=="level_7_pin","valley first node")
	print("Free select: ",errors," errors")
	game.music.stop()
	game.queue_free()
	await create_timer(.20).timeout
	quit(errors)
