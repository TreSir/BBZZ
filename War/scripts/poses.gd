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

static func sample(first:int,last:int,progress:float)->int:
	return first+clampi(int(progress*(last-first)),0,last-first-1)
