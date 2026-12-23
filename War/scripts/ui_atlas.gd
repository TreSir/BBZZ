extends RefCounted

# Shared artwork only. Labels, selection, timers and hit testing belong to the UI.
const BRAND=preload("res://art/ui/brand.png")
const PANELS=preload("res://art/ui/panels.png")
const ICONS=preload("res://art/ui/icons.png")
const DECK=preload("res://art/ui/deck.png")
const GAUGES=preload("res://art/ui/gauges.png")
const KEYS=preload("res://art/ui/keys.png")
const ABILITIES=preload("res://art/ui/abilities.png")
# Each skill uses the same index as its unit. Stats are independent of unit order.
const SKILL_X=[18,287,563,837,1113,1384]
const REGIONS={
	"health":[ABILITIES,Rect2(20,582,268,249)],
	"attack":[ABILITIES,Rect2(290,571,260,260)],
	"range":[ABILITIES,Rect2(558,569,279,265)],
	"speed":[ABILITIES,Rect2(837,570,280,257)],
	"interval":[ABILITIES,Rect2(1147,570,214,260)],
	"light_armor":[ABILITIES,Rect2(22,843,249,263)],
	"heavy_armor":[ABILITIES,Rect2(284,841,284,264)],
	"save":[ABILITIES,Rect2(581,852,242,246)],
	"role":[ABILITIES,Rect2(1115,850,268,245)],
	"pause":[KEYS,Rect2(58,51,412,424)],
	"resume":[KEYS,Rect2(557,51,412,424)],
	"settings":[KEYS,Rect2(1061,51,414,424)],
	"clock":[KEYS,Rect2(55,564,411,420)],
	"coins":[KEYS,Rect2(555,610,417,314)],
	"population":[KEYS,Rect2(1088,562,375,419)],
	"logo":[BRAND,Rect2(90,10,1072,563)],
	"start":[BRAND,Rect2(186,598,880,626)],
	"sign":[PANELS,Rect2(777,0,749,382)],
	"gear":[ICONS,Rect2(38,37,290,291)],
	"exit":[ICONS,Rect2(398,37,290,291)],
	"back":[ICONS,Rect2(758,37,290,291)],
	"home":[ICONS,Rect2(1117,37,294,291)],
	"blue":[ICONS,Rect2(22,373,320,335)],
	"red":[ICONS,Rect2(384,373,320,335)],
	"horn":[ICONS,Rect2(720,358,368,370)],
	"helmet":[ICONS,Rect2(1103,369,321,336)],
	"coin":[ICONS,Rect2(32,752,300,310)],
	"income":[ICONS,Rect2(378,739,328,326)],
	"check":[ICONS,Rect2(749,750,305,310)],
	"lock":[ICONS,Rect2(1120,742,288,320)]
}
# Source margins in atlas pixels. Keep the center housing intact by joining
# two mirrored nine-patches there, stretching only the plain rails on either side.
const PATCHES={
	"deck":[DECK,Rect2(0,214,2172,336),Vector2(472,108),Vector2(663,86),.64],
	"stage":[GAUGES,Rect2(478,12,1214,194),Vector2(131,58),Vector2(131,58),.32],
	"hp_left":[GAUGES,Rect2(219,232,866,308),Vector2(89,126),Vector2(397,96),.42],
	"hp_right":[GAUGES,Rect2(1085,232,866,308),Vector2(397,126),Vector2(89,96),.42],
	"gold":[PANELS,Rect2(20,438,736,245),Vector2(125,95),Vector2(125,95),.48],
	"steel":[PANELS,Rect2(780,438,736,245),Vector2(128,94),Vector2(128,94),.24],
	"teal":[PANELS,Rect2(20,732,730,266),Vector2(107,88),Vector2(107,88),.24],
	"inset":[PANELS,Rect2(805,732,708,266),Vector2(107,88),Vector2(107,88),.22],
	"library":[PANELS,Rect2(15,74,747,307),Vector2(314,131),Vector2(165,100),.76]
}
var textures={}

func patch(canvas,key:String,rect:Rect2,tint=Color.WHITE):
	var data=PATCHES[key]
	var scale:float=minf(data[4],minf(rect.size.x/(data[2].x+data[3].x+1.),rect.size.y/data[1].size.y))
	# Uniform pixel density for corners, even when the panel's aspect ratio changes.
	canvas.draw_set_transform(rect.position,0.,Vector2.ONE*scale)
	RenderingServer.canvas_item_add_nine_patch(canvas.get_canvas_item(),Rect2(Vector2.ZERO,rect.size/scale),
		data[1],data[0].get_rid(),data[2],data[3],RenderingServer.NINE_PATCH_STRETCH,
		RenderingServer.NINE_PATCH_STRETCH,true,tint)
	canvas.draw_set_transform(Vector2.ZERO)

func _init():
	for i in 10:
		var badge=AtlasTexture.new()
		badge.atlas=ABILITIES
		var col=i%5
		badge.region=Rect2(SKILL_X[col],13 if i<5 else 288,SKILL_X[col+1]-SKILL_X[col],274)
		badge.filter_clip=true
		textures["skill_%d"%i]=badge
	for key in REGIONS:
		var sprite=AtlasTexture.new()
		sprite.atlas=REGIONS[key][0]
		sprite.region=REGIONS[key][1]
		sprite.filter_clip=true
		textures[key]=sprite
