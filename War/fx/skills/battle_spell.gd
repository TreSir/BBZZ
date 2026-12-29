extends "res://fx/skills/star_chain.gd"
const Rules=preload("res://scripts/battle.gd")
const Owl=preload("res://scripts/owl.gd")
var caster
var target
var born=0.
var travel=0.
var landed=false
var branch=false
var charged=false
var index=0
var dense=false
var crowded=false

static func chest(unit):
	return Vector2(unit.x,unit.y-Rules.UNITS[unit.type].size*(.64 if unit.type==2 else .48))

func start(a,b,duration,now,order,crystal_point:=Vector2.ZERO):
	caster=a
	target=b
	born=now
	travel=duration
	branch=duration==0.
	index=order if branch else 3
	charged=branch or (b!=null and a.strike%3==0)
	landed=branch
	position=chest(a) if branch else Vector2(a.x,a.y)+Owl.GEM*Vector2(a.dir,1.)*(Rules.UNITS[2].size/Owl.HEIGHT)
	scale=Vector2.ONE*(.37 if charged else .29)
	source=Vector2.ZERO
	var end=chest(b) if b else crystal_point
	marks=PackedVector2Array([(end-position)/scale])
	hide()

func update(now,cam,sprites):
	var t=now-born
	var delay=.039*index if branch else 0.
	if t>travel+delay+(.53 if charged else .20):return false
	if not landed and target and target.dead:return false
	if t<delay or absf(position.x-cam-800.)>1320.:
		hide()
		return true
	show()
	if landed and charged:
		if branch:position=chest(caster)
		elif sprites.has(caster.id):
			var actor=sprites[caster.id]
			position=actor.position+actor.rig.staff.position*actor.rig.scale*actor.body.scale
	if target:marks[0]=(chest(target)-position)/scale
	clock=t-delay
	rear.queue_redraw()
	front.queue_redraw()
	return true

func paint(c,over):
	if not over:
		var dt_g=clock-travel
		if landed and charged and dt_g>=0. and dt_g<.45:
			var gi=vfx.item_for(c,false,"quake",4,0.0,-2)
			vfx.quad(gi,marks[0]+Vector2(0.,96.),145.,46.,VIOLET,dt_g/.45,0.0)
		return
	var dt=clock-travel
	if not branch:
		if charged and clock<.14:
			cast(c,FIRE+clock,1.-clock/.14)
		if charged and dt<.10:
			comet_path(c,clock,clock/travel if dt<0. else 1.+dt*8.)
		elif not charged and dt<0.:
			var f=clock/travel
			var spine=PackedVector2Array()
			for j in 8:spine.append(flight(maxf(0.,f-(7-j)*.04)))
			var bi=vfx.item_for(c,true,"beam",2,1.0,0)
			vfx.ribbon(bi,spine,20.,VIOLET,f,0.72)
			var oi=vfx.item_for(c,true,"lance",2,1.0,2)
			vfx.quad(oi,spine[-1],52.,52.,PINK,f,clock*6.)
	if not landed or dt<0.:return
	if charged:
		lightning(c,source,marks[0],dt*1.26,index,.91 if branch else .8)
		impact(c,marks[0],dt*1.55,index)
	else:
		var u=clampf(dt/.19,0.,1.)
		vfx.spark(c,true,marks[0],88.,ICE,u,.45)
