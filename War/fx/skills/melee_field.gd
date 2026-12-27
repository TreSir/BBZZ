extends RefCounted
# A contact is pinned to the hit, a wind-up to the interpolated attacker.
const Atlas=preload("res://fx/skills/melee.tres")
const Sheet=preload("res://fx/skills/melee.png")
const Rules=preload("res://scripts/battle.gd")
const TINT={
	"frost":Color("48ccff"),"fury":Color("ff7827"),"bash":Color("ffb13e"),
	"rend":Color("52d9ff"),"parry":Color("63ffd9"),"drain":Color("49f6b2")
}

static func windup(c,actor,s:Rules.Soldier,u:float):
	var key:String
	var offset:Vector2
	var size:float
	match s.type:
		0:
			if not s.shield_bash:return
			key="brace"
			size=.75
			offset=Vector2(26.+16.*smoothstep(.6,1.,u),-36.)
		3:
			key="kindle" if s.evo else "focus"
			size=1.14 if s.evo else .95
			# The leading fist stays below the chin until the final lunge.
			var lift=smoothstep(.24,.79,u)
			var fall=smoothstep(.79,1.,u)
			offset=Vector2(49.+6.*lift+10.*fall,-26.-21.*lift+10.*fall)*actor.grow
		10:
			var prey=s.target.get_ref() if s.target else null
			if not prey or prey.hp>prey.cap*.4:return
			key="hunt"
			size=.62
			offset=Vector2(32.+22.*u,-42.+11.*u)
		_:return
	Atlas.paint(c,Sheet,key,actor.position+offset*Vector2(s.dir,1.),s.dir,u,Vector2.ONE*size)

# Choose once per impact. Keep the leading blow at full scale, taper the
# repeated ones nearby without changing the number or timing of the hits.
static func size_for(kind:String,point:Vector2,effects:Array,crowded:bool)->float:
	var base:=.84 if kind=="saber" else 1.
	if not crowded and effects.size()<14:return base
	var heavy=kind=="frost" or kind=="fury"
	if not heavy:base*=.82
	for e in effects:
		if e[0]!=kind or e[3]<.35*e[4]:continue
		if point.distance_squared_to(e[1])<(12000. if heavy else 4800.):
			return base*(.72 if heavy else .68)
	return base

static func ground(c,effects,alpha:float,camera:float):
	for e in effects:
		var kind=e[0]
		if kind!="frost" and kind!="fury":continue
		if absf(e[1].x-camera-800.)>1040.:continue
		var u=1.-(e[3]-alpha)/e[4]
		if u>=0. and u<1.:Atlas.paint(c,Sheet,"frost_floor" if kind=="frost" else "fury_floor",e[1],e[6],u,Vector2.ONE*e[7])

static func front(game,k:String,p:Vector2,u:float,side:int,value,subject,size:float):
	if u<0. or u>=1.:return
	var center=p
	match k:
		"frost","fury":center.y-=36.
		"drain":
			if not subject or subject.dead:return
			p=Vector2(subject.x,subject.y-38.)
			center=p
		"guard":
			Atlas.paint(game.fx,Sheet,"strike",p-Vector2(0,48),-side,u,Vector2.ONE*1.26)
			return
	Atlas.paint(game.fx,Sheet,k,p,side,u,Vector2.ONE*size)
	if TINT.has(k):
		var pulse=sin(PI*u)*.53 if k=="drain" else .8*(1.-smoothstep(.04,.52,u))
		game.spell_lights.cast(center,TINT[k],pulse*size)
	if value>=56 and size>.7 and k!="rend" and u<.86:
		game.ui.number(game.fx,center-Vector2(22.,36.+32.*u),str(value),1.-u/.86)
