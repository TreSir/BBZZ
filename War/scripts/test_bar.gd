extends RefCounted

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

func toggle(game):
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
	var b=game.b
	if b.won>=0 or game.result:return
	var money=0
	var food=0
	match i:
		0,1:
			money=1000 if i==0 else b.income[0]
			b.gold[0]+=money
			feedback="金币 +%d"%money
		2:
			food=b.FOOD-b.left[0]
			b.left[0]=b.FOOD
			feedback="人口 +%d"%food if food else "人口已满"
		3:
			b.towers[0]=b.BASE
			feedback="水晶已恢复"
		4:
			var healed=0
			for unit in b.team[0]:
				if not unit.dead and unit.hp<unit.cap:
					unit.hp=unit.cap
					healed+=1
			feedback="恢复 %d 名"%healed if healed else "无伤员"
		5:
			b.shout[0]=0.
			feedback="技能已就绪"
		_:return
	if money or food:
		game.ui.orders.payday(b,money)
		if money>0:game.sound("pay")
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
	if game.result:return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F8:
		toggle(game)
		return true
	if not opened or not e is InputEventMouseButton or not e.pressed or not PANEL.has_point(e.position):return false
	if e.button_index==MOUSE_BUTTON_LEFT:
		var i=hit(e.position)
		if i==BUTTONS.size():toggle(game)
		elif i>=0:execute(game,i)
	return true

func paint(ui):
	ui.board(PANEL)
	ui.label(223,153,"战斗测试",24,ui.PEARL,true,true,3)
	ui.label(223,179,"F8  收起",17,ui.DIM,true)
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
