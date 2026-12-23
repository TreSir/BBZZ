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
	var t=game.tower
	t.save_path="user://free_select_check.cfg"
	t.unlocked=1
	expect(t.free_select,"testing/free_select enabled")
	game.route("climb")
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.ui.at(Vector2(489,596))=="level_2_pin","map pins")
	expect(game.ui.at(Vector2(1430,805))=="page_1","next page")
	game.route("page_1")
	await process_frame
	await RenderingServer.frame_post_draw
	expect(game.ui.at(Vector2(1240,700))=="level_12","spring list")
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
	game.route("page_24")
	game.route("level_150")
	expect(t.level==150 and t.page==24,"late loop")
	t.free_select=false
	t.level=1
	game.route("climb")
	game.route("page_1")
	game.route("level_12")
	expect(t.level==1 and t.page==0 and game.screen=="stages","normal locks")
	expect(t.win() and t.unlocked==2,"normal progress")
	print("Free select: ",errors," errors")
	game.queue_free()
	await process_frame
	quit(errors)
