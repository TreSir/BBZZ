extends RefCounted
# One marked opponent per encounter. It replaces a regular paid recruit.
const BOSS_NAMES={"snow":"冰冠象王","meadow":"苍林象王","forge":"熔甲象王","aerie":"雷霆象王"}
const ELITE={"type":6,"hp":3.,"scale":1.32,"control":.65,"reach":660.,"radius":122.,"damage":45.,"interval":6.,"wind":1.6,"move":"穿云箭雨"}
const BOSS={"type":9,"hp":2.5,"scale":1.46,"control":.3,"reach":330.,"radius":154.,"damage":64.,"interval":5.,"wind":1.8,"move":"大地震击"}
const BREACH=850
var boss=false
var spec={}
var title=""
var unit
var phase=1
var center=Vector2.ZERO
var radius=0.
var wind=0.
var delay=0.
var flash=0.
var hit_count=0

func _init(kind,terrain):
	boss=kind=="boss"
	spec=BOSS if boss else ELITE
	title=BOSS_NAMES.get(terrain,"巨象之王") if boss else "精英神射手"

func promote(b,s):
	if unit or s.team!=1 or s.type!=spec.type:return
	unit=s
	s.rank_scale=spec.scale
	s.control_factor=spec.control
	s.cap=roundf(s.cap*spec.hp)
	s.hp=s.cap
	b.combat_event.emit("promote",unit,null,title)

func on_damage(b,s):
	if s!=unit:return
	if s.dead:
		wind=0.
		flash=0.
		if boss:b.towers[1]=maxi(0,b.towers[1]-BREACH)
		b.combat_event.emit("commander_down",s,null,BREACH if boss else 0)
	elif boss and phase==1 and s.hp<=s.cap*.5:
		phase=2
		s.speed_factor*=1.25
		s.strength*=1.2
		delay=minf(delay,1.)
		b.combat_event.emit("phase",s,null,phase)

func advance(b,dt):
	if not unit or unit.dead:return
	flash=maxf(0.,flash-dt)
	if wind>0.:
		wind=maxf(0.,wind-dt)
		if wind>0.:return
		flash=.32
		hit_count=0
		for victim in b.team[0]:
			if victim.dead or center.distance_to(Vector2(victim.x,victim.y))>radius:continue
			b.hurt(victim,spec.damage*unit.strength,unit,not boss)
			hit_count+=1
		delay=spec.interval if phase==1 else spec.interval*.66
		b.combat_event.emit("impact",unit,center,hit_count)
		return
	delay=maxf(0.,delay-dt)
	if delay>0. or unit.stun>0.:return
	# The archer targets the rear, the boss aims at the nearest advancing line.
	var target=null
	for ally in b.team[0]:
		if ally.dead or absf(unit.x-ally.x)>spec.reach:continue
		if not target or (ally.x>target.x if boss else ally.x<target.x):target=ally
	if not target:return
	center=Vector2(target.x,target.y)
	radius=spec.radius*(1.18 if phase==2 else 1.)
	wind=spec.wind
	b.combat_event.emit("warning",unit,center,radius)
