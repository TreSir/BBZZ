extends Node2D

# One sampled contour drives the water mesh, the pebbles and the blade roots.
const WIDTH=preload("res://scripts/battle.gd").WORLD
const STEP=4
var water=PackedFloat32Array()
var turf=PackedFloat32Array()
var decorations:MeshInstance2D
var shallows=ShaderMaterial.new()
var rng=RandomNumberGenerator.new()
var points=PackedVector2Array()
var colors=PackedColorArray()

func _ready():
	rng.seed=23609
	shallows.shader=preload("res://fx/lakeshore.gdshader")
	var uv=PackedVector2Array()
	for i in range(int(WIDTH/STEP)+1):
		var x=float(i*STEP)
		var line=388.+9.*sin(x*.0078+.92*sin(x*.004))+5.4*cos(x*.012+.6*sin(x*.026))
		line+=1.8*sin(x*.029+.82*sin(x*.041))+1.2*sin(x*.069)
		var sand=clampf(6.+8.2*sin(x*.0093+.54)+3.2*sin(x*.029)+1.5*cos(x*.081),.4,19.)
		water.append(line)
		turf.append(line+sand)
		for dy in [-36.,55.]:
			points.append(Vector2(x,line+dy))
			uv.append(Vector2(x,dy))
			colors.append(Color(sand/22.,1.,1.))
	var bank=mesh_layer(Mesh.PRIMITIVE_TRIANGLE_STRIP,uv)
	bank.material=shallows
	dress_bank()
	decorations=mesh_layer(Mesh.PRIMITIVE_TRIANGLES)

func mesh_layer(primitive,uv=null):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TEX_UV]=uv
	var layer=MeshInstance2D.new()
	layer.mesh=ArrayMesh.new()
	layer.mesh.add_surface_from_arrays(primitive,data)
	add_child(layer)
	points.clear()
	colors.clear()
	return layer

func set_phase(value):
	shallows.set_shader_parameter("phase",value)
	decorations.modulate=Color.WHITE.lerp(Color(1.08,.93,.87),value)

func height_at(curve:PackedFloat32Array,x:float)->float:
	var f=clampf(x/STEP,0.,curve.size()-1.)
	var i=mini(floori(f),curve.size()-2)
	return lerpf(curve[i],curve[i+1],f-i)

func verge(x:float)->float:
	return height_at(turf,x)

func triangle(a:Vector2,b:Vector2,c:Vector2,color:Color):
	points.append(a)
	points.append(b)
	points.append(c)
	for i in 3:colors.append(color)

func oval(p:Vector2,w:float,h:float,tint:Color):
	var axis=Vector2(w,h)
	var prev=p+Vector2(w,0)
	for i in range(1,11):
		var next=p+Vector2.from_angle(i*TAU/10.)*axis
		triangle(p,prev,next,tint)
		prev=next

func rock(p:Vector2,w:float,wet:bool):
	var h=w*rng.randf_range(.47,.94)
	var x=Vector2(w,0)
	var y=Vector2(0,h)
	var a=p-x
	var b=p-x*.68-y*.72
	var peak=p+x*rng.randf_range(-.43,.28)-y
	var e=p+x*.75-y*.63
	var f=p+x
	var mid=p-x*.05-y*.4
	var shade=rng.randf()
	var dark=Color("40546a").lerp(Color("666354"),shade)
	var side=Color("808994").lerp(Color("b59975"),shade)
	var top=Color("c2cddd").lerp(Color("f0d3a1"),shade)
	var rim=Color("fff2c6")
	oval(p+x*.2,w*1.24,h*.22,Color("25383172"))
	if wet:
		triangle(a,p+y*.54,f,Color("26656682"))
		oval(p+y*.41,w*.7,h*.06,Color("cdf7e085"))
	triangle(a,b,mid,side)
	triangle(b,peak,mid,top)
	triangle(mid,peak,e,top.lerp(side,.26))
	triangle(mid,e,f,dark)
	triangle(a,mid,f,side.lerp(dark,.45))
	triangle(peak,b,mid.lerp(b,.73),rim)
	triangle(peak,peak.lerp(mid,.23),e,top)
	if wet:oval(p,w*1.05,.73,Color("dffff5cc"))

func reeds(p:Vector2,h:float):
	oval(p,h*.68,h*.09,Color("11413669"))
	for i in 13:
		var lean=rng.randf_range(-.89,.89)
		var length=h*rng.randf_range(.5,1.)*(1.-.41*absf(lean))
		var root=p+Vector2(lean*h*.33,0.)
		var tip=root+Vector2(length*lean,-length)
		var bend=root.lerp(tip,.51)-Vector2(lean*length*.18,2.)
		var w=Vector2(length*.079,0.)
		var color=Color("267055").lerp(Color("88b637"),rng.randf())
		triangle(root,bend-w,bend+w,color.darkened(.17))
		triangle(bend-w,bend+w,tip,color)
		triangle(bend-w,bend,tip,color.lightened(.32))
		if i%5==0 and h>19.:
			triangle(tip-w*.6,tip+w*.6,tip+Vector2(1,-6),Color("9f632a"))

func dress_bank():
	# Submerged stones are smaller and lower contrast than those above the wash.
	for i in 460:
		var x=rng.randf()*WIDTH
		var dy=rng.randf_range(-18.,10.)
		var p=Vector2(x,height_at(water,x)+dy)
		var w=rng.randf_range(.8,3.8)
		oval(p,w,w*.39,Color("204a5745") if dy<0. else Color("755c434a"))
		oval(p-Vector2(.44,.71),w*.77,w*.27,Color("e1ffd563") if dy<0. else Color("fff4bfa8"))
	var x=44.
	while x<WIDTH:
		var size=rng.randf_range(6.,21.)
		var deep=rng.randf_range(-10.,5.)
		var base=Vector2(x,height_at(water,x)+deep)
		reeds(base+Vector2(size*.92,-1),size*rng.randf_range(1.04,1.96))
		rock(base,size,deep<1.)
		for i in rng.randi_range(2,6):
			var px=x+rng.randf_range(-size*2.3,size*2.3)
			var dy=rng.randf_range(-3.,8.)
			rock(Vector2(px,height_at(water,px)+dy),rng.randf_range(2.,size*.64),dy<1.)
		x+=rng.randf_range(98.,318.)
	for i in 63:
		var px=rng.randf()*WIDTH
		reeds(Vector2(px,verge(px)+rng.randf_range(-2.,6.)),rng.randf_range(6.,17.))
	# Small groups grow into the lake; open areas are left between them.
	for sx in [474.,938.,1620.,2104.,2743.,3197.]:
		var p=Vector2(sx,height_at(water,sx)-17.)
		for i in 7:
			var q=p+Vector2(rng.randf_range(-43.,43.),rng.randf_range(-6.,7.))
			var r=rng.randf_range(3.,10.)
			oval(q+Vector2(0.,1.6),r*1.2,r*.43,Color("15555780"))
			oval(q+Vector2(1.,2.4),r*.86,.57,Color("bcf5da92"))
			oval(q,r,r*.34,Color("4a9154"))
			oval(q-Vector2(.3,.74),r*.92,r*.24,Color("9aca55"))
			if i%5==2:
				for j in 5:
					var dir=Vector2.from_angle(PI+j*.785)
					triangle(q-Vector2(2.,0.),q+dir*5.,q+Vector2(2.,0.),Color("ffe2ed"))
				oval(q-Vector2(0.,1.),1.7,1.,Color("ffc743"))
	for i in 95:
		var px=rng.randf()*WIDTH
		var y=height_at(water,px)
		if verge(px)-y>4.:continue
		var h=rng.randf_range(7.,23.)
		reeds(Vector2(px,y+rng.randf_range(-1.,3.)),h)
		reeds(Vector2(px+h*.76,verge(px+h*.76)+2.),h*.64)
