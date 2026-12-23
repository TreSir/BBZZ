extends "res://scripts/skin.gd"

const Rules=preload("res://scripts/battle.gd")
var atlas=preload("res://scripts/ui_atlas.gd").new()
const HUNT=preload("res://art/ui/hunt.png")
const FACES=preload("res://art/ui/faces.png")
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
	if key=="skill_10":
		var pts=PackedVector2Array()
		var uv=PackedVector2Array()
		for j in 48:
			var d=Vector2.from_angle(j*TAU/48.)
			pts.append(r.get_center()+d*r.size*.48)
			uv.append((Vector2(1811,357)+d*348.)/HUNT.get_size())
		draw_colored_polygon(pts,tint,uv,HUNT)
	elif atlas.PATCHES.has(key):atlas.patch(self,key,r,tint)
	else:draw_texture_rect(atlas.textures[key],r,false,tint)

func icon(i,x,y,n,mod=Color.WHITE):
	var key=["coin","income","helmet","blue","horn","red"][i]
	art(key,Rect2(x,y,n,n),mod)

func portrait_region(id):
	if id==2:return Rect2(731,6,712,712)
	if id==10:return Rect2(8,6,708,712)
	var cell=FACES.get_size()/Vector2(5,2)
	return Rect2(Vector2(id%5,floori(id/5.))*cell,cell).grow(-4.)

func portrait_frame(r:Rect2,hot:bool,unit:int,window_height=0):
	var large=r.size.x>120
	var bevel=14. if large else 10.
	var rim=5. if large else 4.
	var inset=10. if large else 7.
	var shadow=Rect2(r.position+Vector2(0,2),r.size)
	cut(shadow.grow(2),bevel+1,Color("0a0c19"),Color("090a16"))
	if hot:
		cut(r.grow(6),bevel+4,Color("00ebff45"),Color("0cf2ff66"))
		cut(r.grow(3),bevel+2,Color("8fffff"),Color("00c6ff"))
	cut(r.grow(1),bevel+1,Color("131b2a"),Color("080d1a"))
	var light=Color("b3ffff" if hot else "b7d1ec")
	var metal=Color("16b7d4" if hot else "536987")
	var shade=Color("0d657d" if hot else "253450")
	cut(r,bevel,light,shade)
	var outer=corners(r.grow(-1),bevel-.5)
	var inner=corners(r.grow(-rim),bevel-rim*.55)
	var facets=[light.lerp(metal,.45),metal,metal.darkened(.24),shade.darkened(.26),
		shade,metal.darkened(.22),metal,metal.lerp(light,.4)]
	for j in 8:
		var next=(j+1)%8
		draw_colored_polygon([outer[j],outer[next],inner[next],inner[j]],facets[j])
	cut(r.grow(-rim),bevel-rim*.55,Color("090e1d"),Color("111d31"))
	var well=r.grow(-inset)
	if unit<0:
		cut(well.grow(2),bevel*.6,Color("14172b"),Color("293450"))
		var p=r.get_center()
		for d in [Vector2(11,0),Vector2(0,11)]:
			draw_line(p-d,p+d,Color("818ba5"),5,true)
		return
	if window_height:
		var base=r.grow(-rim-1)
		cut(base,bevel*.58,Color("101c32"),Color("194c5c"))
		well.end.y=r.position.y+window_height
		var strip=Rect2(base.position.x,well.end.y+3,base.size.x,base.end.y-well.end.y-3)
		cut(strip,bevel*.48,Color("226477"),Color("123747"))
		draw_line(Vector2(well.position.x+4,strip.position.y),Vector2(well.end.x-4,strip.position.y),Color("598394"),1.)
	# A dark inner lip and a light lower edge make the portrait sit behind the bevel.
	var radius=bevel*.55
	cut(well.grow(2),radius+1,Color("050918"),Color("0b1726"))
	var poly=corners(well,radius)
	var uv=PackedVector2Array()
	var source=HUNT if unit in [2,10] else FACES
	var region=portrait_region(unit)
	var ratio=minf(region.size.x/well.size.x,region.size.y/well.size.y)
	for point in poly:
		uv.append((region.get_center()+(point-well.get_center())*ratio)/source.get_size())
	draw_colored_polygon(poly,Color.WHITE,uv,source)
	draw_polyline([poly[6],poly[7],poly[0],poly[1],poly[2]],Color("070c2177"),3. if large else 2.,true)
	draw_polyline([poly[3],poly[4],poly[5],poly[6]],Color("afdaff66"),1.,true)
