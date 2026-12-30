extends "res://scripts/unit_art.gd"

const REMOVE=-2
const CANCEL=-1
const PITCH=102
const VISIBLE_SLOTS=Rules.SLOTS
const ROW=Rect2(76,750,PITCH*VISIBLE_SLOTS,126)
const AREA=Rect2(31,750,906,127)
var source=-1
var anchor=Vector2.ZERO
var grab=Vector2.ZERO
var dragging=false
var sliding=false
var start_offset=0.
var offset=0.
var goal=0.
var ui

func setup(owner_ui):
	ui=owner_ui
	var window=Control.new()
	window.name="LineupViewport"
	window.mouse_filter=Control.MOUSE_FILTER_IGNORE
	window.position=ROW.position
	window.size=ROW.size
	window.clip_contents=true
	ui.library.back.add_child(window)
	window.add_child(self)
	position=-ROW.position

func reset_scroll():
	cancel()
	offset=0.
	goal=0.

func limit():
	var slots=ui.game.tower.roster.size()
	if dragging:slots=mini(slots+1,Rules.SLOTS)
	return maxi(0,slots-VISIBLE_SLOTS)*PITCH

func reveal(i):
	goal=clampf(goal,(i+1)*PITCH-ROW.size.x,i*PITCH)
	goal=clampf(goal,0.,limit())

func advance(dt):
	var end=limit()
	if dragging and ui.mouse.y>=ROW.position.y and ui.mouse.y<AREA.end.y:
		var x=ui.mouse.x
		var direction=-1 if x>=AREA.position.x and x<ROW.position.x+18 else (1 if x>ROW.end.x-18 and x<=AREA.end.x else 0)
		if direction!=0:
			goal=clampf(offset+direction*dt*425.,0.,end)
			offset=goal
	goal=clampf(goal,0.,end)
	offset=lerpf(offset,goal,1.-exp(-dt*22.))
	if absf(offset-goal)<.4:offset=goal

func rect(i):
	return Rect2(ROW.position.x+5+i*PITCH-roundf(offset),762,92,100)

func cancel():
	if sliding or source>=0:goal=roundf(offset/PITCH)*PITCH
	source=-1
	dragging=false
	sliding=false

func target(pos):
	if pos.y<707:return REMOVE
	if ROW.has_point(pos) or (dragging and AREA.has_point(pos)):
		var x=clampf(pos.x-ROW.position.x,0.,ROW.size.x-1.)
		return floori((x+roundf(offset))/PITCH)
	return CANCEL

func slide(pos):
	offset=clampf(start_offset+anchor.x-pos.x,0.,limit())
	goal=offset

func scroll_input(e):
	if sliding:
		if e is InputEventMouseMotion:slide(e.position)
		if e is InputEventMouseButton and not e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
			slide(e.position)
			cancel()
		return true
	if limit()<=0 or not (e is InputEventMouse or e is InputEventPanGesture) or not AREA.has_point(e.position):return false
	if e is InputEventPanGesture:
		var delta=e.delta.x if absf(e.delta.x)>absf(e.delta.y) else e.delta.y
		goal=clampf(goal+delta*45.,0.,limit())
		return true
	if not e is InputEventMouseButton or not e.pressed:return false
	var side=0
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT:side=-1
		MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_RIGHT:side=1
		MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE:
			if e.position.x<ROW.position.x:side=-1
			elif e.position.x>=ROW.end.x:side=1
			else:
				var i=target(e.position)
				if e.button_index==MOUSE_BUTTON_LEFT and i>=0 and i<ui.game.tower.roster.size() and rect(i).has_point(e.position):return false
				sliding=true
				anchor=e.position
				start_offset=offset
				goal=offset
		_:return false
	if side:goal=clampf((roundf(goal/PITCH)+side)*PITCH,0.,limit())
	ui.suppress_hover()
	return true

func consume(e):
	var game=ui.game
	var roster=game.tower.roster
	if (source>=0 or sliding) and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		cancel()
		ui.clear_hover()
		return true
	if source<0:
		if scroll_input(e):return true
		if not (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):return false
		var i=target(e.position)
		if i<0 or i>=roster.size() or not rect(i).has_point(e.position):return false
		source=i
		anchor=e.position
		grab=rect(i).get_center()-anchor
		goal=offset
		ui.suppress_hover()
		game.pending_save=-1
		return true
	if e is InputEventMouse:
		if e.position.distance_to(anchor)>8.:dragging=true
		if dragging:
			game.pending_unit=-1
			game.ttl=0.
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		var i=source
		var drop=target(e.position)
		var moved=dragging
		cancel()
		if not moved:
			game.handle("slot_%d"%i)
			reveal(i)
		elif drop!=CANCEL and drop!=i:
			var member=roster[i]
			if drop==REMOVE:
				roster.remove_at(i)
				ui.preview=-1 if roster.is_empty() else roster[mini(i,roster.size()-1)]
			else:
				game.tower.move_member(i,drop)
				ui.preview=member
				reveal(mini(drop,roster.size()-1))
			game.sound("click")
		ui.suppress_hover()
	return true

func paint():
	for i in ui.game.tower.roster.size():
		var shown=rect(i).intersection(ROW)
		if shown.has_area():ui.boxes["slot_%d"%i]=shown
	queue_redraw()
	if limit()<=0:return
	for side in [-1,1]:
		var p=Vector2(53 if side<0 else 915,812)
		var r=Rect2(p-Vector2(21,52),Vector2(42,104))
		var active=goal>0. if side<0 else goal<limit()
		if active:ui.boxes["lineup_%d"%side]=r
		var hot=active and r.has_point(ui.mouse)
		var c=ui.AQUA if hot else (ui.PEARL if active else Color("806452"))
		ui.draw_polyline([p+Vector2(-6*side,-12),p+Vector2(6*side,0),p+Vector2(-6*side,12)],c,5.,true)

func _draw():
	var roster=ui.game.tower.roster
	var drop=target(ui.mouse) if dragging else CANCEL
	for i in Rules.SLOTS:
		var r=rect(i)
		if not ROW.intersects(r):continue
		var id=roster[i] if i<roster.size() else -1
		var hot=id>=0 and r.has_point(ui.mouse) and not sliding and not ui.presets_open and not ui.legion.opened and not ui.game.settings_open
		if dragging:
			hot=i==mini(drop,roster.size()-1)
			if drop==REMOVE or drop>=roster.size():
				if i>=source:id=roster[i+1] if i+1<roster.size() else -1
			elif i==source:
				id=roster[drop] if drop>=0 and drop!=i else -1
			if hot:id=-1
		portrait_frame(r,hot,id)
		if not ui.game.duel.in_room and i>=ui.Tower.capacity(ui.game.tower.level):
			plate(Rect2(r.position+Vector2(5,61),Vector2(82,33)),TIMBER,6.,2.)
			label(r.get_center().x,r.position.y+85,"替补",18,PEARL,true,true,2)
		if dragging and hot:trace(r.grow(2),11.,AQUA,3.)

func ghost():
	var pos=ui.mouse+grab
	var drop=target(ui.mouse)
	var r=Rect2(pos-Vector2(51,53),Vector2(102,106))
	ui.cut(Rect2(r.position+Vector2(4,9),r.size).grow(4),14.,Color("190c0b72"),Color("190c0b99"))
	ui.portrait_frame(r,false,ui.game.tower.roster[source])
	ui.trace(r,12.,ui.CLAY if drop==REMOVE else ui.GOLD,4.)
	if drop==REMOVE:
		ui.label(pos.x,maxf(33.,pos.y-72),"松手下阵",24,ui.PEARL,true,true,6)
