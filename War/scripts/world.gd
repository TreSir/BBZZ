extends RefCounted
const Regions=preload("res://scripts/regions.gd")
const Tower=preload("res://scripts/tower.gd")
const STRIDE=481.
var sea=ColorRect.new()
var pan=0.
var target=0.
var clock=0.
var tracking=false
var moved=false
var anchor=Vector2.ZERO
var start=0.
var count=0
var focus=0
var zoom={}
var pressed_key

func setup(ui):
	sea.name="Ocean"
	sea.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sea.size=Vector2(1600,900)
	sea.material=ShaderMaterial.new()
	sea.material.shader=preload("res://fx/world_sea.gdshader")
	sea.z_index=-5
	sea.hide()
	ui.add_child(sea)

func point(i):
	return Vector2(290+i*STRIDE,519 if i%2==0 else 285)

func limit():
	return maxf(0.,point(count-1).x-1300.)

func enter(t,index):
	count=Regions.ROUTES.size()*ceili((Tower.chapter(t.unlocked)+1.)/Regions.ROUTES.size())
	if t.free_select:count=maxi(count,index+1)
	focus=clampi(index,0,count-1)
	target=clampf(point(focus).x-700.,0.,limit())
	pan=target
	tracking=false
	clock=0.
	zoom.clear()

func arrow(dir):
	target=clampf(target+STRIDE*dir,0.,limit())

func consume(ui,e):
	if e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT,KEY_RIGHT]:
		arrow(1 if e.keycode==KEY_RIGHT else -1)
		return true
	if e is InputEventPanGesture:
		target=clampf(target+(e.delta.x+e.delta.y)*60.,0.,limit())
		return true
	if e is InputEventMouseMotion and tracking:
		if e.position.distance_to(anchor)>7.:moved=true
		if moved:
			pan=clampf(start+anchor.x-e.position.x,0.,limit())
			target=pan
		return true
	if not e is InputEventMouseButton:return false
	if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		arrow(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		return true
	if e.button_index!=MOUSE_BUTTON_LEFT:return false
	if e.pressed:
		tracking=true
		moved=false
		anchor=e.position
		start=pan
		target=pan
		pressed_key=ui.at(e.position)
	elif tracking:
		tracking=false
		if not moved and pressed_key is String and ui.at(e.position)==pressed_key:ui.game.handle(pressed_key)
	return true

func update(ui,dt):
	clock+=dt
	if not tracking:pan=lerpf(pan,target,1.-exp(-dt*11.))
	sea.material.set_shader_parameter("shift",pan)
	for i in range(maxi(0,int(pan/STRIDE)-1),mini(count,int(pan/STRIDE)+5)):
		var pos=point(i)-Vector2(pan,0)
		var hot=Rect2(pos-Vector2(193,128),Vector2(386,330)).has_point(ui.mouse)
		zoom[i]=move_toward(zoom.get(i,0.),1. if hot and not tracking else 0.,dt*6.)

func wake(ui,p,w):
	ui.draw_set_transform(p,0.,Vector2(1.,.34))
	for i in 4:
		var phase=fmod(clock*.36+i*.25,1.)
		var arc=PI*.21+sin(i*1.7)*.26
		ui.draw_arc(Vector2.ZERO,w+phase*42.,arc,arc+1.1,32,Color("aeffef",.73*sin(phase*PI)),4.,true)
		ui.draw_arc(Vector2.ZERO,w+phase*38.,PI+arc*.4,TAU-.45,42,Color("78f3ea",.49*sin(phase*PI)),3.,true)
	ui.draw_set_transform(Vector2.ZERO)

# Island-local weather travels with the painted island and the camera.
func weather(ui,index:int,r:Rect2):
	if not ui.game.land.ambience:return
	var kind=index%4
	for i in 18:
		var t=fposmod(clock*(.16+.027*(i%4))+i*.618,1.)
		var x=.5+sin(i*4.31)*.36
		var y=.06+.66*t
		var a=sin(PI*t)
		var v=Vector2.from_angle(clock*2.3+i)*(1.9+i%3)
		match kind:
			0:
				var p=r.position+r.size*Vector2(x-.06*t,y)
				ui.draw_circle(p,1.5+i%3,Color("ffffff",a*.85),true,-1,true)
			1:
				var p=r.position+r.size*Vector2(.90-x*.84+.04*cos(i+clock*2.),y)
				ui.draw_line(p-v,p+v,Color("ffcee5",a),3.,true)
			2:
				var p=r.position+r.size*Vector2(.59+.27*(x-.5)+.05*t,.4-.44*t)
				ui.draw_line(p,p+Vector2(1.,4.),Color("ffca68",a),1.8,true)
			3:
				var p=r.position+r.size*Vector2(x,.79-.67*t)
				ui.draw_line(p-Vector2(0,6),p+Vector2(0,6),Color("fff9ba",a),1.4,true)
				ui.draw_line(p-Vector2(3,0),p+Vector2(3,0),Color("fff9ba",a),1.4,true)

func islands(ui,t,i):
	var route=Regions.region(i)
	var open=t.can_play(i*Tower.STAGES.size()+1)
	var current=i==Tower.chapter(t.unlocked)
	var z=smoothstep(0.,1.,zoom.get(i,0.))
	var p=point(i)-Vector2(pan,0)
	var motion=ui.game.transition
	var delay=motion.delay_at(p.x)
	var rise=motion.settle(delay,.41)
	var ripple=clampf((motion.arrival-delay)/.51,0.,1.)
	var size=Vector2(411,308)*(1.+z*.055-.23*rise)
	var base=p+Vector2(0,76)
	ui.draw_set_transform(base,0.,Vector2(1.,.4))
	ui.draw_circle(Vector2.ZERO,202,Color("23637c99"),true,-1,true)
	ui.draw_circle(Vector2.ZERO,194,Color("5ae6d3bb"),true,-1,true)
	if ripple>0. and ripple<1.:
		for j in 2:
			var ring=128.+ripple*142.-j*18.
			ui.draw_arc(Vector2.ZERO,ring,0,TAU,72,Color("c2ffff",sin(ripple*PI)*(.82-j*.37)),5.-j*2.,true)
	ui.draw_set_transform(Vector2.ZERO)
	wake(ui,base,191.)
	var center=p-Vector2(0,8*z+sin(clock*1.5+i)*3-63.*rise)
	var tile=Rect2(center-size*.5,size)
	ui.draw_texture_rect_region(Regions.SHEET,tile,route.sprite,Color.WHITE if open else Color(.75,.78,.83))
	weather(ui,i,tile)
	if current:ui.expedition.banner(ui,p+Vector2(-128,4+72.*rise),clock)
	p.y+=roundf(40.*motion.settle(delay+.05,.31))
	var tag=Rect2(p.x-149,p.y+116,298,63)
	ui.plate(tag,ui.LEATHER if open else ui.TIMBER,13.,4.,z>.5)
	if current or z>.5:ui.trace(tag.grow(-3),11.,ui.GOLD,2.)
	var mark=Vector2(tag.position.x+35,tag.position.y+32)
	ui.round_key(mark,22.,ui.CLAY if current else ui.TIMBER)
	if open:ui.label(mark.x,mark.y+8,str(i+1),21,ui.PEARL,true)
	else:ui.padlock(mark,ui.PAPER)
	ui.label(p.x+12,tag.position.y+41,route.name,27,ui.PEARL,true,true,3)
	if open:
		ui.tack(Vector2(tag.end.x-20,mark.y))
		ui.boxes["region_%d"%i]=Rect2(p-Vector2(193,135),Vector2(386,327))
	var passed=clampi(t.unlocked-1-i*Tower.STAGES.size(),0,Tower.STAGES.size())
	var line=("已通关  %d / %d"%[passed,Tower.STAGES.size()] if open else "通关第 %d 关解锁"%(i*Tower.STAGES.size()))
	ui.label(p.x,tag.end.y+35,line,21,ui.LIGHT,true,true,5)

func paint(ui):
	var t=ui.game.tower
	# Sparse crests and foreground glints drift independently of the route.
	for i in 62:
		var p=Vector2(fposmod(i*351.7-pan*.87,1710.)-55,i*103%894)
		var k=sin(clock*1.8+i*2.46)
		var col=Color("bdffff",.23+.15*k)
		ui.draw_polyline([p+Vector2(-16,1),p+Vector2(-7,-3),p+Vector2(1,0),p+Vector2(8,-3),p+Vector2(17,1)],col,2.4,true)
	var first=maxi(0,int(pan/STRIDE)-1)
	var end=mini(count,int(pan/STRIDE)+5)
	for i in range(first,end-1):
		var a=point(i)-Vector2(pan,-54)
		var b=point(i+1)-Vector2(pan,-54)
		ui.expedition.road(ui,a,b,Vector2(0,67 if i%2==0 else -37),i+1<count and t.can_play((i+1)*Tower.STAGES.size()+1))
	for i in range(first,end):islands(ui,t,i)
	ui.sprite_button("modes","back",Rect2(23,14,72,72))
	var motion=ui.game.transition
	var drop=roundf(-91.*motion.settle(.18,.38))
	ui.crest(Vector2(800,59+drop),326,73)
	ui.label(800,72+drop,"远征世界",35,ui.PEARL,true,true,4)
	ui.sprite_button("settings","gear",Rect2(1500,14,72,72))
	ui.label(800,845+roundf(49.*motion.settle(.27,.31)),"拖动海图浏览  ·  点击区域进入",24,ui.PEARL,true,true,5)
	ui.primary("region_%d_go"%Tower.chapter(t.unlocked),Rect2(1280,791+roundf(95.*motion.settle(motion.delay_at(1417),.34)),274,83),"继续远征")
