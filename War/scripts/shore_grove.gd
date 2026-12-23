extends Node2D
# Source rectangles and attachment points in the painted sheet, in pixels.
const SHEET=preload("res://art/scenes/spring/shore_grove.png")
enum {WILLOW,CHERRY,LAMP,LEAVES}
const REGIONS=[Rect2(0,0,633,615),Rect2(637,24,615,585),Rect2(87,630,497,618),Rect2(610,710,644,436)]
const ROOTS=[Vector2(261,595),Vector2(938,581),Vector2(327,1228),Vector2(929,1114)]
var breeze=ShaderMaterial.new()
var shade=Node2D.new()
var corners=Node2D.new()
var contact=GradientTexture2D.new()

func plant(parent,kind,point,height,flip=false):
	var spr=Sprite2D.new()
	spr.texture=SHEET
	spr.centered=false
	spr.region_enabled=true
	spr.region_rect=REGIONS[kind]
	spr.region_filter_clip_enabled=true
	spr.offset=spr.region_rect.position-ROOTS[kind]
	spr.position=point
	spr.scale=Vector2(-1. if flip else 1.,1.)*height/spr.region_rect.size.y
	spr.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.material=breeze
	parent.add_child(spr)
	return spr

func place(shore,kind,x,h,flip=false):
	var point=Vector2(x,shore.verge(x)+10.)
	var spr=plant(self,kind,point,h,flip)
	if kind==WILLOW or kind==CHERRY:spr.self_modulate=Color(.95,.945,.93)
	# Lay a flattened copy across the ground in the direction of the sunlight.
	var cast=plant(shade,kind,point,h,flip)
	cast.material=null
	cast.transform=Transform2D(Vector2(spr.scale.x*.84,.0),Vector2(-.44,-.142)*spr.scale.y,point)
	cast.self_modulate=Color("19372b47")
	var foot=Sprite2D.new()
	foot.texture=contact
	foot.position=point+Vector2(3,-1)
	foot.scale=Vector2(.57 if kind==LAMP else .96,.12)*h/128.
	foot.self_modulate=Color("132d23c4")
	shade.add_child(foot)

func build(shore):
	breeze.shader=preload("res://fx/shore_grove.gdshader")
	contact.gradient=Gradient.new()
	contact.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	contact.width=128
	contact.height=128
	contact.fill=GradientTexture2D.FILL_RADIAL
	contact.fill_from=Vector2(.5,.5)
	contact.fill_to=Vector2(1.,.5)
	add_child(shade)
	# Clear windows over the water between asymmetrical clusters.
	place(shore,CHERRY,32.,253.)
	place(shore,LAMP,529.,151.)
	place(shore,LEAVES,562.,45.)
	place(shore,WILLOW,1224.,331.)
	place(shore,LEAVES,1123.,61.,true)
	place(shore,LEAVES,1345.,43.)
	place(shore,LAMP,2347.,183.)
	place(shore,LEAVES,2303.,54.,true)
	place(shore,CHERRY,2612.,266.,true)
	place(shore,LEAVES,2673.,43.)
	place(shore,WILLOW,3650.,301.,true)
	# Just the leaf tips above the HUD, behind units and below their feet.
	add_child(corners)
	corners.modulate=Color(.63,.76,.72)
	plant(corners,LEAVES,Vector2(58,770),105.)
	plant(corners,LEAVES,Vector2(1533,773),103.,true)

func pan(x):
	# Parent is already in battlefield space. Keep both corners outside the lane.
	corners.position.x=x-.022*(x-1040.)
