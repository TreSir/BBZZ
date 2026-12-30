extends RefCounted

const PAY_CLOCK=Rect2(720,0,160,98)
const HOLD_MS=3000
var pressed_at:=-1
const PANEL=Rect2(134,105,1332,104)
const BUTTONS=[
	["coins","金币 +1000"],
	["income","领取军饷"],
	["helmet","补满人口"],
	["blue","水晶满血"],
	["health","全军回血"],
	["horn","刷新军团技"]
]
var opened=false
var feedback=""
var flash_until=0
var active=-1

func cancel_hold():
	pressed_at=-1

func can_hold(game):
	return game.screen=="battle" and game.b and (not game.b.duel or (game.duel.live and game.b.wave>0)) and not game.result and not game.settings_open and not game.transition.active and not opened

func poll(game):
	if pressed_at<0:return
	if not can_hold(game):
		cancel_hold()
	elif Time.get_ticks_msec()-pressed_at>=HOLD_MS:
		toggle(game)

func toggle(game):
	cancel_hold()
	game.cancel_aim()
	game.release_order()
	game.drag=""
	opened=not opened
	active=-1
	flash_until=0
	game.ui.clear_hover()
	game.ui.queue_redraw()
	game.sound("click")

func area(i):
	return Rect2(299+i*180,127,170,59)

func execute(game,i):
	if game.b.won>=0 or game.result:return
	if game.b.duel:
		game.duel.order("test",i)
	else:
		game.b.test_order(game.b.local_side,i)

func applied(game,i,amount):
	match i:
		0,1:
			feedback="金币 +%d"%amount
			game.ui.orders.payday(game.b,amount)
			game.sound("pay")
		2:feedback="人口 +%d"%amount if amount else "人口已满"
		3:feedback="水晶已恢复"
		4:feedback="恢复 %d 名"%amount if amount else "无伤员"
		5:feedback="技能已就绪"
	game.sound("click")
	active=i
	flash_until=Time.get_ticks_msec()+950
	game.ui.queue_redraw()

func hit(pos):
	for i in BUTTONS.size():
		if area(i).has_point(pos):return i
	if pos.distance_to(Vector2(1410,157))<32.:return BUTTONS.size()
	return -1

func consume(game,e):
	if game.result or (game.b.duel and (not game.duel.live or not game.b.wave)):return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F8:
		toggle(game)
		return true
	# touch_input dispatches the same left-button events as the desktop.
	if pressed_at>=0 and e is InputEventMouseMotion:
		if not PAY_CLOCK.has_point(e.position):cancel_hold()
		return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and PAY_CLOCK.has_point(e.position) and can_hold(game):
			pressed_at=Time.get_ticks_msec()
			return true
		if not e.pressed and pressed_at>=0:
			if PAY_CLOCK.has_point(e.position) and not e.canceled:poll(game)
			cancel_hold()
			return true
	if not opened or not e is InputEventMouseButton or not e.pressed or not PANEL.has_point(e.position):return false
	if e.button_index==MOUSE_BUTTON_LEFT:
		var i=hit(e.position)
		if i==BUTTONS.size():toggle(game)
		elif i>=0:execute(game,i)
	return true

func paint(ui):
	ui.board(PANEL)
	ui.label(223,166,"战斗测试",24,ui.PEARL,true,true,3)
	var hot=hit(ui.mouse)
	for i in BUTTONS.size():
		var r=area(i)
		var on=active==i and Time.get_ticks_msec()<flash_until
		ui.plate(r,ui.OCEAN if on else ui.LEATHER,11.,3.,i==hot)
		if i==hot or on:ui.trace(r.grow(-3.),9.,ui.AQUA if on else ui.GOLD,1.7)
		var p=r.get_center()
		if on:ui.label(p.x,p.y+8,feedback,21,ui.LIGHT,true,true,3)
		else:
			ui.art(BUTTONS[i][0],Rect2(p.x-74,p.y-19,38,38))
			ui.label(p.x+19,p.y+8,BUTTONS[i][1],20,ui.PEARL,true,true,3)
	var q=Vector2(1410,157)
	ui.round_key(q,25.,ui.CLAY,hot==BUTTONS.size())
	for d in [-1,1]:
		var v=Vector2(9,d*9)
		ui.draw_line(q-v,q+v,ui.PEARL,5.,true)
