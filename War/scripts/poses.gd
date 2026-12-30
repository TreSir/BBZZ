extends RefCounted
# Frame order shared by the editor bake and the battle renderer.
const CELL=Vector2i(320,256)
const COLS=10
const ROWS=16
const IDLE=0
const WALK=60
const ATTACK=80
const HURT=110
const FALL=118
const SPECIAL=134
const END=COLS*ROWS
const SIEGE_COLS=12
const SIEGE_END=SIEGE_COLS*ROWS
const CLIPS=["idle","walk","attack","hurt","fall"]
const START=[IDLE,WALK,ATTACK,HURT,FALL,SPECIAL,END]
const GOAT_ORIGIN=Vector2(162,205)
const GOAT_SCALE=.158
const GOAT_HEIGHT=949.
const GOAT_STRIDE=634.
const YETI_ORIGIN=Vector2(151,205)
const FOX_ORIGIN=Vector2(132,205)
const FOX_SCALE=.18
const YETI_SCALE=.18
const FALL_TIME=.64
const HURT_TIME=.32

# Crowd frames share the same timing markers. Size each atlas for its own silhouette.
const COMPANY={
	4:{"folder":"04_雪球鼠","cell":Vector2i(192,152),"origin":Vector2(99,118),"scale":0.16,"stride":427.,"idle":1.85},
	5:{"folder":"05_冰角鹿枪兵","cell":Vector2i(240,176),"origin":Vector2(115,135),"scale":0.19,"stride":402.,"idle":2.48},
	6:{"folder":"06_雪兔弓手","cell":Vector2i(192,176),"origin":Vector2(95,148),"scale":0.18,"stride":414.,"idle":3.},
	7:{"folder":"07_暗影鼬","cell":Vector2i(200,160),"origin":Vector2(90,144),"scale":0.19,"stride":314.,"idle":2.4},
	8:{"folder":"08_铃兰灵羊","cell":Vector2i(208,164),"origin":Vector2(113,138),"scale":0.18,"stride":317.,"idle":2.75},
	9:{"folder":"09_冰川巨象","cell":Vector2i(320,232),"origin":Vector2(148,201),"scale":0.26,"stride":320.,"idle":3.2},
	11:{"folder":"11_赤焰炮狸","cell":Vector2i(256,192),"origin":Vector2(125,151),"scale":0.19,"stride":360.,"idle":2.4},
	12:{"folder":"12_青鼓蛙师","cell":Vector2i(224,176),"origin":Vector2(112,141),"scale":0.17,"stride":420.,"idle":2.18},
	13:{"folder":"13_凝霜企鹅","cell":Vector2i(224,176),"origin":Vector2(104,140),"scale":0.18,"stride":340.,"idle":2.28},
	14:{"folder":"14_棘刺豪猪","cell":Vector2i(272,208),"origin":Vector2(126,166),"scale":0.19,"stride":355.,"idle":2.4},
	15:{"folder":"15_萤灯灵猫","cell":Vector2i(256,208),"origin":Vector2(117,168),"scale":0.18,"stride":603.,"idle":2.8},
}

# Socket points are indexed by frame, never by distance along the curve.
static func socket(path:Curve2D,phase:float,side:int,height:float)->Vector2:
	var frame=sample(0,path.point_count,phase)
	return path.get_point_position(frame)*Vector2(side,1.)*(height/600.)

static func columns(id:int)->int:
	return SIEGE_COLS if id==9 else COLS

static func sample(first:int,last:int,progress:float)->int:
	return first+clampi(int(progress*(last-first)),0,last-first-1)
