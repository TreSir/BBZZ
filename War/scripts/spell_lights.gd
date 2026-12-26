extends Node2D

# Only sprites and terrain on light layer 2 receive these lights. Keeping the pool
# small also bounds overdraw when many units cast on the same combat row.
const LIMIT=6
var pool:Array[PointLight2D]=[]
var count=0

func _ready():
	var glow=GradientTexture2D.new()
	glow.width=192
	glow.height=192
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1.,.5)
	glow.gradient=Gradient.new()
	glow.gradient.offsets=PackedFloat32Array([0.,.28,.64,1.])
	glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.58),Color(1,1,1,.13),Color(1,1,1,0)])
	for i in LIMIT:
		var lamp=PointLight2D.new()
		lamp.range_layer_min=get_canvas_layer_node().layer if get_canvas_layer_node() else 0
		lamp.range_item_cull_mask=2
		lamp.texture=glow
		lamp.height=75.
		lamp.hide()
		add_child(lamp)
		pool.append(lamp)

func begin():
	count=0

func cast(pos:Vector2,tint:Color,strength:float):
	if count>=LIMIT or strength<.01:return
	var lamp=pool[count]
	lamp.position=pos
	lamp.color=tint
	lamp.energy=strength
	lamp.show()
	count+=1

func finish():
	for i in range(count,LIMIT):pool[i].hide()
