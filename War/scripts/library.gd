extends "res://scripts/unit_art.gd"

const CAMP=preload("res://art/scenes/pass/camp.png")
const SPRING_CAMP=preload("res://art/scenes/spring/camp.png")
const REALM_CAMPS=preload("res://art/scenes/realms/camps.png")
const VIEW=Rect2(244,160,687,438)
const COLUMNS=4
const FILTERS=[
	["","helmet"],
	["defense","heavy_armor"],
	["breakthrough","role"],
	["suppression","attack"],
	["utility","health"]
]
var category=0
const PITCH=Vector2(164,217)
const CARD=Vector2(148,201)
var catalog=range(Rules.UNITS.size())
var back=preload("res://scripts/skin.gd").new()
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
	var key="meadow" if ui.game.duel.in_room else ui.Tower.terrain_key(ui.game.tower.level)
	if key=="forge" or key=="aerie":
		back.draw_texture_rect_region(REALM_CAMPS,Rect2(0,0,1600,900),Rect2(0,2 if key=="forge" else 629,1254,623))
	else:back.draw_texture_rect(SPRING_CAMP if key=="meadow" else CAMP,Rect2(0,0,1600,900),false)
	back.draw_rect(Rect2(0,0,1600,900),Color("351c2033"))
	# A low timber dais grounds the animated units in both camps.
	for i in 4:
		back.draw_set_transform(Vector2(1253,548-i*4),0,Vector2(1.,.15))
		back.draw_circle(Vector2.ZERO,218-i*2,[COAL,BRONZE,COAL,LEATHER][i],true,-1,true)
	back.draw_set_transform(Vector2.ZERO)
	for y in [-2,-1,0,1,2]:
		var span=205.*sqrt(1.-pow(y/3.,2.))
		var start=Vector2(1253-span,536+y*10)
		back.draw_line(start,start+Vector2(span*2,0),Color("452617"),2.,true)
		back.draw_line(start+Vector2.DOWN,start+Vector2(span*2,1),Color("aa6d3e"),1.,true)
		back.grain(Rect2(start+Vector2(0,-13),Vector2(span*2,18)))
	for side in [-1,1]:
		for x in [137,169,196]:
			back.tack(Vector2(1253+side*x,536+31*sqrt(1.-pow(x/218.,2.))),3.)
	back.draw_set_transform(Vector2(1253,531),0,Vector2(1.,.12))
	back.draw_circle(Vector2.ZERO,146,Color("20110e6b"),true,-1,true)
	back.draw_set_transform(Vector2.ZERO)
	back.board(Rect2(40,98,917,539))
	back.board(Rect2(12,707,1576,188))

func filter_by(index):
	if index<0 or index>=FILTERS.size():return
	category=index
	var role=FILTERS[index][0]
	catalog=[]
	for id in Rules.UNITS.size():
		if role=="" or Rules.UNITS[id].role==role:catalog.append(id)
	cancel()
	scroll_to(0.)

func tabs():
	ui.draw_line(Vector2(233,168),Vector2(233,589),COAL,5,true)
	ui.draw_line(Vector2(234,168),Vector2(234,589),BRONZE,1.5,true)
	for i in FILTERS.size():
		var option=FILTERS[i]
		var selected=category==i
		var r=Rect2(73,173+87*i,145,69)
		if selected:r.size.x+=7
		ui.boxes["filter_%d"%i]=r
		var hot=not ui.game.settings_open and not ui.presets_open and r.has_point(ui.mouse)
		ui.plate(r,OCEAN if selected else TIMBER,12.,4.,hot)
		if selected:
			ui.trace(r.grow(-4),10.,Color("92f1d2"),2.)
			var p=r.end-Vector2(17,34)
			ui.draw_colored_polygon([p+Vector2(-4,-8),p+Vector2(4,0),p+Vector2(-4,8)],ui.PEARL)
		ui.art(option[1],Rect2(r.position+Vector2(13,13),Vector2(42,42)))
		var title=Rules.Units.ROLES.get(option[0],"全部")
		ui.label(166,r.position.y+44,title,21 if title.length()>2 else 25,ui.LIGHT if selected or hot else PEARL,true,true,3)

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

# Touch also defers taps on short lists so holding can inspect a card.
func consume(event):
	if limit()<=0 and not tracking and ui.game.touch.pointer<0:return false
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
		if not dragging and not ui.game.touch.holding() and id>=0 and id==unit_at(origin):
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
	on_thumb=limit()>0 and origin.x>=VIEW.end.x-18.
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
		var motion=ui.game.transition
		r.position.y+=roundf(38.*motion.settle(motion.delay_at(VIEW.position.x+r.get_center().x)*.76,.255))
		var x=r.position.x
		var y=r.position.y
		portrait_frame(r,ui.preview==k,k,121)
		var hot=r.has_point(ui.mouse-VIEW.position) and not (tracking or ui.presets_open or ui.game.settings_open or ui.lineup_drag.dragging)
		if hot or k==ui.preview:
			focus_portrait(Rect2(x+8,y+8,r.size.x-16,113),k,ui.camp.age,1. if hot else .46)
		if hot and k!=ui.preview:trace(r.grow(-2),12,PEARL,2.)
		if k in ui.game.tower.roster:check_mark(Vector2(x+129,y+18))
		label(x+74,y+151,Rules.UNITS[k].name,23,SEPIA,true)
		icon(0,x+39,y+157,28)
		label(x+88,y+180,str(Rules.UNITS[k].cost),22,SEPIA,true)
	if limit()>0:
		var track=Rect2(VIEW.size.x-12,0,9,VIEW.size.y)
		cut(track,4,COAL,WELL)
		var y=(track.size.y-thumb_height())*offset/limit()
		cut(Rect2(track.position.x+1,y,7,thumb_height()),3,COPPER,LEATHER)
