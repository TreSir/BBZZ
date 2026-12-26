extends "res://scripts/skin.gd"

const Rules=preload("res://scripts/battle.gd")
var atlas=preload("res://scripts/ui_atlas.gd").new()
const Characters=preload("res://scripts/character_catalog.gd")
const LIGHT=Color("fff5df")
var font=SystemFont.new()
var bold=SystemFont.new()

func _init():
	font.font_names=["Microsoft YaHei","SimHei","Noto Sans CJK SC"]
	bold.font_names=font.font_names
	bold.font_weight=800

func label(x,y,msg,size=20,col=LIGHT,center=false,heavy=true,stroke=0):
	var f=bold if heavy else font
	var pos=Vector2(x,y)
	if center:pos.x-=roundf(f.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2)
	if stroke:draw_string_outline(f,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke,Color("24151b"))
	draw_string(f,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func art(key:String,r:Rect2,tint=Color.WHITE):
	draw_texture_rect(atlas.textures[key],r,false,tint)

func icon(i,x,y,n,mod=Color.WHITE):
	var key=["coin","income","helmet","blue","horn","red"][i]
	art(key,Rect2(x,y,n,n),mod)

func portrait_texture(id):
	return Characters.SETS[id].portrait

func portrait_region(id):
	return Rect2(Vector2.ZERO,portrait_texture(id).get_size())

func portrait_frame(r:Rect2,hot:bool,unit:int,window_height=0):
	var large=r.size.x>120
	var pad=8. if large else 5.
	var radius=14. if large else 10.
	cut(Rect2(r.position+Vector2(0,3),r.size).grow(1),radius,COAL,COAL)
	cut(r,radius,Color("be8956"),Color("774828"))
	cut(r.grow(-2),radius-2,Color("4c2f20"),Color("95613b"))
	cut(r.grow(-4),radius-3,WELL,COAL)
	if hot:trace(r.grow(-1),radius,AQUA,3.)
	var well=r.grow(-pad)
	if unit<0:
		for d in [Vector2(10,0),Vector2(0,10)]:draw_line(well.get_center()-d,well.get_center()+d,Color("8b7056"),4.,true)
		return
	if window_height:
		well.end.y=r.position.y+window_height
		var tag=Rect2(well.position.x,well.end.y+1,well.size.x,r.end.y-pad-well.end.y-1)
		sheet(tag,6.)
	var poly=corners(well,radius*.59)
	var uv=PackedVector2Array()
	var source=portrait_texture(unit)
	var ratio=minf(source.get_width()/well.size.x,source.get_height()/well.size.y)
	for point in poly:
		uv.append((source.get_size()*.5+(point-well.get_center())*ratio)/source.get_size())
	draw_colored_polygon(poly,Color.WHITE,uv,source)
	trace(well,radius*.59,Color("26150f"),2.)

func check_mark(p:Vector2):
	draw_circle(p+Vector2.DOWN,18,COAL,true,-1,true)
	draw_circle(p,16,Color("19833e"),true,-1,true)
	draw_arc(p,15,0,TAU,38,Color("94de62"),2,true)
	draw_polyline([p+Vector2(-8,-1),p+Vector2(-2,6),p+Vector2(9,-7)],Color("fffdd1"),4.5,true)
