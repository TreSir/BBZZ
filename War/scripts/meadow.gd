extends Node2D

# Each section is culled independently. UV stores the rooted position in battlefield
# coordinates. Vertex colors pack tip weight, random variation and plant type.
const RULES=preload("res://scripts/battle.gd")
const Shore=preload("res://scripts/lakeshore.gd")
const SECTIONS=8
const WIDTH=RULES.WORLD/SECTIONS
const TOP=399
const DEPTH=360
const CELL=8
var shore=Shore.new()
var grove=preload("res://scripts/shore_grove.gd").new()
var rng=RandomNumberGenerator.new()
var pressure=Image.create(int(RULES.WORLD/CELL),int(DEPTH/CELL),false,Image.FORMAT_R8)
var stamp:ImageTexture
var shader=ShaderMaterial.new()
var points=PackedVector2Array()
var roots=PackedVector2Array()
var values=PackedColorArray()

func _ready():
	add_child(shore)
	rng.seed=4136
	pressure.fill(Color.BLACK)
	stamp=ImageTexture.create_from_image(pressure)
	shader.shader=preload("res://fx/meadow.gdshader")
	shader.set_shader_parameter("pressure",stamp)
	for i in SECTIONS:
		build_section(i*WIDTH)
	add_child(grove)
	grove.build(shore)

func vertex(p:Vector2,root:Vector2,data:Color):
	# Warp only the verge; playable ground starts at y=444 and is never displaced.
	if root.y<RULES.TOP:
		var blend=1.-smoothstep(float(TOP),RULES.TOP,root.y)
		p.y+=(shore.verge(root.x)-TOP)*blend
	points.append(p)
	roots.append(root)
	values.append(data)

func build_section(left:float):
	# Tesselated underlying turf shares lighting with the blades.
	for row in 36:
		for col in 23:
			var p=Vector2(left+20*col,TOP+10*row)
			for corner in [Vector2.ZERO,Vector2(20,0),Vector2(0,10),Vector2(0,10),Vector2(20,0),Vector2(20,10)]:
				vertex(p+corner,p+corner,Color(.26,.5,0))
	for row in range(0,DEPTH,4):
		var border=smoothstep(95.,158.,absf(row-163.))
		var depth=float(row)/DEPTH
		for col in 48:
			var center=Vector2(left+(col+rng.randf())*WIDTH/48.,TOP+row+rng.randf()*4.)
			var size=(7.+depth*5.+border*(9.+depth*10.))*rng.randf_range(.58,1.18)
			size*=lerpf(.46,1.,smoothstep(0.,35.,row))
			var hue=rng.randf()
			for j in 3:
				var p=center+Vector2(rng.randf_range(-4.,4.),rng.randf_range(0.,2.))
				var h=size*rng.randf_range(.5,1.14)
				var w=Vector2(1.2+h*.065,0)
				var tip=p+Vector2((j-1)*h*.42,-h)
				vertex(p-w,p,Color(0,hue,.3))
				vertex(p+w,p,Color(0,hue,.3))
				vertex(tip,p,Color(1,hue,.3))
			if rng.randf()<.004+border*.047:
				flower(center,size,hue)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=roots
	arrays[Mesh.ARRAY_COLOR]=values
	var patch=MeshInstance2D.new()
	patch.mesh=ArrayMesh.new()
	patch.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	patch.material=shader
	add_child(patch)
	points.clear()
	roots.clear()
	values.clear()

func flower(root:Vector2,h:float,hue:float):
	var head=root-Vector2(0,h)
	var radius=clampf(h*.28,2.,5.5)
	for i in 5:
		var angle=TAU*i/5.+hue
		var dir=Vector2.from_angle(angle)*radius
		var side=dir.orthogonal()*.39
		vertex(head,root,Color(1,hue,1))
		vertex(head+dir*.71-side,root,Color(1,hue,.7))
		vertex(head+dir*.71+side,root,Color(1,hue,.7))
		vertex(head+dir*.71-side,root,Color(1,hue,.7))
		vertex(head+dir,root,Color(1,hue,.7))
		vertex(head+dir*.71+side,root,Color(1,hue,.7))

func reset(level):
	shader.set_shader_parameter("season_phase",float((level-1)%6)/5.)
	pressure.fill(Color.BLACK)
	stamp.update(pressure)
	shore.set_phase(float((level-1)%6)/5.)
	grove.modulate=Color.WHITE.lerp(Color(1.06,.94,.91),float((level-1)%6)/5.)

func trample(teams):
	# Upload one small field per simulation update, independent of the camera.
	pressure.fill(Color.BLACK)
	for line in teams:
		for s:RULES.Soldier in line:
			if s.dead or s.type==2:continue
			var x=s.x/CELL-.5
			var y=(s.y-TOP)/CELL-.5
			var radius=clampf(RULES.UNITS[s.type].size*.043,2.6,6.)
			for j in range(maxi(0,floori(y-3)),mini(pressure.get_height(),ceili(y+4))):
				for i in range(maxi(0,floori(x-radius)),mini(pressure.get_width(),ceili(x+radius+1))):
					var f=1.-(i-x)*(i-x)/(radius*radius)-(j-y)*(j-y)*.16
					if f>0. and f>pressure.get_pixel(i,j).r:
						pressure.set_pixel(i,j,Color(f,0,0))
	stamp.update(pressure)
