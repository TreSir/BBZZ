extends RefCounted
# Shared by the battle and the skill viewer. A single canvas behind the
# arrowheads reuses strip buffers for every visible flight.
const WIND=preload("res://fx/skills/wind_feather.gdshader")
const JADE=Color("009e87")
const MINT=Color("55ffcc")
const GOLD=Color("ffc33d")
const CREAM=Color("fffcd5")
const DARK=Color("0f5665")
const N=15
var canvas:RID
var mat:ShaderMaterial
var idx=PackedInt32Array()
var points=PackedVector2Array()
var uv=PackedVector2Array()
var tint=PackedColorArray()

func clear():
	if canvas.is_valid():RenderingServer.canvas_item_clear(canvas)

func release():
	if canvas.is_valid():
		RenderingServer.free_rid(canvas)
		canvas=RID()

func setup(c):
	mat=ShaderMaterial.new()
	mat.shader=WIND
	canvas=RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(canvas,c.get_canvas_item())
	RenderingServer.canvas_item_set_z_index(canvas,-1)
	RenderingServer.canvas_item_set_material(canvas,mat.get_rid())
	idx.clear()
	uv.clear()
	for i in N:
		var j=2*i
		idx.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))
	for i in N+1:
		for edge in [-1.,1.]:
			uv.append(Vector2(float(i)/N,edge))
	points.resize(uv.size())
	tint.resize(uv.size())

func ribbon(c,p:Vector2,q:Vector2,peak:float,u:float,tier:int):
	if u<.018 or p.distance_squared_to(q)<900.:return
	if not canvas.is_valid():setup(c)
	var start=maxf(0.,u-(.62 if tier else .29))
	var width=[7.,12.,14.,16.][tier]*smoothstep(.0,.17,u)
	var ink=[JADE,JADE,Color("ff8720"),Color("00cdbd")][tier]
	tint.fill(Color(ink,u))
	for i in N+1:
		var t=float(i)/N
		var a=lerpf(start,u,t)
		var pos=p.lerp(q,a)-Vector2(0.,peak*sin(PI*a))
		var side=(q-p-Vector2(0.,peak*PI*cos(PI*a))).normalized().orthogonal()
		var span=side*width*(.26+.74*sin(t*PI*.83))
		points[2*i]=pos-span
		points[2*i+1]=pos+span
	RenderingServer.canvas_item_add_triangle_array(canvas,idx,points,tint,uv)

# Paired pinions fold against the bow, then open in the direction of travel.
static func wings(b,c,p:Vector2,d:int,open:float,a:float,size:float):
	if a<.035 or size<.1:return
	for side in [-1.,1.]:
		for i in [3,2,1,0]:
			var f=i/3.
			var root=p+Vector2(-d*(4.+f*6.),side*(3.+f*4.))*size
			var angle=.17+open*(.97-.78*f)
			var v=Vector2(-d*cos(angle),side*sin(angle))
			var tip=root+v*size*(38.-i*4.)
			var n=Vector2(-d*sin(angle),-side*cos(angle))*size*(6.2-f)
			var bend=root.lerp(tip,.53)+n*.56
			var rim=root.lerp(tip,.3)-n*.62
			var end=root.lerp(tip,.81)+n*.88
			c.draw_polygon([root,rim,tip,end,bend+n,root.lerp(tip,.22)+n*1.06],
				[Color(DARK,a),Color(JADE,a),Color(CREAM,a),Color(CREAM,a),Color(MINT,a),Color(JADE,a)])
			c.draw_polyline([root,bend,tip],Color(CREAM,a*.93),1.1*size,true)
			if i==0:b.star(c,tip,4.*size,Color(GOLD,a),.4)

static func draw_bow(b,c,p:Vector2,d:int,u:float,big:bool):
	var a=smoothstep(0.,.88,u)
	var bow=p+Vector2(d*29.,-38.)
	b.glint(c,bow,14.*a,MINT,a,u*2.)
	if not big:return
	if not b.crowded:
		wings(b,c,bow,d,1.-.7*a,a,.87)
		for i in 3:
			var rad=(1.-a)*36.+7.
			var v=Vector2.from_angle(i*TAU/3.+u*2.)
			b.trail(c,bow+v*rad,bow+v*(rad+20.),2.,Color(GOLD,a))
		b.shine(bow,MINT,.46*a)
	b.sweep(c,bow,Vector2(12,34)*(.65+a*.42),-.5*PI if d>0 else .5*PI,PI,2.4*a,Color(CREAM,a))

static func burst(b,c,p:Vector2,d:int,u:float):
	var a=1.-smoothstep(.23,.91,u)
	var open=1.-pow(1.-minf(1.,u*2.7),3.)
	if a<.01:return
	b.halo(c,p,Vector2(59,45),Color(JADE,.78*a))
	b.glint(c,p,31.*a,GOLD,a,u*.6)
	if b.crowded:return
	b.shine(p,MINT,.87*a)
	wings(b,c,p+Vector2(d*open*14.,0.),-d,open,a,1.13+open*.46)
	for i in 9:
		var theta=i*2.4
		var v=Vector2(d*cos(theta),sin(theta))
		var q=p+v*(17.+b.noise(i+2)*44.)*(1.-pow(1.-u,4.))
		q.y+=u*u*38.-24.*u
		b.star(c,q,4.3*a,Color(CREAM if i%2 else GOLD,a),theta+u*4.)
	b.sweep(c,p,Vector2(12,30)*(.42+open*.98),.45+u*2.,PI*1.83,2.5*a,Color(MINT,a),-.38*d)
