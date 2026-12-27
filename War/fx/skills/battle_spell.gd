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
const IMPACTS=preload("res://fx/skills/impacts.tres")
const SHEET=preload("res://fx/skills/impacts.png")
const FX_SCALE=Vector2.ONE/IMPACTS.RIG_SCALE
const BEAMS=["","arc_beam1","arc_beam2","arc_beam3"]
const ARC_KEYS=["","arc_1","arc_2","arc_3"]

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
	front.queue_redraw()
	return true

func paint(c,over):
	if not over:return
	var dt=clock-travel
	if dense and charged:
		if dt<0.:
			var f=clock/travel
			var tip=flight(f)
			halo(c,tip,Vector2.ONE*83.,Color(VIOLET,.8))
			trail(c,tip,flight(maxf(0.,f-.24)),20.,PINK)
			star(c,tip,42.,WHITE,clock*6.)
		elif landed and dt<.41:
			var a=1.-smoothstep(.12,.41,dt)
			var path=arc_path(source,marks[0],index,dt,32.)
			c.draw_polyline(path,Color(VIOLET,a),14.*a)
			c.draw_polyline(path,Color(ICE,a),6.*a)
			c.draw_polyline(path,Color(WHITE,a),2.3*a)
			halo(c,marks[0],Vector2.ONE*120.,Color(PINK,a))
			star(c,marks[0],69.*a,WHITE,.6)
		return
	if not branch:
		if charged and clock<.14:
			if crowded:IMPACTS.paint(c,SHEET,"arc_cast",source,1,clock/.14,FX_SCALE)
			else:cast(c,FIRE+clock,1.-clock/.14)
		if charged and dt<.10:comet_path(c,clock,clock/travel if dt<0. else 1.+dt*8.)
		elif not charged and dt<0.:
			var f=clock/travel
			var tip=flight(f)
			var tail=flight(maxf(0.,f-.25))
			halo(c,tip,Vector2.ONE*91.,Color(VIOLET,.87))
			trail(c,tip,tail,22.,VIOLET)
			trail(c,tip,tail,9.,PINK)
			star(c,tip,54.,PINK,clock*6.)
			star(c,tip,37.,WHITE,clock*6.)
	if not landed or dt<0.:return
	if charged:
		if crowded and index>0:
			# Map the baked midline onto the live endpoints. Short jumps also
			# contract across the beam, matching arc_path's displacement.
			var span:Vector2=marks[0]-source
			var length:=span.length()
			if dt*1.26<.57 and length>4.:
				var stretch:=Vector2(length/IMPACTS.BEAM_LENGTH[index],minf(1.,length/245.))
				IMPACTS.paint(c,SHEET,BEAMS[index],source+span*.5,1,dt*1.26/.57,stretch*FX_SCALE,span.angle())
			if dt*1.55<.73:IMPACTS.paint(c,SHEET,ARC_KEYS[index],marks[0],1,dt*1.55/.73,FX_SCALE)
		else:
			lightning(c,source,marks[0],dt*1.26,index,.91 if branch else .8)
			impact(c,marks[0],dt*1.55,index)
	else:
		var a=1.-smoothstep(0.,.19,dt)
		halo(c,marks[0],Vector2.ONE*108,Color(VIOLET,a))
		star(c,marks[0],72.*a,ICE,.45)
		star(c,marks[0],55.*a,WHITE,.45)
