extends Node2D

const PROPS=preload("res://art/ui/modes/terrace_props.png")
const BOWL=preload("res://art/ui/modes/brazier.png")
const SWAY=preload("res://fx/terrace_wind.gdshader")
const FIRE=preload("res://fx/terrace_flame.gdshader")

func _ready():
	name="Terrace"
	prop(Rect2(0,0,768,584),Rect2(-56,-95,670,513),1.)
	prop(Rect2(768,0,768,584),Rect2(986,-83,645,465),-1.)
	brazier(Vector2(109,606),158.,0.)
	brazier(Vector2(1488,598),158.,2.4)
	prop(Rect2(0,584,768,440),Rect2(-40,638,415,283),0.)
	prop(Rect2(768,584,768,440),Rect2(1221,693,432,260),0.)

func prop(src:Rect2,dst:Rect2,side:float):
	var sprite=Sprite2D.new()
	sprite.texture=PROPS
	sprite.modulate=Color(.84,.85,.82)
	sprite.centered=false
	sprite.region_enabled=true
	sprite.region_rect=src
	sprite.position=dst.position
	sprite.scale=dst.size/src.size
	if side!=0.:
		sprite.material=ShaderMaterial.new()
		sprite.material.shader=SWAY
		sprite.material.set_shader_parameter("side",side)
	add_child(sprite)

func brazier(lip:Vector2,width:float,phase:float):
	var shadow=Node2D.new()
	shadow.position=lip+Vector2(-2.,width*.74)
	shadow.scale=Vector2(1.,.16)
	shadow.draw.connect(func():
		for i in 5:shadow.draw_circle(Vector2.ZERO,width*(.32+.04*i),Color("38251b14"),true,-1.,true)
	)
	add_child(shadow)
	var bowl=Sprite2D.new()
	bowl.texture=BOWL
	bowl.modulate=Color(.79,.76,.72)
	bowl.position=lip+Vector2(0,width*.31)
	bowl.scale=Vector2.ONE*width/BOWL.get_width()
	add_child(bowl)
	var flame=ColorRect.new()
	flame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flame.size=Vector2(198,204)
	flame.position=lip-Vector2(99,157)
	flame.material=ShaderMaterial.new()
	flame.material.shader=FIRE
	flame.material.set_shader_parameter("phase",phase)
	add_child(flame)
