extends Node2D
# Ground coordinates stay fixed under camera panning. One texel covers 8 x 8 world pixels.
# Upper half: compression, signed lateral bend, impulse. Lower half: slower tread recovery.
enum { BODY, TRACK, PULSE, HOVER }
const Rules=preload("res://scripts/battle.gd")
const CELL=8
const TOP=399
const DEPTH=360
const COLS=int(Rules.WORLD/CELL)
const ROWS=int(DEPTH/CELL)
const MAX_LEAVES=168
const MAX_WAVES=12
const GREENS=[Color("6ed63d"),Color("daff39"),Color("ffe954"),Color("87d436")]
var field=Image.create(COLS,ROWS*2,false,Image.FORMAT_RGBA8)
var fade=Image.create(COLS,ROWS*2,false,Image.FORMAT_RGBA8)
var brushes={}
var stamp:ImageTexture
var strides={}
var waves:Array[Vector4]=[]
var origins=PackedVector4Array()
var flights=PackedVector4Array()
var cursor=0
var now=0.
var rng=RandomNumberGenerator.new()

func _init():
	# Draw the few airborne clippings above feet but beneath bars and hit feedback.
	z_index=1580
	fade.fill(Color(0.,.5,0.,.24))
	fade.fill_rect(Rect2i(0,ROWS,COLS,ROWS),Color(0.,.5,0.,.085))
	origins.resize(MAX_LEAVES)
	flights.resize(MAX_LEAVES)
	reset()

func reset():
	rng.seed=7753
	now=0.
	cursor=0
	strides.clear()
	waves.clear()
	origins.fill(Vector4.ZERO)
	field.fill(Color(0.,.5,0.))
	if stamp:stamp.update(field)
	else:stamp=ImageTexture.create_from_image(field)
	queue_redraw()

func advance(b,clock):
	now=clock
	queue_redraw()
	if b.ticks%2:return
	# Let the engine composite cached brushes instead of looping over pixels per unit.
	field.blend_rect(fade,Rect2i(Vector2i.ZERO,fade.get_size()),Vector2i.ZERO)
	for line in b.team:
		for s:Rules.Soldier in line:
			if not s.dead and s.type==2:brush(s)
	for line in b.team:
		for s:Rules.Soldier in line:
			if not s.dead and not s.summoned and s.type!=2:brush(s)
	for i in range(waves.size()-1,-1,-1):
		var w=waves[i]
		var t=clampf((now-w.z)/.29,0.,1.)
		paint(Vector2(w.x,w.y),w.w*(.3+.7*t),PULSE)
		if t>=1.:waves.remove_at(i)
	stamp.update(field)

func brush(s:Rules.Soldier):
	var pos=Vector2(s.x,s.y)
	if s.type==2:
		# A hovering staff parts the tips as it orbits, without touching the soil.
		var angle=s.age*TAU/4.8+s.id*2.4
		paint(pos+Vector2(s.dir*28*cos(angle),6*sin(angle)),34.,HOVER,roundi(sin(angle)))
		return
	var size=clampf(Rules.UNITS[s.type].size/85.,.68,1.75)
	if s.evo:size*=1.2
	var stride=clampf(28.*size,19.,39.)
	var n=floori(s.step/(stride*.057))
	var side=1. if n%2 else -1.
	var walking=s.walk and s.stun<=0.
	var push=s.dir if walking else 0
	var foot=pos+Vector2(-4*s.dir,side*4*size) if walking else pos
	paint(foot,34.*size,BODY,push)
	if not walking or strides.get(s.id,-1)==n:return
	strides[s.id]=n
	# Longer-lived alternating hoof/paw contacts break up the continuous track.
	paint(foot,27.*size,TRACK)
	var count=3 if size>1.3 else (1 if size<.8 else 2)
	scatter(foot-Vector2(s.dir*29*size,0),-s.dir,size,count)

func paint(pos:Vector2,radius:float,mode:int,dir:int=0):
	var key=Vector3i(roundi(radius*2./CELL),mode,dir)
	if not brushes.has(key):brushes[key]=make_brush(key.x*.5,mode,dir)
	var shape:Image=brushes[key]
	var center=Vector2i(floori(pos.x/CELL),floori((pos.y-TOP)/CELL))
	var corner=center-shape.get_size()/2
	# Clip large shock waves to their own half of the texture.
	var bounds=Rect2i(corner,shape.get_size()).intersection(Rect2i(0,0,COLS,ROWS))
	if not bounds.has_area():return
	var dest=bounds.position
	if mode==TRACK:dest.y+=ROWS
	field.blend_rect(shape,Rect2i(bounds.position-corner,bounds.size),dest)

func make_brush(rx:float,mode:int,dir:int)->Image:
	var ry=rx*(.59 if mode==TRACK else .52)
	var half=Vector2i(ceili(rx),ceili(ry))
	var shape=Image.create(half.x*2+1,half.y*2+1,false,Image.FORMAT_RGBA8)
	for y in shape.get_height():
		var v=(y-half.y)/ry
		for x in shape.get_width():
			var u=(x-half.x)/rx
			var f=1.-u*u-v*v
			if f<=0.:continue
			var weight=f*(2.-f)
			var color:Color
			match mode:
				BODY:color=Color(.94,.5+clampf(dir*.4+u*.63,-.49,.49),0.,weight)
				TRACK:color=Color(1.,.5,0.,weight)
				HOVER:color=Color(0.,.5+clampf(u*.82+dir*.21,-.49,.49),0.,weight*.62)
				PULSE:color=Color(.15,.5+clampf(u*1.25,-.49,.49),1.,smoothstep(0.,.32,f)*(1.-f*.92))
			shape.set_pixel(x,y,color)
	return shape

func impact(pos:Vector2,radius:float,clock:float):
	if waves.size()>=MAX_WAVES:waves.pop_front()
	waves.append(Vector4(pos.x,pos.y,clock,radius))
	for dir in [-1,1]:
		scatter(pos+Vector2(dir*12,0),dir,radius/51.,clampi(int(radius/11),4,10))

func scatter(p:Vector2,dir:int,size:float,count:int):
	# Fixed-size pool. Analytic arcs use battle time, including pause and speed changes.
	var scale_factor=clampf(size,.75,2.25)
	for j in count:
		var span=rng.randf_range(.34,.51)*sqrt(scale_factor)
		origins[cursor]=Vector4(p.x+rng.randf_range(-9,9),p.y+rng.randf_range(-4,4),now,span)
		flights[cursor]=Vector4(dir*rng.randf_range(23,58)*scale_factor,rng.randf_range(-8,10)*scale_factor,
			rng.randf_range(13,28)*scale_factor,rng.randf_range(0,TAU))
		cursor=(cursor+1)%MAX_LEAVES

func _draw():
	var left=-global_position.x-80.
	for i in MAX_LEAVES:
		var start=origins[i]
		if start.w<=0. or start.x<left or start.x>left+Rules.VIEW+160.:continue
		var t=(now-start.z)/start.w
		if t<0. or t>=1.:continue
		var v=flights[i]
		var p=Vector2(start.x+v.x*t*(1.6-.6*t),start.y+v.y*t-v.z*4.*t*(1.-t))
		var r=(6.+v.z*.095)*(1.-t*t)
		if r<.6:continue
		var axis=Vector2.from_angle(v.w+signf(v.x)*t*5.8)*r
		var side=axis.orthogonal()*(.34+.14*sin(t*TAU+v.w))
		var tint=GREENS[i%4]
		if absf(start.y-562.)>101. and i%5==0:tint=Color("fff2b0") if i%2 else Color("ffb6c1")
		draw_primitive([p-axis,p+side,p+axis],[tint.darkened(.68),tint.darkened(.6),tint],[])
		draw_primitive([p-axis,p-side,p+axis],[tint.darkened(.24),tint,tint.lightened(.6)],[])
