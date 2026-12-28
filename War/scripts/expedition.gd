extends RefCounted
const Tower=preload("res://scripts/tower.gd")
const Regions=Tower.Regions
var offset=0.
var target=0.
var origin=0.
var anchor=0.
var tracking=false
var dragged=false
var route
var area=0
var current=1

func enter(t):
	route=Regions.region(t.page)
	tracking=false
	dragged=false
	current=t.selected_on_page()
	select_area(t,Regions.area_for(route,(current-1)%Tower.STAGES.size()))
	offset=target

func select_area(t,index):
	if index<0 or index>=route.areas.size():return
	area=index
	var first=route.areas[index].start+t.page*Tower.STAGES.size()+1
	var last=(route.areas[index+1].start if index+1<route.areas.size() else route.pins.size())+t.page*Tower.STAGES.size()
	current=clampi(t.level,first,last if t.free_select else maxi(first,mini(last,t.unlocked)))
	target=route.areas[index].camera

func update(_t,dt):
	if not tracking:offset=move_toward(offset,target,dt*maxf(130.,absf(target-offset)*10.))

func consume(ui,e):
	var t=ui.game.tower
	if e is InputEventMouseMotion and tracking:
		var dx=origin-e.position.x
		if absf(dx)>6:dragged=true
		if dragged:offset=clampf(anchor+dx,0.,Regions.terrain(route,area).width-1600.)
		return true
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if not e.pressed:
				if not tracking:return false
				tracking=false
				if dragged:
					var dx=origin-e.position.x
					if absf(dx)>90:select_area(t,area+(1 if dx>0 else -1))
				else:
					var key=ui.at(e.position)
					if key is String:ui.game.handle(key)
				return true
			if e.position.y>112 and e.position.y<782:
				origin=e.position.x
				anchor=offset
				dragged=false
				tracking=true
				return true
		if not e.pressed or e.button_index not in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:return false
	elif not (e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT,KEY_RIGHT]):return false
	var next=(e.button_index==MOUSE_BUTTON_WHEEL_DOWN) if e is InputEventMouseButton else e.keycode==KEY_RIGHT
	ui.game.handle("area_%d"%(area+(1 if next else -1)))
	return true

func road(ui,a,b,bend,open,guide:=false):
	var motion=ui.game.transition
	var start=motion.delay_at(a.x)
	var finish=motion.delay_at(b.x)
	var amount=smoothstep(minf(start,finish)-.05,maxf(start,finish)+.18,motion.arrival)
	if amount<=0.:return
	var dots=PackedVector2Array()
	var n=maxi(3,roundi(a.distance_to(b)/21.))
	for j in n+1:
		var u=float(j)/n
		if start>finish:u=maxf(1.-amount,u)
		else:u=minf(amount,u)
		var p=a.lerp(b,u)+bend*(4*u*(1.-u))
		if dots.is_empty() or dots[-1]!=p:dots.append(p)
	if dots.size()<2:return
	if not open:
		ui.draw_polyline(dots,Color("5436274d"),8,true)
	else:
		ui.draw_polyline(dots,Color("58290977"),15,true)
		ui.draw_polyline(dots,Color("ffe3a4df"),10,true)
	for j in dots.size()-1:
		var p=dots[j]
		ui.draw_circle(p,5.5,Color("482214b3" if open else "302217c9"),true,-1,true)
		ui.draw_circle(p-Vector2(0,1),3.75,Color("ad5832" if open else "fbeac9"),true,-1,true)

	if open and guide and amount>.99:
		var phase=fposmod(Time.get_ticks_msec()*.00033,1.)
		for j in 4:
			var u=phase-.053*j
			if u<.15 or u>.84:continue
			var p=a.lerp(b,u)+bend*(4.*u*(1.-u))
			var alpha=sin(PI*(u-.15)/.69)*(1.-j*.22)
			ui.draw_circle(p,9.,Color("ffe090",alpha*.49),true,-1,true)
			ui.draw_circle(p,4.,Color("fffbe0",alpha),true,-1,true)

func banner(ui,p,now):
	var q=p+Vector2(0,-33)
	ui.draw_line(q,q-Vector2(0,71),ui.COAL,7,true)
	ui.draw_line(q,q-Vector2(0,71),ui.COPPER,3,true)
	var wave=sin(now*3.)*4.
	var cloth=[q+Vector2(2,-67),q+Vector2(40,-65+wave),q+Vector2(74,-70+wave),q+Vector2(59,-50+wave),q+Vector2(74,-29+wave),q+Vector2(36,-23+wave),q+Vector2(2,-26)]
	ui.draw_colored_polygon(cloth,ui.CLAY)
	ui.draw_polyline(cloth+[cloth[0]],ui.COAL,3.,true)
	ui.draw_polyline([cloth[0]+Vector2(1,4),cloth[1]+Vector2(0,4),cloth[2]+Vector2(-6,5)],Color("ffaf70"),2,true)
	ui.paw(q+Vector2(29,-44+wave),17.,ui.PEARL)
	ui.tack(q-Vector2(0,73),5.)

func paint(ui):
	var t=ui.game.tower
	var base=t.page*Tower.STAGES.size()+1
	var delta=Vector2(roundf(offset),0)
	var now=Time.get_ticks_msec()*.001
	var scene=Regions.terrain(route,area)
	ui.draw_texture_rect_region(scene.texture,Rect2(-delta,Vector2(scene.width,900)),scene.source,Color(.97,.94,.90))
	var hovered=-1
	var pins=route.pins
	for i in pins.size()-1:
		if Regions.terrain(route,Regions.area_for(route,i))!=scene or Regions.terrain(route,Regions.area_for(route,i+1))!=scene:continue
		road(ui,pins[i]-delta,pins[i+1]-delta,route.bends[i],t.can_play(base+i+1),base+i+1==t.unlocked)
	for i in (38 if ui.game.land.ambience else 0):
		var p=Vector2(fposmod(i*197.+sin(i+now*.8)*26.-offset,1640.)-20.,fmod(i*89.+now*(22.+i%7*5.),940.)-20.)
		if scene.key=="forge":
			p.y=900.-p.y
			p.x+=cos(i+now*1.7)*14.
			ui.draw_line(p,p+Vector2(2.,-4.-i%4),Color("ffbd52",.68+.29*sin(now*3.+i)),2.4,true)
		elif scene.key=="aerie":
			p.x=fposmod(p.x+now*47.,1640.)-20.
			var v=Vector2.from_angle(i+now*.91)*4.
			ui.draw_line(p-v,p+v,Color("fff5a8db"),3.,true)
		elif scene.key=="meadow":
			var v=Vector2.from_angle(i+now*1.4)*3.8
			ui.draw_line(p-v,p+v,Color("ffc6e1cb"),3.5,true)
		else:ui.draw_circle(p,1.8+i%3,Color("ffffffbb"),true,-1,true)
	for i in pins.size():
		if Regions.terrain(route,Regions.area_for(route,i))!=scene:continue
		var p=pins[i]-delta
		if p.x < -75 or p.x>1675:continue
		var motion=ui.game.transition
		p.y-=roundf(41.*motion.settle(motion.delay_at(p.x)+i*.009,.34))
		var level=base+i
		var open=t.can_play(level)
		var cleared=level<t.unlocked
		var active=level==t.unlocked
		var r=Rect2(p-Vector2(69,41),Vector2(138,122))
		var hot=r.has_point(ui.mouse) and not tracking and not ui.game.settings_open
		if hot:hovered=level
		if open:ui.boxes["level_%d_pin"%level]=r
		if active:
			banner(ui,p,now)
			ui.draw_circle(p,48+sin(now*3)*3,Color("fff4bcb3"),true,-1,true)
			ui.draw_arc(p,47+sin(now*3)*3,0,TAU,48,Color("fff5dd"),2.,true)
		var radius=36 if active else 30
		ui.round_key(p,radius,ui.LEATHER if open else Color("59493c"),hot)
		if open and (hot or level==current):ui.draw_arc(p,radius+3,0,TAU,48,ui.AQUA,3,true)
		if open:
			ui.label(p.x,p.y+9,str(level),25 if level<100 else 19,ui.PEARL,true,true,3)
			if cleared:ui.check_mark(p+Vector2(21,-22))
		else:
			ui.label(p.x,p.y+8,str(level),22 if level<100 else 18,Color("e1ccb1"),true,true,3)
			ui.draw_circle(p+Vector2(25,-22),16,ui.COAL,true,-1,true)
			ui.padlock(p+Vector2(25,-22),Color("e5c49b"))
		var stage=Tower.stage(level)
		if stage.has("encounter") or stage.has("capacity"):
			var special="突袭" if stage.has("capacity") else ("首领" if stage.encounter=="boss" else "精英")
			var badge=Rect2(p.x-71,p.y-51,59,30)
			ui.plate(badge,Color("87382a") if special=="首领" else ui.TIMBER,7.,2.)
			ui.label(p.x-42,p.y-29,special,17,ui.GOLD,true)
		var tag=Rect2(p.x-67,p.y+radius+4,134,34)
		if open:ui.sheet(tag,9.,hot)
		else:ui.cut(tag,10.,Color("48382ef5"),Color("32241ef5"))
		ui.label(p.x,tag.position.y+24,Tower.stage(level).title,20,ui.SEPIA if open else ui.DIM,true)
	# Chapter seals distinguish terrain without recolouring the shared frame.
	ui.plate(Rect2(197,68,241,45),ui.TIMBER,12.,3.)
	var passed=clampi(t.unlocked-1-t.page*Tower.STAGES.size(),0,Tower.STAGES.size())
	for i in Tower.STAGES.size():
		var q=Vector2(224+i*37,95)
		if i<passed:ui.paw(q,11.,ui.PEARL)
		else:
			ui.draw_circle(q,7,ui.COAL,true,-1,true)
			ui.draw_arc(q,7,0,TAU,16,ui.BRONZE,1.5,true)
	ui.sprite_button("world","back",Rect2(23,14,72,72))
	ui.plaque(Rect2(171,18,294,68))
	ui.label(318,63,"%s  ·  %s 区"%[route.name,String.chr(65+area)],26,ui.SEPIA,true)
	for d in [-1,1]:
		var index=area+d
		if index<0 or index>=route.areas.size():continue
		var p=Vector2(318+d*184,52)
		var hit=Rect2(p-Vector2(30,31),Vector2(60,62))
		ui.boxes["area_%d"%index]=hit
		var hot=hit.has_point(ui.mouse) and not ui.game.settings_open
		ui.round_key(p,27.,ui.LEATHER,hot)
		ui.draw_polyline([p+Vector2(-5*d,-11),p+Vector2(6*d,0),p+Vector2(-5*d,11)],ui.PEARL,5,true)
	ui.plate(Rect2(1228,20,254,59),ui.TIMBER,16.)
	ui.paw(Vector2(1261,51),18.,ui.PEARL)
	ui.label(1368,59,"自由选关" if t.free_select else "已通关  %d  关"%(t.unlocked-1),23,ui.PEARL,true)
	ui.sprite_button("settings","gear",Rect2(1500,14,72,72))
	var info=hovered if hovered>0 else current
	var data=Tower.stage(info)
	var entrance=Vector2(0,roundf(83.*ui.game.transition.settle(.26,.32)))
	ui.draw_set_transform(entrance)
	ui.board(Rect2(26,781,1548,107))
	ui.sheet(Rect2(55,803,1157,63),11.)
	ui.label(80,844,"第 %d 关   %s"%[info,data.title],26,ui.SEPIA)
	ui.label(520,842,data.style,21,ui.TIMBER)
	if not t.can_play(info):ui.label(980,842,"通关第 %d 关解锁"%(info-1),21,ui.TIMBER,true)
	else:
		ui.icon(0,872,818,34)
		ui.label(918,843,"敌军起始金币  %d"%Tower.funds(info),22,ui.SEPIA)
	if t.can_play(current):
		ui.primary("level_%d"%current,Rect2(1240,800,300,67),"备战第 %d 关"%current)
	else:ui.label(1390,841,"通关前一区域后开放",23,ui.DIM,true)
	ui.draw_set_transform(Vector2.ZERO)
	var key="level_%d"%current
	if ui.boxes.has(key):ui.boxes[key].position+=entrance
