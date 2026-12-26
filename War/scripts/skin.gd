extends Node2D

# Shared walnut, parchment and stamped leather finish, in 1600 x 900 canvas units.
const COAL=Color("22140e")
const BRONZE=Color("a66b40")
const TIMBER=Color("543622")
const LEATHER=Color("77452a")
const OCEAN=Color("317c72")
const STEEL=Color("704b31")
const AMBER=Color("f0b33c")
const PEARL=Color("fff0c8")
const AQUA=Color("51eacb")
const PAPER=Color("ead9b2")
const SEPIA=Color("332116")
const WELL=Color("2d231f")
const CLAY=Color("bf4036")
const COPPER=Color("ca945f")
var outlines={}
static var fibres:ImageTexture
static var timber_grain:ImageTexture

# Small shared grain samples. Warping across the grain keeps each plank uneven.
func finish(r:Rect2,d:float,wood:bool):
	if not fibres:
		var paper=Image.create(384,160,false,Image.FORMAT_RGBA8)
		var log_face=Image.create(384,160,false,Image.FORMAT_RGBA8)
		var noise=FastNoiseLite.new()
		noise.seed=491
		noise.frequency=.046
		var rng=RandomNumberGenerator.new()
		rng.seed=958
		for y in 160:
			for x in 384:
				var fleck=rng.randf()-.5
				var cloud=noise.get_noise_2d(x,y)
				var vein=y+9.*noise.get_noise_2d(x*.21,y*.6)+sin(.055*x)
				var ink=sin(vein*.97)+sin(vein*2.7)*.35+fleck
				paper.set_pixel(x,y,Color(.54,.26,.04,clampf(.038+cloud*.14+fleck*.11,0.,.21)))
				log_face.set_pixel(x,y,Color(.18,.045,.015,ink*.115) if ink>0 else Color(.98,.62,.32,-ink*.077))
		paper.generate_mipmaps()
		log_face.generate_mipmaps()
		fibres=ImageTexture.create_from_image(paper)
		timber_grain=ImageTexture.create_from_image(log_face)
	var ring=corners(r,d)
	var uv=PackedVector2Array()
	var span=Vector2(minf(r.size.x,384.),minf(160.,r.size.y*1.25))
	var start=(Vector2(384,160)-span)*Vector2(fmod(r.size.y*.027,1.),fmod(r.size.x*.031,1.))
	for v in ring:uv.append((start+(v-r.position)/r.size*span)/Vector2(384,160))
	draw_colored_polygon(ring,Color.WHITE,uv,timber_grain if wood else fibres)

func corners(r:Rect2,d:float)->PackedVector2Array:
	var radius=clampf(d,0.,minf(r.size.x,r.size.y)*.495)
	var key=Vector3(r.size.x,r.size.y,radius)
	if not outlines.has(key):
		var pts=PackedVector2Array()
		var half=r.size*.5
		var span=half-Vector2.ONE*radius
		var n=5 if radius>7 else 3
		for i in 4:
			var center=half+span*[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)][i]
			for j in n+1:
				pts.append(center+Vector2.from_angle(PI+.5*PI*(i+float(j)/n))*radius)
		if outlines.size()>400:outlines.clear()
		outlines[key]=pts
	return Transform2D(0.,r.position)*outlines[key]

func cut(r:Rect2,d:float,top:Color,base:Color):
	if not r.has_area():return
	var ring=corners(r,d)
	if top==base:
		draw_colored_polygon(ring,top)
		return
	var colors=PackedColorArray()
	for pt in ring:colors.append(top.lerp(base,(pt.y-r.position.y)/r.size.y))
	draw_polygon(ring,colors)

func trace(r:Rect2,d:float,c:Color,w:=1.5):
	var poly=corners(r,d)
	poly.append(poly[0])
	draw_polyline(poly,c,w,true)

func tack(p:Vector2,s:=4.):
	draw_circle(p+Vector2.DOWN,s+1.5,COAL,true,-1,true)
	draw_circle(p,s,Color("834528"),true,-1,true)
	draw_circle(p-Vector2(0,1),s*.84,COPPER,true,-1,true)
	draw_circle(p-Vector2.ONE*s*.32,s*.36,PEARL,true,-1,true)

func grain(r:Rect2):
	if r.size.x<55 or r.size.y<18:return
	var width=r.size.x
	for i in mini(12,2+int(width/60)):
		var start=r.position+Vector2(width*fmod(.13+.371*i,.79),r.size.y*(.14+.7*fmod(.41*i,.99)))
		var slope=2. if i%2 else -2.
		var step=minf(96.,width*.19)
		var pts=PackedVector2Array([start,start+Vector2(step*.32,slope),start+Vector2(step*.76,slope*.55),start+Vector2(step,0)])
		draw_polyline(pts,Color("ffcb801a") if i%3==0 else Color("2a100e30"),1.8,true)

func plate(r:Rect2,paint:Color,corner=11.,lift=4.,hot=false):
	var col=paint.lightened(.105) if hot else paint
	cut(Rect2(r.position+Vector2(0,lift+2),r.size).grow(2),corner+2,Color("1c0b087a"),Color("1c0b08bc"))
	cut(Rect2(r.position,r.size+Vector2(0,lift)).grow(1),corner+2,COAL,COAL)
	cut(Rect2(r.position,r.size+Vector2(0,lift)),corner,col.darkened(.25),col.darkened(.57))
	cut(r,corner,col.lightened(.46),col.darkened(.28))
	cut(r.grow(-2),corner-2,col.lightened(.16),col.darkened(.20))
	cut(r.grow(-5),maxf(2,corner-5),col.lightened(.055),col.darkened(.09))
	trace(r.grow(1),corner+1,COAL,2.)
	if paint in [LEATHER,STEEL,TIMBER]:
		finish(r.grow(-4),corner-4,true)
		grain(r.grow(-6))
	var x=corner+3
	draw_line(r.position+Vector2(x,2),Vector2(r.end.x-x,r.position.y+2),Color(PEARL,.37),1.5,true)

func sheet(r:Rect2,d:=10.,hot:=false):
	cut(r.grow(2),d+2,COAL,COAL)
	cut(r,d,Color("fff1c6"),Color("ad7647"))
	cut(r.grow(-2),d-1,Color("fff0c9") if hot else Color("f6e6bf"),Color("ecd6a7") if hot else Color("dec297"))
	finish(r.grow(-2),d-1,false)
	trace(r.grow(-3),d-2,Color("a268393c"),1.)
	for side in [0,1]:
		var p=Vector2(r.end.x-2 if side else r.position.x+2,r.position.y+r.size.y*(.61 if side else .38))
		var dx=-1 if side else 1
		draw_colored_polygon([p+Vector2(0,-2),p+Vector2(dx*6,0),p+Vector2(0,1)],Color("9f603b80"))
		draw_line(p+Vector2(0,2),p+Vector2(dx*6,0),Color("ffeec8"),1,true)

func plaque(r:Rect2):
	plate(r,LEATHER,16.,4.)
	sheet(r.grow(-7),10.)
	for x in [r.position.x+18,r.end.x-18]:tack(Vector2(x,r.get_center().y),3.)

func recess(r:Rect2,d:=10.):
	cut(r.grow(2),d+1,Color("28140d"),Color("c18653"))
	cut(r,d,COAL,Color("483127"))
	cut(r.grow(-3),d-2,Color("241b18"),Color("372923"))

func board(r:Rect2,wood=TIMBER):
	plate(r,LEATHER,24.,6.)
	cut(r.grow(-6),19,Color("97613d"),wood)
	finish(r.grow(-7),18,true)
	for y in [r.position.y+8,r.end.y-19]:grain(Rect2(r.position.x+22,y,r.size.x-44,18))
	recess(r.grow(-17),12.)
	for x in [r.position.x+15,r.end.x-15]:
		for y in [r.position.y+15,r.end.y-15]:
			var p=Vector2(x,y)
			var a=1 if x<r.get_center().x else -1
			var b=1 if y<r.get_center().y else -1
			var brace=PackedVector2Array()
			for v in [Vector2(-12,-3),Vector2(-3,-12),Vector2(30,-12),Vector2(37,-7),Vector2(30,0),Vector2(12,0),Vector2(0,12),Vector2(0,30),Vector2(-7,37),Vector2(-12,30)]:
				brace.append(p+v*Vector2(a,b))
			draw_colored_polygon(brace,Color("985c33"))
			draw_polyline(brace+PackedVector2Array([brace[0]]),COAL,2,true)
			draw_polyline(brace.slice(0,4),Color("f1b875"),2,true)
			tack(p,5.)

func jewel(p:Vector2,n:float,tint:Color):
	var pts=[p-Vector2(0,n),p+Vector2(n*.8,0),p+Vector2(0,n),p-Vector2(n*.8,0)]
	for i in 4:draw_colored_polygon([pts[i],pts[(i+1)%4],p],[tint,tint.darkened(.45),tint.darkened(.24),tint.lightened(.55)][i])
	draw_polyline(pts+[pts[0]],COAL,1.8,true)

func crest(p:Vector2,w:float,h:float):
	for d in [-1,1]:
		var a=p+Vector2(w*.43*d,8)
		var rim=PackedVector2Array([a+Vector2(-9*d,-17),a+Vector2(60*d,-17),a+Vector2(45*d,2),a+Vector2(60*d,24),a+Vector2(0,24)])
		draw_colored_polygon(rim,Color("803f27"))
		draw_polyline(rim,COAL,3,true)
	plate(Rect2(p-Vector2(w,h)*.5,Vector2(w,h)),LEATHER,16.,5.)
	for d in [-1,1]:tack(p+Vector2(d*(w*.5-19),0))

func round_key(p:Vector2,r:float,col:Color,hot=false):
	var fill=col.lightened(.13) if hot else col
	draw_circle(p+Vector2(0,3),r+2,COAL,true,-1,true)
	draw_circle(p,r+2,COAL,true,-1,true)
	draw_circle(p,r,BRONZE,true,-1,true)
	draw_circle(p,r-3,Color("3c2115"),true,-1,true)
	draw_circle(p-Vector2(0,1),r-5,fill,true,-1,true)
	draw_arc(p,r-1,PI*1.04,PI*1.84,22,Color("f0bc7e"),2,true)
	draw_arc(p,r-6,PI*1.14,PI*1.69,20,Color(PEARL,.34),2,true)

func action_face(r:Rect2,hot=false):
	plate(r,CLAY,minf(22.,r.size.y*.31),6.,hot)
	trace(r.grow(-6),minf(16.,r.size.y*.23),Color("fa9c6c"),1.6)
	var sheen=Rect2(r.position+Vector2(10,8),Vector2(r.size.x-20,r.size.y*.33))
	cut(sheen,10.,Color("ff946659"),Color("ff81540a"))
	draw_line(r.position+Vector2(26,7),r.position+Vector2(r.size.x*.4,7),Color("ffcb9b"),2.,true)
	if r.size.x>205:
		for side in [-1,1]:
			var p=r.get_center()+Vector2(side*(r.size.x*.5-22),0)
			jewel(p,6.,Color("ec976c"))

func paw(p:Vector2,s:float,col:Color):
	draw_circle(p+Vector2(0,s*.29),s*.42,col,true,-1,true)
	for i in 4:
		var a=Vector2.from_angle(-2.52+i*.63)
		draw_circle(p+Vector2(a.x*.92,a.y*1.13+.25)*s,s*.205,col,true,-1,true)
