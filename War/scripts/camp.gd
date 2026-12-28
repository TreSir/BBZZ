extends RefCounted

var age=0.
var pulse=0.
var panel=Rect2()
var last=-1

var spot=ColorRect.new()

const Art=preload("res://scripts/unit_art.gd")
const VIEW=Rect2(1139,97,264,72)
const PORTRAIT=60.
const PITCH=66.
const CAPACITY=4
const DWELL=2.
var sign=Art.new()
var strip=Art.new()
var level_id=-1
var stage_title=""
var enemies=[]
var hover_id=-1
var offset=0.
var goal=0.
var direction=1
var wait=DWELL
var snapping=false
var tracking=false
var dragging=false
var anchor=0.
var origin=0.

func setup(ui):
	sign.name="EnemyBriefing"
	sign.z_index=-1
	sign.hide()
	sign.draw.connect(paint_sign.bind(sign,ui.GOLD))
	ui.add_child(sign)
	var clip=Control.new()
	clip.name="EnemyViewport"
	clip.position=VIEW.position
	clip.size=VIEW.size
	clip.clip_contents=true
	clip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sign.add_child(clip)
	clip.add_child(strip)
	strip.draw.connect(paint_strip)
	spot.name="StageLight"
	spot.z_index=-29
	spot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	spot.size=Vector2(580,382)
	spot.position=Vector2(963,178)
	spot.material=ShaderMaterial.new()
	spot.material.shader=preload("res://fx/showcase.gdshader")
	spot.hide()
	ui.add_child(spot)

func update_showcase(ui):
	var id=ui.preview
	spot.visible=id>=0 and ui.models.has(id) and ui.displayed==id
	if not spot.visible:return
	spot.material.set_shader_parameter("hero",id)
	spot.material.set_shader_parameter("pigment",ui.accent(id))
	spot.material.set_shader_parameter("clock",age)
	spot.material.set_shader_parameter("opening",1.-pulse/.68)

func enter():
	level_id=-1
	cancel()
	age=0.
	last=-1

func advance(dt,unit):
	age+=dt
	pulse=maxf(0.,pulse-dt)
	if last!=unit:
		pulse=.68
		last=unit

func glint(ui,p,k):
	if k<.02:return
	ui.draw_circle(p,k*9,Color("ffcd6944"),true,-1,true)
	for v in [Vector2(7,0),Vector2(0,11)]:
		ui.draw_line(p-v*k,p+v*k,Color("fff6bd",k),1.9,true)

func scenery(ui,terrain):
	# Light drifts around the showcase, away from the card labels.
	for i in 26:
		var life=fmod(age*(.087+.013*(i%6))+i*.618,1.)
		var x=980+i*157%590+20*sin(i+age*1.5)
		var p=Vector2(x,188+life*441.)
		var col=Color("ffd1d0" if terrain=="meadow" else "fffaff",sin(life*PI)*.75)
		if terrain=="forge":
			p.y=625.-life*435.
			ui.draw_line(p,p+Vector2(2,-5),Color("ffad46",col.a),2.2,true)
		elif terrain=="aerie":glint(ui,p,.62*sin(life*PI))
		elif terrain=="meadow":
			var v=Vector2.from_angle(i+age*2.2)*4.
			ui.draw_line(p-v,p+v,col,4.,true)
		else:ui.draw_circle(p,1.+i%3,col,true,-1,true)
	if last<0:return
	for i in 15:
		var t=fmod(age*.46+i*.419,1.)
		var x=1253+sin(i*3.72+age*.5)*200
		var p=Vector2(x,545.-t*(95.+i%6*28.))
		glint(ui,p,sin(t*PI)*(.21+pulse*.49))
	glint(ui,Vector2(1158,609),pow(maxf(0.,cos(age*2.5)),9))

func limit():
	return maxi(0,enemies.size()-CAPACITY)*PITCH

func view():
	return Rect2(VIEW.position+sign.position,VIEW.size)

func cancel():
	snapping=dragging
	tracking=false
	dragging=false
	goal=roundf(offset/PITCH)*PITCH
	wait=DWELL

func scroll(dt,ui):
	var end=limit()
	if end<=0 or tracking or ui.legion.opened or ui.presets_open:return
	if view().has_point(ui.mouse):
		wait=DWELL
		if ui.game.touch.pointer>=0 or not snapping:return
	if offset!=goal:
		offset=lerpf(offset,goal,1.-exp(-dt*10.))
		if absf(goal-offset)<.5:
			offset=goal
			snapping=false
		return
	wait-=dt
	if wait>0:return
	if offset>=end:direction=-1
	elif offset<=0:direction=1
	snapping=false
	goal=offset+direction*PITCH
	wait=DWELL

func consume(ui,e):
	if not e is InputEventMouse:return false
	if tracking:
		if e is InputEventMouseMotion:
			if limit()>0 and absf(e.position.x-anchor)>7.:dragging=true
			if dragging:
				offset=clampf(origin+anchor-e.position.x,0.,limit())
				ui.suppress_hover()
		elif e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			cancel()
		return true
	if not e is InputEventMouseButton or not e.pressed or not view().has_point(e.position):return false
	if e.button_index==MOUSE_BUTTON_LEFT:
		ui.clear_hover()
		tracking=true
		anchor=e.position.x
		origin=offset
		wait=DWELL
	elif limit()>0 and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
		direction=1 if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_RIGHT] else -1
		offset=clampf(roundf(offset/PITCH)*PITCH+direction*PITCH,0.,limit())
		cancel()
		ui.clear_hover()
	else:return false
	return true

func portrait_rect(i):
	var start=(VIEW.size.x-mini(CAPACITY,enemies.size())*PITCH)*.5
	return Rect2(start+i*PITCH+(PITCH-PORTRAIT)*.5-roundf(offset),6,PORTRAIT,PORTRAIT)

func briefing(ui,data,level):
	if level_id!=level:
		level_id=level
		stage_title=data.title
		enemies.clear()
		for k in data.plan:
			if not enemies.has(k):enemies.append(k)
		offset=0.
		direction=1
		cancel()
	var t=minf(1.,age/.46)-1.
	var dy=roundf(-104.*t*t*(2.5*-t-1.5))
	panel=Rect2(985,25+dy,442,158)
	sign.position.y=dy
	var window=view()
	hover_id=-1
	for i in enemies.size():
		var hit=portrait_rect(i)
		hit.position+=window.position
		hit=hit.intersection(window)
		if not hit.has_area():continue
		ui.boxes["intel_%d"%enemies[i]]=hit
		if hit.has_point(ui.mouse) and not dragging and not ui.game.settings_open:hover_id=enemies[i]
	sign.queue_redraw()
	strip.queue_redraw()

func paint_strip():
	for i in enemies.size():
		var r=portrait_rect(i)
		if r.end.x>=0 and r.position.x<VIEW.size.x:strip.portrait_frame(r,enemies[i]==hover_id,enemies[i])

func paint_sign(ui,gold):
	for x in [1022,1390]:
		ui.draw_line(Vector2(x,-14),Vector2(x,43),ui.COAL,14,true)
		ui.draw_line(Vector2(x,-14),Vector2(x,43),ui.BRONZE,10,true)
		for i in 7:ui.draw_line(Vector2(x-5,i*8-3),Vector2(x+5,i*8-9),ui.COPPER,3,true)
	ui.plate(Rect2(985,25,442,158),ui.LEATHER,19.,5.)
	ui.recess(Rect2(995,35,422,138),13.)
	ui.sheet(Rect2(997,36,418,55),10.)
	ui.label(1263,75,stage_title,31,ui.SEPIA,true)
	for d in [-1,1]:
		var p=Vector2(1263+99*d,64)
		ui.draw_line(p,p+Vector2(d*29,0),ui.BRONZE,2.,true)
		ui.draw_colored_polygon([p+Vector2(-5,0),p+Vector2(0,-5),p+Vector2(5,0),p+Vector2(0,5)],ui.BRONZE)
	# A red pennant is pinned across the top rail.
	var flag=[Vector2(1008,24),Vector2(1120,24),Vector2(1120,96),Vector2(1064,110),Vector2(1008,96)]
	ui.draw_polyline(flag+[flag[0]],ui.COAL,7.,true)
	ui.draw_polygon(flag,[Color("bc3925"),Color("dc5b3b"),Color("992517"),Color("b33c24"),Color("8e211b")])
	ui.draw_polyline([Vector2(1013,30),Vector2(1013,92),Vector2(1064,104),Vector2(1115,92),Vector2(1115,30)],gold,2,true)
	ui.label(1064,73,"第 %d 关"%level_id,23 if level_id<100 else 19,ui.PEARL,true,true,3)
	ui.tack(Vector2(1022,32),6.)
	ui.tack(Vector2(1106,32),6.)
	ui.tack(Vector2(1399,63),5.)
	glint(ui,Vector2(1104,30),pow(maxf(0.,cos(age*2.)),10))
	ui.art("role",Rect2(1018,116,33,33))
	ui.label(1083,144,"敌军",23,ui.PAPER,true)
	ui.draw_line(Vector2(1129,107),Vector2(1129,160),ui.BRONZE,1.6)
