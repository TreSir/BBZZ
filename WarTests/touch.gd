extends SceneTree

var game
var errors=0

func _initialize():
	call_deferred("test")

func expect(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1

func finger(id,pos,down,cancelled=false):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=pos
	e.pressed=down
	e.canceled=cancelled
	game._input(e)

func move(id,pos):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=pos
	game._input(e)

func tap(pos,id=0):
	finger(id,pos,true)
	finger(id,pos,false)

func draw_frame():
	await process_frame
	await RenderingServer.frame_post_draw

func test():
	game=load("res://Battle.tscn").instantiate()
	game.mobile=true
	game.check=true
	root.add_child(game)
	game.set_process_input(false)
	game.tower.save_path="user://touch_scratch.cfg"
	game.audio_path="user://touch_audio_scratch.cfg"
	game.tower.roster=range(8)
	game.tower.active_skill="rally"
	game.tower.unlocked=1
	game.tower.level=1
	await draw_frame()
	expect(not quit_on_go_back,"native back stays in the game")
	expect(not Input.emulate_mouse_from_touch,"no duplicate simulated click")
	tap(Vector2(1535,63))
	await draw_frame()
	expect(game.settings_open,"open settings")
	finger(0,Vector2(740,336),true)
	move(0,Vector2(870,336))
	finger(0,Vector2(870,336),false)
	expect(game.volume==50 and game.drag=="","settings slider")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await draw_frame()
	expect(not game.settings_open,"back closes settings")
	tap(Vector2(339,674))
	await draw_frame()
	expect(game.screen=="modes","start")
	tap(Vector2(414,731))
	await draw_frame()
	expect(game.screen=="world","climb")
	tap(Vector2(290,519))
	await draw_frame()
	expect(game.screen=="stages","region")
	tap(Vector2(1380,836))
	await draw_frame()
	expect(game.screen=="prepare","level")
	var p=Vector2(325,265)
	finger(0,p,true)
	game.touch.started-=400
	move(0,p+Vector2(5,8))
	await draw_frame()
	expect(game.ui.last_hover=="unit_0","inspect card")
	finger(0,p,false)
	expect(game.tower.roster==range(8),"inspect without toggling")
	finger(0,p,true)
	move(0,p-Vector2(0,150))
	finger(0,p-Vector2(0,150),false)
	expect(game.ui.library.offset==150 and game.tower.roster==range(8),"library swipe")
	game.ui.library.filter_by(1)
	tap(p)
	expect(game.tower.roster.size()==7,"tap in short list")
	game.tower.roster=range(8)
	var row=game.ui.lineup_drag
	var slot=row.rect(1).get_center()
	expect(row.limit()==0 and row.ROW.has_point(row.rect(7).get_center()),"all eight slots visible")
	row.reset_scroll()
	finger(0,slot,true)
	game.touch.started-=400
	move(0,slot+Vector2(102,0))
	finger(0,slot+Vector2(102,0),false)
	expect(game.tower.roster[2]==1,"hold to reorder")
	tap(Vector2(1297,786))
	await draw_frame()
	expect(game.screen=="battle","challenge")
	game.countdown=0.
	game.b.start()
	await draw_frame()
	var card=game.ui.boxes[0].get_center()
	finger(1,card,true)
	expect(game.b.pressed and game.b.bought[0]==1,"one order per press")
	finger(2,Vector2(900,400),true)
	move(2,Vector2(650,400))
	finger(2,Vector2(650,400),false)
	expect(game.scroll==250 and game.b.pressed,"pan while recruiting")
	tap(game.ui.boxes["speed"].get_center(),2)
	expect(game.rate==2 and game.b.pressed,"change speed during hold")
	game.b.shout[0]=0.
	tap(game.ui.boxes["act"].get_center(),2)
	expect(game.b.shout[0]>0 and game.b.pressed,"legion skill during hold")
	tap(game.ui.boxes["map"].get_center(),2)
	expect(game.scroll>250 and game.b.pressed,"map during hold")
	finger(1,card,false,true)
	expect(not game.b.pressed,"cancel order")
	finger(1,card,true)
	move(1,card-Vector2(0,220))
	expect(not game.b.pressed,"slide out to stop")
	finger(1,card,false)
	finger(1,card,true)
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(game.pause and not game.b.pressed,"back releases order and pauses")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(not game.pause,"resume")
	finger(1,card,true)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	expect(game.pause and not game.b.pressed and game.touch.order==-1,"suspend safely")
	game.tower.level=4
	game.tower.active_skill="bastion"
	game.menu("prepare")
	await draw_frame()
	tap(Vector2(1297,786))
	game.countdown=0.
	game.b.start()
	await draw_frame()
	expect(game.b.allowed.size()==6 and not game.ui.boxes.has(6),"special battle cards")
	tap(game.ui.boxes[0].get_center())
	game.b.shout[0]=0.
	tap(game.ui.boxes["act"].get_center())
	expect(game.aiming,"arm targeted skill")
	tap(Vector2(1400,560))
	expect(game.aiming and game.b.shout[0]==0,"miss keeps cooldown")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(not game.aiming and not game.pause,"back cancels aim first")
	tap(game.ui.boxes["act"].get_center())
	var soldier=game.b.team[0][0]
	soldier.x=900.
	game.set_scroll(500.)
	finger(2,Vector2(790,530),true)
	move(2,Vector2(400,soldier.y))
	await draw_frame()
	finger(2,Vector2(400,soldier.y),false)
	expect(soldier.barrier>0 and not game.aiming and game.scroll==500.,"drag to cast in world coordinates")
	game.stop_sounds()
	game.queue_free()
	await create_timer(.35).timeout
	print("touch errors: ",errors)
	quit(errors)
