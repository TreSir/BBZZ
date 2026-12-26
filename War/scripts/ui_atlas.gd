extends RefCounted

const Characters=preload("res://scripts/character_catalog.gd")
# Frames and controls are drawn by skin.gd. Only load painted content here.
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
	"clock":preload("res://art/ui/keys/clock.png"),
	"coins":preload("res://art/ui/keys/coins.png"),
	"population":preload("res://art/ui/keys/population.png"),
	"logo":preload("res://art/ui/brand/logo.png"),
	"blue":preload("res://art/ui/icons/blue.png"),
	"red":preload("res://art/ui/icons/red.png"),
	"horn":preload("res://art/ui/icons/horn.png"),
	"helmet":preload("res://art/ui/icons/helmet.png"),
	"coin":preload("res://art/ui/icons/coin.png"),
	"income":preload("res://art/ui/icons/income.png"),
	"check":preload("res://art/ui/icons/check.png"),
}

func _init():
	for i in Characters.SETS.size():
		textures["skill_%d"%i]=Characters.SETS[i].skill
