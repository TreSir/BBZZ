extends "res://scripts/unit_art.gd"
# Render the wooden trim and portraits once at double resolution. The active
# hover, input areas, prices, timer, bars and overlays remain on the live HUD.
const TOP=Rect2(0,0,1232,116)
const BOTTOM=Rect2(0,710,1600,200)
const PAD=Vector2(4,3)
const CARD=Vector2(90,144)
const CARDS_Y=324.

static func create(parent):
	var viewport=SubViewport.new()
	viewport.transparent_bg=true
	viewport.disable_3d=true
	viewport.size=Vector2i(maxi(3200,(Rules.UNITS.size()+1)*int(CARD.x)*2),936)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	var panel=new()
	panel.scale=Vector2(2,2)
	panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	viewport.add_child(panel)
	parent.add_child(viewport)
	return viewport.get_texture()

static func stamp(canvas,texture,rect,source):
	canvas.draw_texture_rect_region(texture,rect,Rect2(source*2.,rect.size*2.))

static func card_position(id):
	return Vector2((id+1)*CARD.x,CARDS_Y)

func _draw():
	plate(Rect2(10,42,175,62),TIMBER,14.)
	art("clock",Rect2(33,69,26,26))
	plaque(Rect2(7,4,307,56))
	plate(Rect2(375,6,850,68),LEATHER,18.)
	sheet(Rect2(382,13,836,54),12.)

	plate(Rect2(721,0,158,96),TIMBER,17.)
	draw_set_transform(Vector2(0.,120.)-BOTTOM.position)
	board(Rect2(3,715,1594,184))
	for x in [243,1150,1292]:
		draw_line(Vector2(x,733),Vector2(x,880),COAL,4.)
		draw_line(Vector2(x+2,733),Vector2(x+2,880),Color("8c603f"),1.5)
		for y in [725,890]:tack(Vector2(x,y),4.)
	for id in range(-1,Rules.UNITS.size()):
		draw_set_transform(card_position(id)+PAD)
		portrait_frame(Rect2(0,0,82,133),false,id,76)
		if id>=0:icon(0,11,102,24)
