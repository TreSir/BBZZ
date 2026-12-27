extends RefCounted

# Area starts are local pin indices in this region. Camera positions use design pixels.
# Each area chooses its own backdrop. Consecutive areas with the same backdrop pan together.
const ATLAS=preload("res://art/ui/world/terrain.png")
const SHEET=preload("res://art/ui/world/regions.png")
const LANDS=preload("res://art/scenes/realms/cartography.png")
const SCENES={
	"snow":{"texture":ATLAS,"source":Rect2(0,0,1261,622),"width":2180.,"key":"snow"},
	"meadow":{"texture":ATLAS,"source":Rect2(0,625,1261,622),"width":2180.,"key":"meadow"},
	"forge":{"texture":LANDS,"source":Rect2(1,1,1252,624),"width":2180.,"key":"forge"},
	"aerie":{"texture":LANDS,"source":Rect2(1,629,1252,624),"width":2180.,"key":"aerie"},
}
const ROUTES=[
	{"name":"雪岭关隘","sprite":Rect2(0,0,716,525),
	"areas":[{"start":0,"scene":"snow","camera":0.},{"start":3,"scene":"snow","camera":580.}],
	"pins":[Vector2(393,670),Vector2(539,469),Vector2(922,545),Vector2(1280,386),Vector2(1500,642),Vector2(1844,361)],
	"bends":[Vector2(30,-16),Vector2(-22,66),Vector2(17,-53),Vector2(100,-47),Vector2(67,17)]},
	{"name":"春风谷地","sprite":Rect2(720,0,728,525),
	"areas":[{"start":0,"scene":"meadow","camera":0.},{"start":3,"scene":"meadow","camera":580.}],
	"pins":[Vector2(310,669),Vector2(436,363),Vector2(817,492),Vector2(1192,370),Vector2(1445,583),Vector2(1803,357)],
	"bends":[Vector2(-80,3),Vector2(25,-39),Vector2(-30,-68),Vector2(-16,78),Vector2(62,24)]},
	{"name":"熔火要塞","sprite":Rect2(0,527,716,559),
	"areas":[{"start":0,"scene":"forge","camera":0.},{"start":3,"scene":"forge","camera":580.}],
	"pins":[Vector2(421,691),Vector2(609,373),Vector2(914,487),Vector2(1240,596),Vector2(1453,408),Vector2(1763,267)],
	"bends":[Vector2(34,12),Vector2(18,46),Vector2(-11,68),Vector2(29,28),Vector2(-13,-46)]},
	{"name":"云端天塔","sprite":Rect2(720,527,728,559),
	"areas":[{"start":0,"scene":"aerie","camera":0.},{"start":3,"scene":"aerie","camera":580.}],
	"pins":[Vector2(384,687),Vector2(608,373),Vector2(881,485),Vector2(1250,607),Vector2(1383,367),Vector2(1820,269)],
	"bends":[Vector2(64,48),Vector2(-23,43),Vector2(17,70),Vector2(-95,-54),Vector2(28,19)]}
]

static func region(page:int):
	return ROUTES[page%ROUTES.size()]

static func area_for(route,local:int):
	var i=0
	while i+1<route.areas.size() and route.areas[i+1].start<=local:i+=1
	return i

static func terrain(route,index:int):
	return SCENES[route.areas[index].scene]
