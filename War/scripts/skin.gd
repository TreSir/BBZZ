extends Node2D

# Faceted frames are drawn at their final size so corners and bevels don't stretch.
const COAL=Color("1b1215")
const BRONZE=Color("905737")
const TIMBER=Color("42282a")
const LEATHER=Color("744332")
const OCEAN=Color("176365")
const STEEL=Color("344866")
const AMBER=Color("e99528")
const PEARL=Color("fff0c8")
const AQUA=Color("51eacb")

func corners(r:Rect2,d:float)->PackedVector2Array:
	var a=r.position
	var b=r.end
	return PackedVector2Array([Vector2(a.x+d,a.y),Vector2(b.x-d,a.y),
		Vector2(b.x,a.y+d),Vector2(b.x,b.y-d),Vector2(b.x-d,b.y),
		Vector2(a.x+d,b.y),Vector2(a.x,b.y-d),Vector2(a.x,a.y+d)])

func cut(r:Rect2,bevel:float,top:Color,base:Color):
	var d=minf(bevel,minf(r.size.x,r.size.y)*.49)
	if d<=0:
		draw_rect(r,top)
		return
	var ring=corners(r,d)
	var t=top.lerp(base,d/r.size.y)
	var u=base.lerp(top,d/r.size.y)
	draw_polygon(ring,[top,top,t,u,base,base,u,t])

func plate(r:Rect2,paint:Color,corner=11.,lift=4.,hot=false):
	var color=paint.lightened(.13) if hot else paint
	var rim=color.lightened(.38)
	if paint==AMBER:rim=Color("ffe994")
	cut(Rect2(r.position+Vector2(0,lift),r.size).grow(2),corner+1,COAL,COAL)
	cut(r.grow(2),corner+1,COAL,COAL)
	cut(Rect2(r.position,r.size+Vector2(0,lift)),corner,rim,color.darkened(.52))
	cut(r.grow(-1),corner-1,rim,color.darkened(.34))
	cut(r.grow(-3),maxf(1.,corner-2),color.lightened(.17),color.darkened(.12))
	draw_line(r.position+Vector2(corner,1),Vector2(r.end.x-corner,r.position.y+1),Color(PEARL,.36),1.5,true)

func jewel(p:Vector2,n:float,tint:Color):
	var a=p-Vector2(0,n)
	var b=p+Vector2(n*.83,0)
	var c=p+Vector2(0,n)
	var d=p-Vector2(n*.83,0)
	draw_polyline([a,b,c,d,a],COAL,4.,true)
	draw_colored_polygon([a,b,p],tint)
	draw_colored_polygon([a,p,d],tint.lightened(.61))
	draw_colored_polygon([c,d,p],tint.darkened(.2))
	draw_colored_polygon([c,p,b],tint.darkened(.5))
	draw_polyline([d,a,b],Color(PEARL,.63),1.2,true)

func board(r:Rect2,wood=TIMBER):
	cut(Rect2(r.position+Vector2(0,9),r.size).grow(4),19,Color("150d1399"),Color("150d13bb"))
	cut(r.grow(3),19,COAL,COAL)
	cut(r,17,BRONZE.lightened(.17),Color("513131"))
	cut(r.grow(-4),14,Color("24161b"),Color("251618"))
	cut(r.grow(-7),12,wood.lightened(.05),wood.darkened(.22))
	for x in [r.position.x+16,r.end.x-16]:
		for y in [r.position.y+16,r.end.y-16]:
			draw_circle(Vector2(x,y),4,COAL,true,-1,true)
			draw_circle(Vector2(x,y-1),2.5,Color("c89154"),true,-1,true)

func crest(p:Vector2,w:float,h:float):
	var r=Rect2(p-Vector2(w,h)*.5,Vector2(w,h))
	for d in [-1,1]:
		var a=p+Vector2(w*.45*d,6)
		var rim=PackedVector2Array([a+Vector2(-9*d,-17),a+Vector2(53*d,-17),a+Vector2(39*d,0),a+Vector2(53*d,19),a+Vector2(0,19)])
		draw_colored_polygon(rim,Color("153d41"))
		draw_polyline([rim[0],rim[1],rim[2],rim[3],rim[4]],COAL,3,true)
	plate(r,OCEAN,h*.44,5.)
	for d in [-1,1]:jewel(p+Vector2(d*(w*.5-h*.53),0),8.,AMBER.lightened(.29))

func round_key(p:Vector2,r:float,col:Color,hot=false):
	var fill=col.lightened(.1) if hot else col
	draw_circle(p+Vector2(0,3),r+2,COAL,true,-1,true)
	draw_circle(p,r+1,COAL,true,-1,true)
	draw_circle(p,r,fill.lightened(.26),true,-1,true)
	draw_circle(p,r-3,fill.darkened(.54),true,-1,true)
	draw_circle(p+Vector2(0,1),r-5,fill,true,-1,true)
	draw_arc(p,r-1,PI*1.09,PI*1.79,18,Color(PEARL,.72),2,true)

func action_face(r:Rect2,hot=false):
	plate(r,AMBER,minf(21.,r.size.y*.4),5.,hot)
	var x=minf(25.,r.size.y*.46)
	var a=r.position+Vector2(x,5)
	var b=Vector2(r.end.x-x,a.y)
	draw_polygon([a,b,b+Vector2(6,10),a+Vector2(-6,10)],[Color("fff7b85c"),Color("fff7b83a"),Color("fff1b300"),Color("fff1b300")])
