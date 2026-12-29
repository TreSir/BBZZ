extends MeshInstance2D
# Shader-driven death. The GPU animates one shared mesh, never a node per shard.
const BODY=preload("res://fx/defeat.gdshader")
const CHIPS=preload("res://fx/defeat_chips.gdshader")
const PALETTE=["ffb448","ff5533","bf79ff","5ae6ff","ffac44","55cfff","53ebbd","b06dff","a3ef72","49cdff","fa625e","ff8725","4cffbc","73dfff","a7ec54","59e6ff"]
enum { CRYSTAL, STARS, EMBER, LEAVES, SHADE }
const STYLES=[CRYSTAL,EMBER,STARS,CRYSTAL,CRYSTAL,CRYSTAL,LEAVES,SHADE,LEAVES,CRYSTAL,EMBER,EMBER,LEAVES,CRYSTAL,LEAVES,STARS]
const COUNT=32
static var shards:ArrayMesh
var dissolve:=ShaderMaterial.new()
var layers:Array[CanvasItem]=[]
var magic:Array[CanvasItem]=[]
var height:float
var impulse:float
var clip_limit:float
var crush:float
var heavy:bool
var airborne:bool
var last_frame:=-1

static func shard_mesh()->ArrayMesh:
	if shards:return shards
	var verts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for i in COUNT:
		var y=(i+.5)/COUNT
		for p in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			verts.append((p-Vector2(.5,.75))*2.)
			colors.append(Color(i/255.,y,0.,1.))
			uv.append(p)
		for j in [0,1,2,0,2,3]:indices.append(4*i+j)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_INDEX]=indices
	shards=ArrayMesh.new()
	shards.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return shards

func configure(actor):
	name="Defeat"
	mesh=shard_mesh()
	material=ShaderMaterial.new()
	material.shader=CHIPS
	dissolve.shader=BODY
	light_mask=2
	var id=actor.s.type
	layers.append(actor.art)
	if id==2:
		for part in actor.rig.assembly:layers.append(part)
		layers.append(actor.rig.get_node("Staff/Art"))
		for path in ["Staff/Gleam","RearStars","ForeStars"]:magic.append(actor.rig.get_node(path))
	elif id==10:
		for part in actor.rig.get_children():
			if part is Polygon2D:layers.append(part)
	heavy=id in [0,3,9,14]
	airborne=id==2
	# Retain only the weight shift of the original fall, before the rigid roll.
	clip_limit=[.20,.18,.30,.22,.20,.21,.21,.27,.23,.39,.23,.21,.25,.25,.21,.24][id]
	crush=.15 if heavy else (.25 if airborne else .18)
	material.set_shader_parameter("weight",1.52 if id==9 else 1.)

func start(actor,source):
	var unit=actor.s
	height=actor.h*actor.grow
	scale=Vector2.ONE*height
	var dir=-unit.dir
	if source and source.x!=unit.x:dir=signf(unit.x-source.x)
	impulse=dir*(.061 if heavy else .15)
	var accent=Color("ff6626" if unit.evo else PALETTE[unit.type])
	for mat in [material,dissolve]:
		mat.set_shader_parameter("style",EMBER if unit.evo else STYLES[unit.type])
		mat.set_shader_parameter("seed",float(unit.id%991)*.197+1.13)
		mat.set_shader_parameter("hue",Vector3(accent.r,accent.g,accent.b))
	material.set_shader_parameter("impulse",impulse)
	dissolve.set_shader_parameter("rage",float(unit.evo))
	dissolve.set_shader_parameter("enemy",float(unit.team))
	for part in layers:part.material=dissolve
	for part in magic:part.hide()
	last_frame=-1
	show()
	sample(actor,0.)

func sample(actor,t:float):
	t=clampf(t,0.,1.)
	var kick=smoothstep(.018,.165,t)
	var sink=smoothstep(.135,.46,t)
	var rebound=sin(PI*smoothstep(.46,.65,t))
	var squash=1.-crush*sink+.045*rebound
	var lift=(.009 if heavy else .032)*kick*(1.-sink)
	var dx=height*impulse*(kick-.20*sink)
	var dy=height*((.11 if airborne else .0)*sink-lift)
	actor.body.position=Vector2(dx,dy)
	actor.body.scale=Vector2(actor.s.dir*(1.+.055*sink),squash)*actor.grow
	# Hold the lethal pose for the initial glint. Never advance to the prone sprite.
	if t>=.055:
		var portion=clip_limit*smoothstep(.02,.465,t)
		if actor.rig:
			if last_frame<0:
				actor.set_motion("fall",portion)
				if t>=.465:last_frame=1
		else:
			var frame=actor.Poses.sample(actor.Poses.FALL,actor.Poses.SPECIAL,portion)
			if frame!=last_frame:
				actor.show_frame(frame)
				last_frame=frame
	actor.shadow.self_modulate.a=(.54 if airborne else 1.)*(1.-smoothstep(.09,.57,t))
	actor.self_modulate.a=1.-smoothstep(.02,.37,t)
	var foot=actor.body.global_position
	dissolve.set_shader_parameter("anchor",Vector3(foot.x,foot.y,height*absf(actor.global_scale.y)))
	dissolve.set_shader_parameter("phase",t)
	material.set_shader_parameter("phase",t)
	actor.body.visible=t<.84

func reset_actor(actor):
	for part in layers:part.material=actor.materials[0]
	for part in magic:part.show()
	actor.body.position=Vector2.ZERO
	actor.body.scale=Vector2.ONE
	actor.body.show()
	actor.self_modulate=Color.WHITE
	actor.shadow.self_modulate=Color.WHITE
	hide()
