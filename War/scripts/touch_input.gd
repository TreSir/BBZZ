extends RefCounted

# Coordinates have already been transformed to the 1600 x 900 gameplay canvas.
const SLOP=15.
const HOLD_MS=350
const OUTSIDE=Vector2(-1000,-1000)
var pointer=-1
var order=-1
var order_area=Rect2()
var origin=Vector2.ZERO
var last=Vector2.ZERO
var started=0
var moved=false

func holding():
	return pointer>=0 and not moved and Time.get_ticks_msec()-started>=HOLD_MS

func clear_pointer(game):
	pointer=-1
	game.ui.mouse=OUTSIDE
	game.ui.clear_hover()
	game.ui.queue_redraw()

func cancel(game):
	if order>=0 and game.held=="touch":game.release_order()
	order=-1
	cancel_pointer(game)

func cancel_pointer(game):
	if game.ui:game.ui.test_bar.cancel_hold()
	if pointer<0:return
	game.ui.library.cancel()
	game.ui.camp.cancel()
	game.ui.lineup_drag.cancel()
	game.ui.world.tracking=false
	game.ui.expedition.tracking=false
	if game.drag in game.SLIDERS:game.save_audio()
	game.drag=""
	game.placing=false
	clear_pointer(game)

func button(game,pos,down):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=pos
	e.global_position=pos
	e.pressed=down
	game._dispatch_input(e)

# Expand compact controls into the nearest unclaimed space, never over a neighbor.
func target(game,pos):
	var ui=game.ui
	if ui.at(pos)!=null or ui.legion.opened or ui.presets_open or ui.test_bar.opened:return pos
	var best=pos
	var distance=14.
	for key in ui.boxes:
		var r:Rect2=ui.boxes[key]
		if not r.has_area() or minf(r.size.x,r.size.y)>=90.:continue
		var p=pos.clamp(r.position+Vector2.ONE,r.end-Vector2.ONE)
		var d=pos.distance_to(p)
		if d<distance and is_same(ui.at(p),key):
			best=p
			distance=d
	return best

func begin(game,index,pos):
	if game.transition.active:return
	pos=target(game,pos)
	if game.screen=="battle" and not game.settings_open and not game.result and not game.ui.test_bar.opened:
		var key=game.ui.at(pos)
		# Recruitment owns just its finger. Camera and instant actions stay available.
		if key is int and not game.pause and game.b.wave:
			if order<0 and key<game.b.allowed.size():
				order=index
				order_area=game.ui.boxes[key].grow(SLOP)
				game.choose(key,"touch")
			return
		if key is String and key in ["pause","settings","front","speed","act"]:
			if key=="front":cancel_camera(game)
			game.handle(key)
			return
	if pointer>=0:return
	pointer=index
	origin=pos
	last=pos
	started=Time.get_ticks_msec()
	moved=false
	game.ui.clear_hover()
	button(game,pos,true)

func cancel_camera(game):
	if pointer>=0 and game.drag in ["field","map"]:
		game.drag=""
		clear_pointer(game)

func move(game,pos):
	var delta=pos-origin
	if not moved:
		if delta.length()<SLOP and game.ui.test_bar.pressed_at<0:return
		# Swipe the overflowing lineup immediately. Hold first to move a member.
		var row=game.ui.lineup_drag
		if row.source>=0 and row.limit()>0 and not holding() and absf(delta.x)>absf(delta.y):
			row.source=-1
			row.sliding=true
			row.start_offset=row.offset
		moved=true
	var e=InputEventMouseMotion.new()
	e.position=pos
	e.global_position=pos
	e.relative=pos-last
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	last=pos
	game._dispatch_input(e)

func consume(game,e):
	if e is InputEventScreenTouch and e.pressed and not e.canceled:
		begin(game,e.index,e.position)
	elif e.index==order:
		if e is InputEventScreenTouch or not order_area.has_point(e.position):
			order=-1
			if game.held=="touch":game.release_order()
	elif e.index==pointer:
		if e is InputEventScreenTouch and e.canceled:
			cancel_pointer(game)
			return
		if last!=e.position:move(game,e.position)
		if e is InputEventScreenTouch:
			button(game,last,false)
			clear_pointer(game)
