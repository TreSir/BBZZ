extends Node2D
# Every draw is a pure sample of the skill clock, including procedural particles.
var clock=0.
static var glow_map:GradientTexture2D
var rear=Node2D.new()
var front=Node2D.new()

static func prepare_glow():
	glow_map=GradientTexture2D.new()
	var ramp=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.12,.34,.64,1.])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.86),Color(1,1,1,.47),Color(1,1,1,.12),Color(1,1,1,0)])
	glow_map.gradient=ramp
	glow_map.width=192
	glow_map.height=192
	glow_map.fill=GradientTexture2D.FILL_RADIAL
	glow_map.fill_from=Vector2(.5,.5)
	glow_map.fill_to=Vector2(1.,.5)

func _ready():
	if not glow_map:prepare_glow()
	rear.name="Ground"
	front.name="Flashes"
	rear.z_index=-40
	front.z_index=40
	add_child(rear)
	add_child(front)
	rear.draw.connect(paint.bind(rear,false))
	front.draw.connect(paint.bind(front,true))

func sample(t:float):
	clock=t
	rear.queue_redraw()
	front.queue_redraw()

func paint(_layer,_over):pass

static func noise(i:float)->float:
	return fposmod(sin(i*78.233+41.7)*43758.545,1.)

func halo(c,p:Vector2,r:Vector2,col:Color):
	if col.a>.002 and r.x>0 and r.y>0:c.draw_texture_rect(glow_map,Rect2(p-r,2.*r),false,col)

func star(c,p:Vector2,r:float,col:Color,turn=0.,thin=.19):
	if r<.73 or col.a<.003:return
	var pts=PackedVector2Array()
	for j in 8:
		pts.append(Vector2.from_angle(turn+j*PI/4.)*r*(thin if j%2 else (1. if j%4==2 else .73)))
	c.draw_set_transform(p)
	c.draw_colored_polygon(pts,col)
	c.draw_set_transform(Vector2.ZERO)

func trail(c,p:Vector2,target:Vector2,width:float,col:Color):
	if col.a<.002 or width<.18 or p.distance_squared_to(target)<.6:return
	var n=(p-target).normalized().orthogonal()*width
	# Triangulate close to the origin to preserve precision as sparks shrink.
	c.draw_set_transform(p)
	c.draw_polygon([target-p,n,-n],[Color(col,0.),col,col])
	c.draw_set_transform(Vector2.ZERO)

# A brush stroke on an inclined ellipse, tapered at each end.
func sweep(c,p:Vector2,rad:Vector2,start:float,angle:float,width:float,col:Color,tilt=0.):
	if col.a<.004 or width<.1 or absf(angle)*minf(rad.x,rad.y)<1.:return
	var pts=PackedVector2Array()
	var n=24
	for i in range(2*n):
		var j=i if i<=n else 2*n-i
		var t=float(j)/n
		var size=rad+Vector2.ONE*width*sin(t*PI)*(.6+.7*t)*(1. if i<=n else -1.)
		pts.append(Vector2.from_angle(start+angle*t)*size)
	c.draw_set_transform(p,tilt)
	c.draw_colored_polygon(pts,col)
	c.draw_set_transform(Vector2.ZERO)

func shadow(c,p:Vector2,r:float):
	halo(c,p,Vector2(r*1.55,r*.35),Color("15203da0"))
	halo(c,p,Vector2(r,.18*r),Color("101533cc"))
