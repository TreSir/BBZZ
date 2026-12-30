extends Node2D

# Each section is culled independently. UV stores the rooted position in battlefield
# coordinates. Vertex colors pack tip weight, random variation and plant type.
const RULES=preload("res://scripts/battle.gd")
const TowerDepth=preload("res://scripts/skywing.gd")
const FOOT_Y=TowerDepth.FOOT_Y
const Shore=preload("res://scripts/lakeshore.gd")
const SECTIONS=8
const WIDTH=RULES.WORLD/SECTIONS
const Contact=preload("res://scripts/grass_contact.gd")
const TOP=Contact.TOP
const DEPTH=Contact.DEPTH
var shore=Shore.new()
var grove=preload("res://scripts/shore_grove.gd").new()
var rng=RandomNumberGenerator.new()
var contact=Contact.new()
var shader=ShaderMaterial.new()
var points=PackedVector2Array()
var roots=PackedVector2Array()
var values=PackedColorArray()
var front_points=PackedVector2Array()
var front_roots=PackedVector2Array()
var front_values=PackedColorArray()
var in_front=false

func _ready():
	add_child(shore)
	rng.seed=4136
	add_child(contact)
	shader.shader=preload("res://fx/meadow.gdshader")
	shader.set_shader_parameter("pressure",contact.stamp)
	for i in SECTIONS:
		build_section(i*WIDTH)
	# Move only the grass at the foot of each tower above its masonry.
	# Keep the existing roots, wind phase, sunlight and trample response.
	points=front_points
	roots=front_roots
	values=front_values
	finish_patch(TowerDepth.DEPTH+1)
	# Use a second pass so the seeded positions of existing flowers stay unchanged.
	build_fringe()
	add_child(grove)
	grove.build(shore)

func vertex(p:Vector2,root:Vector2,data:Color):
	# Warp only the verge; playable ground starts at y=444 and is never displaced.
	if root.y<RULES.TOP:
		var blend=1.-smoothstep(float(TOP),RULES.TOP,root.y)
		p.y+=(shore.verge(root.x)-TOP)*blend
	if in_front:
		front_points.append(p)
		front_roots.append(root)
		front_values.append(data)
		return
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
			var dx=absf(minf(center.x,RULES.WORLD-center.x)-RULES.GATE)
			in_front=dx<155. and center.y>=FOOT_Y-4. and center.y<=FOOT_Y+14.
			var size=(9.+depth*6.+border*(7.+depth*9.))*rng.randf_range(.58,1.18)
			if in_front:size*=1.+.42*smoothstep(60.,132.,dx)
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
			in_front=false
	finish_patch(0)

# The front lip of a footprint overlaps the team disk and the bottom of the paws.
# Static roots in world space keep blades from sliding with their soldier.
func build_fringe():
	# Sort each narrow strip with soldier feet so a nearby unit hides grass behind it.
	for y in range(int(RULES.TOP),int(RULES.BOTTOM)+36,8):
		for col in 42*SECTIONS:
			var center=Vector2((col+rng.randf())*WIDTH/42.,y+rng.randf_range(-4.,4.))
			var hue=rng.randf()
			for j in 2:
				var root=center+Vector2(j*3,0)
				var h=rng.randf_range(10.,19.)
				var w=Vector2(rng.randf_range(1.2,2.2),0)
				vertex(root-w,root,Color(0,hue,.47))
				vertex(root+w,root,Color(0,hue,.47))
				vertex(root+Vector2((j-.5)*h*.68,-h),root,Color(1,hue,.47))
		finish_patch(TowerDepth.lane_depth(y))

func finish_patch(layer:int):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=roots
	arrays[Mesh.ARRAY_COLOR]=values
	var patch=MeshInstance2D.new()
	patch.mesh=ArrayMesh.new()
	patch.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	patch.material=shader
	patch.light_mask=2
	patch.z_index=layer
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
	contact.reset()
	shore.set_phase(float((level-1)%6)/5.)
	grove.modulate=Color.WHITE.lerp(Color(1.06,.94,.91),float((level-1)%6)/5.)
