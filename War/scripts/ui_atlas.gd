extends RefCounted

const Characters=preload("res://scripts/character_catalog.gd")
# Texture, top-left margins, bottom-right margins and preferred scale.
const PATCHES={
	"deck":[preload("res://art/ui/panels/deck.png"),Vector2(472,108),Vector2(663,86),.64],
	"stage":[preload("res://art/ui/panels/stage.png"),Vector2(131,58),Vector2(131,58),.32],
	"hp_left":[preload("res://art/ui/panels/hp_left.png"),Vector2(89,126),Vector2(397,96),.42],
	"hp_right":[preload("res://art/ui/panels/hp_right.png"),Vector2(397,126),Vector2(89,96),.42],
	"gold":[preload("res://art/ui/panels/gold.png"),Vector2(125,95),Vector2(125,95),.48],
	"steel":[preload("res://art/ui/panels/steel.png"),Vector2(128,94),Vector2(128,94),.24],
	"teal":[preload("res://art/ui/panels/teal.png"),Vector2(107,88),Vector2(107,88),.24],
	"inset":[preload("res://art/ui/panels/inset.png"),Vector2(107,88),Vector2(107,88),.22],
	"library":[preload("res://art/ui/panels/library.png"),Vector2(314,131),Vector2(165,100),.76],
}
var textures={
	"health":preload("res://art/ui/stats/health.png"),
	"attack":preload("res://art/ui/stats/attack.png"),
	"range":preload("res://art/ui/stats/range.png"),
	"speed":preload("res://art/ui/stats/speed.png"),
	"interval":preload("res://art/ui/stats/interval.png"),
	"light_armor":preload("res://art/ui/stats/light_armor.png"),
	"heavy_armor":preload("res://art/ui/stats/heavy_armor.png"),
	"save":preload("res://art/ui/stats/save.png"),
	"role":preload("res://art/ui/stats/role.png"),
	"pause":preload("res://art/ui/keys/pause.png"),
	"resume":preload("res://art/ui/keys/resume.png"),
	"settings":preload("res://art/ui/keys/settings.png"),
	"clock":preload("res://art/ui/keys/clock.png"),
	"coins":preload("res://art/ui/keys/coins.png"),
	"population":preload("res://art/ui/keys/population.png"),
	"logo":preload("res://art/ui/brand/logo.png"),
	"start":preload("res://art/ui/brand/start.png"),
	"sign":preload("res://art/ui/panels/sign.png"),
	"gear":preload("res://art/ui/icons/gear.png"),
	"exit":preload("res://art/ui/icons/exit.png"),
	"back":preload("res://art/ui/icons/back.png"),
	"home":preload("res://art/ui/icons/home.png"),
	"blue":preload("res://art/ui/icons/blue.png"),
	"red":preload("res://art/ui/icons/red.png"),
	"horn":preload("res://art/ui/icons/horn.png"),
	"helmet":preload("res://art/ui/icons/helmet.png"),
	"coin":preload("res://art/ui/icons/coin.png"),
	"income":preload("res://art/ui/icons/income.png"),
	"check":preload("res://art/ui/icons/check.png"),
	"lock":preload("res://art/ui/icons/lock.png"),
}

func _init():
	for i in Characters.SETS.size():
		textures["skill_%d"%i]=Characters.SETS[i].skill

func patch(canvas,key:String,rect:Rect2,tint=Color.WHITE):
	var data=PATCHES[key]
	var source=Rect2(Vector2.ZERO,data[0].get_size())
	var scale:float=minf(data[3],minf(rect.size.x/(data[1].x+data[2].x+1.),rect.size.y/source.size.y))
	# Uniform pixel density for corners, even when the panel's aspect ratio changes.
	canvas.draw_set_transform(rect.position,0.,Vector2.ONE*scale)
	RenderingServer.canvas_item_add_nine_patch(canvas.get_canvas_item(),Rect2(Vector2.ZERO,rect.size/scale),
		source,data[0].get_rid(),data[1],data[2],RenderingServer.NINE_PATCH_STRETCH,
		RenderingServer.NINE_PATCH_STRETCH,true,tint)
	canvas.draw_set_transform(Vector2.ZERO)
