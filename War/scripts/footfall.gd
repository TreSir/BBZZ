extends MultiMeshInstance2D
# A fixed ring of ground quads. Expired instances collapse in the vertex shader.
const CAPACITY=96
var cursor=0
var steps={}
var last_cell={}

func _ready():
	z_index=7
	material=ShaderMaterial.new()
	material.shader=preload("res://fx/footfall.gdshader")
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_2D
	batch.use_custom_data=true
	batch.mesh=QuadMesh.new()
	batch.instance_count=CAPACITY
	multimesh=batch
	clear()

func clear():
	cursor=0
	steps.clear()
	last_cell.clear()
	multimesh.visible_instance_count=0

func stamp(p:Vector2,dir:int,clock:float,radius:float,weight:float):
	var cell=Vector2i(floori(p.x/57.),floori(p.y/30.))
	if weight<.7 and clock-last_cell.get(cell,-1.)<.115:return
	last_cell[cell]=clock
	multimesh.set_instance_transform_2d(cursor,Transform2D(Vector2(radius*2.,0),Vector2(0,radius*1.39),p))
	multimesh.set_instance_custom_data(cursor,Color(clock+3.,dir,weight,cursor*2.41))
	cursor=(cursor+1)%CAPACITY
	if multimesh.visible_instance_count<CAPACITY:multimesh.visible_instance_count+=1

func advance(b,clock,pan):
	for line in b.team:
		for s in line:
			if not s.walk or s.summoned or s.type==2 or absf(s.x-pan-800.)>900.:continue
			var w=clampf((b.UNITS[s.type].size-52.)/100.,0.,1.)
			var step=floori(s.step/((22.+12.*w)*.057))
			if steps.get(s.id,-1)==step:continue
			steps[s.id]=step
			stamp(Vector2(s.x-6.*s.dir,s.y+(4. if step%2 else -4.)),s.dir,clock,21.+26.*w,w*.63)
