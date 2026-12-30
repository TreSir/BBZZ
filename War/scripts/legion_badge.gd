extends RefCounted

const CENTER=Vector2(1221,806)
const AREA=Rect2(1158,739,126,134)
const ICONS=preload("res://art/ui/icons/legion.png")
const SKILLS=preload("res://scripts/battle.gd").LEGION_SKILLS
const LEADERS=preload("res://scripts/commanders.gd").DATA
const KEY=Rect2(946,756,212,111)
const PANEL=Rect2(605,162,553,577)
var opened=false
var clock=0.
var flame=ColorRect.new()
var hover:=0.
var press_age:=1.
var cast:=false

func reset_motion():
	hover=0.
	press_age=1.
	cast=false

func press(activated:bool):
	press_age=0.
	cast=activated

func advance(ui,dt:float):
	var game=ui.game
	if game.pause or game.settings_open or game.result or game.transition.active:
		reset_motion()
		return
	clock+=dt
	# Keep the input rectangle fixed while the art moves, even at the edges.
	var hot=AREA.has_point(ui.mouse) and game.drag.is_empty() and is_same(ui.at(ui.mouse),"act")
	var target=1. if hot else 0.
	var moving=hover!=target or press_age<.42
	hover=move_toward(hover,target,dt/(.14 if hot else .18))
	press_age=minf(1.,press_age+dt)
	if moving:ui.queue_redraw()

func setup(ui):
	flame.name="LegionFire"
	flame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flame.size=Vector2(168,224)
	flame.position=CENTER-Vector2(84,148)
	flame.material=ShaderMaterial.new()
	flame.material.shader=preload("res://fx/legion_fire.gdshader")
	flame.hide()
	ui.add_child(flame)

func icon(ui,key,p,r):
	if key=="bastion":
		ui.art("heavy_armor",Rect2(p-Vector2.ONE*r*.72,Vector2.ONE*r*1.44))
		ui.draw_arc(p,r*.85,0,TAU,48,SKILLS[key].color,2.5,true)
		for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			ui.draw_line(p+dir*r*.66,p+dir*r,ui.PEARL,3.,true)
		return
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	var horn=key=="rally"
	var center=Vector2(.5,.5) if horn else Vector2(.25 if key=="ward" else .75,.5)
	var scale=Vector2.ONE*.313 if horn else Vector2(.249,.498)
	for i in 64:
		var dir=Vector2.from_angle(i*TAU/64.)
		points.append(p+dir*r)
		uv.append(center+dir*scale)
	ui.draw_colored_polygon(points,Color.WHITE,uv,ui.atlas.textures["horn"] if horn else ICONS)

func row(i):
	return Rect2(PANEL.position+Vector2(20,19+i*136),Vector2(513,129))

func consume(game,e):
	if opened and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		opened=false
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if not opened and not KEY.has_point(e.position):return false
		if opened:
			var keys=SKILLS.keys()
			for i in keys.size():
				if row(i).has_point(e.position):
					game.tower.active_skill=keys[i]
					break
		game.pending_save=-1
		game.ttl=0.
		opened=not opened
		game.ui.suppress_hover()
		game.sound("click")
		return true
	return opened

func selector(ui):
	var key=ui.game.tower.equipped()
	var hot=opened or (KEY.has_point(ui.mouse) and not ui.game.settings_open and not ui.presets_open and not ui.lineup_drag.dragging)
	ui.plate(KEY,ui.TIMBER,14.,4.,hot)
	if hot:ui.trace(KEY.grow(-2),13.,ui.AQUA,2.)
	var p=KEY.position+Vector2(51,55)
	ui.round_key(p,44,ui.LEATHER)
	icon(ui,key,p,37.)
	ui.draw_arc(p,38,0,TAU,64,SKILLS[key].color,2,true)
	ui.label(1052,796,"指挥官",18,ui.PEARL)
	ui.label(1096,835,LEADERS[key].name,23,ui.LIGHT,true,true,3)
	var arrow=Vector2(1133,788)
	var d=1 if opened else -1
	ui.draw_colored_polygon([arrow+Vector2(-9,-5*d),arrow+Vector2(9,-5*d),arrow+Vector2(0,5*d)],ui.PEARL)
	if not opened:return
	ui.board(PANEL)
	var keys=SKILLS.keys()
	for i in keys.size():
		var id=keys[i]
		var data=SKILLS[id]
		var r=row(i)
		var active=id==key
		ui.plate(r,Color("22645d") if active else ui.LEATHER,10.,3.,r.has_point(ui.mouse))
		var c=r.position+Vector2(60,64)
		ui.round_key(c,48,ui.LEATHER)
		icon(ui,id,c,41.)
		ui.draw_arc(c,42,0,TAU,64,data.color,2,true)
		var leader=LEADERS[id]
		ui.label(c.x+56,c.y-32,leader.name,23,data.color)
		ui.label(c.x+168,c.y-32,leader.passive,17,ui.PEARL)
		if active:ui.label(c.x+412,c.y-32,"出战",17,ui.AQUA,true)
		ui.label(c.x+56,c.y-4,data.name,19,ui.GOLD)
		ui.label(c.x+161,c.y-5,"首次 %d 秒   冷却 %d 秒"%[data.initial,data.cooldown],16,ui.PEARL)
		ui.draw_multiline_string(ui.font,c+Vector2(56,22),data.effect,HORIZONTAL_ALIGNMENT_LEFT,384,17,2,ui.LIGHT)

func paint(ui,b):
	var skill=b.LEGION_SKILLS[b.legion_skill]
	var ready=b.wave>0 and b.shout[b.local_side]<=.00001
	var focus=smoothstep(0.,1.,hover)
	var down=sin(PI*clampf(press_age/.112,0.,1.))
	var bounce=sin(PI*clampf((press_age-.112)/.17,0.,1.))
	var pulse=sin(PI*clampf(press_age/.42,0.,1.)) if cast else 0.
	var zoom=1.+.16*focus-.105*down+(.055 if cast else .026)*bounce
	var p=CENTER+Vector2(0.,roundf(-4.*focus+3.*down))
	var r=49.*zoom
	var power=1. if ready else .36
	ui.draw_circle(p,r+9.*zoom,ui.COAL,true,-1,true)
	ui.draw_circle(p,r+6.*zoom,ui.BRONZE.lerp(skill.color,focus*.49+pulse*.36),true,-1,true)
	ui.draw_circle(p,r+3.*zoom,Color("501e10"),true,-1,true)
	icon(ui,b.legion_skill,p,r)
	ui.draw_arc(p,r,0,TAU,64,ui.AMBER.lerp(ui.PEARL,focus),3.*zoom,true)
	if not ready:
		ui.draw_circle(p,r-1,Color("1c0b08a8"),true,-1,true)
		ui.draw_arc(p,r+2,-PI*.5,TAU*(1.-b.shout[b.local_side]/skill.cooldown)-PI*.5,72,ui.PEARL,3,true)
		ui.label(p.x,p.y+roundf(12.*zoom),str(ceili(b.shout[b.local_side])),roundi(35.*zoom),ui.LIGHT,true,true,6)
	if flame.visible:
		flame.position=p-Vector2(84,148)+ui.game.transition.bottom
		flame.material.set_shader_parameter("palette",0 if b.legion_skill=="rally" else (1 if b.legion_skill in ["ward","bastion"] else 2))
		flame.material.set_shader_parameter("clock",clock)
		flame.material.set_shader_parameter("radius",55.*zoom)
		flame.material.set_shader_parameter("focus",focus)
		flame.material.set_shader_parameter("burst",pulse)
		flame.material.set_shader_parameter("energy",power)

func tooltip(ui,b):
	var data=b.LEGION_SKILLS[b.legion_skill]
	var panel=Rect2(984,445,482,204)
	ui.plate(panel,ui.LEATHER,16.,3.)
	ui.recess(panel.grow(-8),12.)
	var leader=LEADERS[b.legion_skill]
	ui.label(1010,484,leader.name+"   ·   "+leader.passive,20,ui.PEARL)
	ui.label(1010,532,data.name,26,data.color)
	var action="点按" if ui.game.mobile else "空格"
	ui.label(1348,530,"%s  ·  冷却 %d 秒"%[action,data.cooldown],17,ui.DIM,true)
	ui.draw_line(Vector2(1010,547),Vector2(1440,547),ui.BRONZE,1.5)
	ui.draw_multiline_string(ui.font,Vector2(1010,580),data.effect,HORIZONTAL_ALIGNMENT_LEFT,428,20,2,ui.LIGHT)
