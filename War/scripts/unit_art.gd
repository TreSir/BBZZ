extends "res://scripts/skin.gd"

const Rules=preload("res://scripts/battle.gd")
var atlas=preload("res://scripts/ui_atlas.gd").new()
const Characters=preload("res://scripts/character_catalog.gd")
const DIM=Color("e7cda9")
const LIGHT=Color("fff5df")
var font=SystemFont.new()
var bold=SystemFont.new()

func _init():
	font.font_names=["Microsoft YaHei","SimHei","Noto Sans CJK SC","Noto Sans CJK","Noto Sans SC"]
	bold.font_names=font.font_names
	bold.font_weight=800

func label(x,y,msg,size=20,col=LIGHT,center=false,heavy=true,stroke=0):
	var f=bold if heavy else font
	var pos=Vector2(x,y)
	if center:pos.x-=roundf(f.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2)
	if stroke:draw_string_outline(f,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke,Color("24151b"))
	draw_string(f,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func art(key:String,r:Rect2,tint=Color.WHITE):
	if key in ["skill_13","skill_14","skill_15"]:
		var id=key.to_int()
		var p=r.get_center()
		var radius=minf(r.size.x,r.size.y)*.49
		var hue=accent(id)
		draw_circle(p+Vector2(0,2),radius,COAL)
		draw_circle(p,radius,Color("402419"))
		draw_circle(p,radius*.945,Color("b3773e"))
		draw_arc(p,radius*.915,PI,TAU,32,Color("ffe5a2"),2.,true)
		draw_circle(p,radius*.843,Color("271a1d"))
		draw_circle(p,radius*.79,hue.darkened(.75))
		var points=PackedVector2Array()
		var uv=PackedVector2Array()
		for i in 48:
			var d=Vector2.from_angle(i*TAU/48.)
			points.append(p+d*radius*.785)
			uv.append(Vector2(.5,.5)+d*.47)
		draw_colored_polygon(points,tint,uv,atlas.textures[key])
		return
	draw_texture_rect(atlas.textures[key],r,false,tint)

func icon(i,x,y,n,mod=Color.WHITE):
	var key=["coin","income","helmet","blue","horn","red"][i]
	art(key,Rect2(x,y,n,n),mod)

func portrait_texture(id):
	return Characters.SETS[id].portrait

func portrait_region(id):
	return Rect2(Vector2.ZERO,portrait_texture(id).get_size())

func portrait_back(shape,well,unit):
	if unit<13:return
	var base=Color(["27598b","64532d","175269"][unit-13])
	var colors=PackedColorArray()
	for p in shape:
		colors.append(base.lerp(accent(unit),.45*(p.y-well.position.y)/well.size.y))
	draw_polygon(shape,colors)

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
	portrait_back(poly,well,unit)
	var center=Vector2(.5,.58) if unit==15 else Vector2(.5,.5)
	if unit==15:ratio*=.84
	for point in poly:
		uv.append(center+(point-well.get_center())*ratio/source.get_size())
	draw_colored_polygon(poly,Color.WHITE,uv,source)
	trace(well,radius*.59,Color("26150f"),2.)

# Use the same colour language for the library, deployment and skill stage.
const ACCENTS=["ffbc41","ff644a","cb91ff","80e6ff","ffb65f","61cffb","9bffc0","c780ff","98f896","76d9ff","ff8168","ff8e39","58efbd","80e4ff","a6ed65","4feaff"]
func accent(id:int):
	return Color(ACCENTS[id%ACCENTS.size()])

func focus_portrait(well:Rect2,unit:int,t:float,focus:float):
	if focus<.015:return
	var shape=corners(well,5.)
	var source=portrait_texture(unit)
	var uv=PackedVector2Array()
	var zoom=1.+focus*(.085+.023*sin(t*3.3+unit))
	var ratio=minf(source.get_width()/well.size.x,source.get_height()/well.size.y)/zoom
	var shift=Vector2(.014*sin(t*2.4),.013*cos(t*3.3+unit))*focus
	portrait_back(shape,well,unit)
	if unit==15:
		ratio*=.84
		shift.y+=.08
	for at in shape:uv.append(Vector2(.5,.5)+shift+(at-well.get_center())*ratio/source.get_size())
	draw_colored_polygon(shape,Color.WHITE,uv,source)
	var hue=accent(unit)
	var sz=well.size
	for j in 6:
		var life=fposmod(t*(.55+.08*(j%3))+j*.611,1.)
		var a=sin(life*PI)*focus
		var x=.5+(1 if j%2 else -1)*(.36+.041*sin(j+life*5.))
		var p=well.position+sz*Vector2(x,.905-.79*life)
		var u=sz.x*.054*a
		if u<.32:continue
		var v=Vector2.from_angle(j+life*2.)*u
		var col=Color(hue,a)
		match unit:
			11:
				for j2 in 4:
					var spark=v.rotated(j2*PI*.5)
					draw_line(p+spark*.4,p+spark*1.6,Color(AMBER,a),1.4,true)
			12:draw_arc(p,u*1.55,0.,TAU,12,col,1.35,true)
			1,7,10:
				var d=Vector2(u*.65,-u*1.65)
				draw_line(p-d,p+d,col,2.2,true)
				draw_line(p,p+d,Color(PEARL,a),1.,true)
			6,8:
				draw_colored_polygon([p-v,p+v.orthogonal()*.55,p+v,p-v.orthogonal()*.25],col)
			3,5,9:
				for k in 3:
					var axis=v.rotated(k*PI/3.)
					draw_line(p-axis,p+axis,Color(hue.lightened(.45),a),1.2,true)
			_:
				draw_circle(p,u*1.28,Color(hue,.25*a),true,-1,true)
				draw_line(p-Vector2(u,0),p+Vector2(u,0),col,1.6,true)
				draw_line(p-Vector2(0,u*1.54),p+Vector2(0,u*1.54),Color(LIGHT,a),1.4,true)
	trace(well,5.,Color(hue,focus*.74),1.65)

func check_mark(p:Vector2):
	draw_circle(p+Vector2.DOWN,18,COAL,true,-1,true)
	draw_circle(p,16,Color("19833e"),true,-1,true)
	draw_arc(p,15,0,TAU,38,Color("94de62"),2,true)
	draw_polyline([p+Vector2(-8,-1),p+Vector2(-2,6),p+Vector2(9,-7)],Color("fffdd1"),4.5,true)

func padlock(p:Vector2,col:Color):
	draw_arc(p-Vector2(0,3),8,PI,TAU,18,col,4,true)
	cut(Rect2(p-Vector2(12,4),Vector2(24,17)),4.,col,col.darkened(.13))
	draw_circle(p+Vector2(0,3),3,COAL,true,-1,true)
	draw_line(p+Vector2(0,3),p+Vector2(0,9),COAL,3,true)
