extends "res://scripts/unit_art.gd"

const CAMP=preload("res://art/scenes/pass/camp.png")
const SPRING_CAMP=preload("res://art/scenes/spring/camp.png")
const VIEW=Rect2(80,160,840,438)
const COLUMNS=5
const PITCH=Vector2(164,217)
const CARD=Vector2(148,201)
var catalog=range(Rules.UNITS.size())
var back=Node2D.new()
var ui
var offset=0.
var tracking=false
var dragging=false
var origin=Vector2.ZERO
var anchor=0.
var on_thumb=false

func setup(owner_ui):
	ui=owner_ui
	back.name="Camp"
	back.show_behind_parent=true
	back.hide()
	back.draw.connect(paint_camp)
	ui.add_child(back)
	var window=Control.new()
	window.name="LibraryViewport"
	window.mouse_filter=Control.MOUSE_FILTER_IGNORE
	window.position=VIEW.position
	window.size=VIEW.size
	window.clip_contents=true
	back.add_child(window)
	window.add_child(self)

func paint_camp():
	var spring=ui.Tower.spring(ui.game.tower.level)
	back.draw_texture_rect(SPRING_CAMP if spring else CAMP,Rect2(0,0,1600,900),false)
	atlas.patch(back,"library",Rect2(27,86,933,579))

func limit():
	return maxf(0.,(ceili(float(catalog.size())/COLUMNS)-2)*PITCH.y)

func card_rect(index):
	return Rect2(Vector2(12+index%COLUMNS*PITCH.x,10+floori(float(index)/COLUMNS)*PITCH.y-offset),CARD)

func first_visible():
	return floori(offset/PITCH.y)*COLUMNS

func index_at(pos):
	if not VIEW.has_point(pos):return -1
	for i in range(first_visible(),mini(catalog.size(),first_visible()+3*COLUMNS)):
		if card_rect(i).has_point(pos-VIEW.position):return i
	return -1

func unit_at(pos):
	var index=index_at(pos)
	return catalog[index] if index>=0 else -1

func card_at(pos):
	var rect=card_rect(index_at(pos))
	rect.position+=VIEW.position
	return rect

func thumb_height():
	return maxf(44.,VIEW.size.y*VIEW.size.y/(limit()+VIEW.size.y))

func scroll_to(value):
	offset=roundf(clampf(value,0.,limit()))
	ui.clear_hover()
	ui.queue_redraw()
	queue_redraw()

func cancel():
	tracking=false
	dragging=false

# Defer a card click until release only when the list can scroll.
func consume(event):
	if limit()<=0:return false
	if event is InputEventPanGesture and VIEW.has_point(event.position):
		scroll_to(offset+event.delta.y*45.)
		return true
	if event is InputEventMouseMotion and tracking:
		var dy=event.position.y-origin.y
		if dragging or absf(dy)>6:
			dragging=true
			scroll_to(anchor+dy*limit()/(VIEW.size.y-thumb_height()) if on_thumb else anchor-dy)
		return true
	if not event is InputEventMouseButton:return false
	if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and tracking:
		var id=unit_at(event.position)
		if not dragging and id>=0 and id==unit_at(origin):
			ui.suppress_hover()
			ui.game.handle("unit_%d"%id)
		cancel()
		return true
	if not event.pressed or not VIEW.has_point(event.position):return false
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var direction=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
		scroll_to(offset+direction*PITCH.y*.5*(event.factor if event.factor>0 else 1.))
		return true
	if event.button_index!=MOUSE_BUTTON_LEFT:return false
	tracking=true
	origin=event.position
	on_thumb=origin.x>=VIEW.end.x-18.
	dragging=on_thumb
	if on_thumb:
		var travel=VIEW.size.y-thumb_height()
		var dy=origin.y-VIEW.position.y-offset/limit()*travel
		if dy<0 or dy>thumb_height():
			scroll_to((origin.y-VIEW.position.y-thumb_height()*.5)*limit()/travel)
	anchor=offset
	return true

func _draw():
	for i in range(first_visible(),mini(catalog.size(),first_visible()+3*COLUMNS)):
		var k=catalog[i]
		var r=card_rect(i)
		var x=r.position.x
		var y=r.position.y
		portrait_frame(r,ui.preview==k,k,121)
		if k in ui.game.tower.roster:art("check",Rect2(x+107,y+1,41,41))
		label(x+74,y+154,Rules.UNITS[k].name,23,LIGHT,true,true,4)
		icon(0,x+31,y+160,34)
		label(x+90,y+187,str(Rules.UNITS[k].cost),23,LIGHT,true,true,4)
	if limit()>0:
		var track=Rect2(VIEW.size.x-12,0,9,VIEW.size.y)
		cut(track,4,Color("090d20"),Color("13172b"))
		var y=(track.size.y-thumb_height())*offset/limit()
		cut(Rect2(track.position.x+1,y,7,thumb_height()),3,Color("99efff"),Color("447eab"))
