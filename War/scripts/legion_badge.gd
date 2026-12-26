extends RefCounted

const CENTER=Vector2(1221,806)
const AREA=Rect2(1158,739,126,134)
const ICONS=preload("res://art/ui/icons/legion.png")
const SKILLS=preload("res://scripts/battle.gd").LEGION_SKILLS
const KEY=Rect2(946,756,212,111)
const PANEL=Rect2(605,298,553,441)
var opened=false
var clock=0.
var flame=ColorRect.new()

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
	var skill=SKILLS[key]
	var hot=opened or (KEY.has_point(ui.mouse) and not ui.game.settings_open and not ui.presets_open and not ui.lineup_drag.dragging)
	ui.plate(KEY,ui.TIMBER,14.,4.,hot)
	if hot:ui.trace(KEY.grow(-2),13.,ui.AQUA,2.)
	var p=KEY.position+Vector2(51,55)
	ui.round_key(p,44,ui.LEATHER)
	icon(ui,key,p,37.)
	ui.draw_arc(p,38,0,TAU,64,skill.color,2,true)
	ui.label(1049,796,"军团技",19,ui.PEARL)
	ui.label(1096,835,skill.name,23,ui.LIGHT,true,true,3)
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
		ui.label(c.x+58,c.y-23,data.name,25,data.color)
		ui.label(c.x+176,c.y-24,"首次 %d 秒   冷却 %d 秒"%[data.initial,data.cooldown],17,ui.PEARL)
		if active:ui.label(c.x+416,c.y-24,"携带中",17,ui.LIGHT,true)
		ui.draw_multiline_string(ui.font,c+Vector2(58,13),data.effect,HORIZONTAL_ALIGNMENT_LEFT,378,19,2,ui.LIGHT)

func paint(ui,b,hot):
	var skill=b.LEGION_SKILLS[b.legion_skill]
	var ready=b.wave>0 and b.shout[0]<=.00001
	var p=CENTER
	var r=49.
	var power=1. if ready else .36
	ui.draw_circle(p,r+9,ui.COAL,true,-1,true)
	ui.draw_circle(p,r+6,ui.BRONZE,true,-1,true)
	ui.draw_circle(p,r+3,Color("501e10"),true,-1,true)
	icon(ui,b.legion_skill,p,r)
	ui.draw_arc(p,r,0,TAU,64,ui.PEARL if hot else ui.AMBER,3,true)
	if not ready:
		ui.draw_circle(p,r-1,Color("1c0b08a8"),true,-1,true)
		ui.draw_arc(p,r+2,-PI*.5,TAU*(1.-b.shout[0]/skill.cooldown)-PI*.5,72,ui.PEARL,3,true)
		ui.label(p.x,p.y+12,str(ceili(b.shout[0])),35,ui.LIGHT,true,true,6)
	if flame.visible:
		flame.position=CENTER-Vector2(84,148)+ui.game.transition.bottom
		flame.material.set_shader_parameter("palette",0 if b.legion_skill=="rally" else (1 if b.legion_skill=="ward" else 2))
		flame.material.set_shader_parameter("clock",clock)
		flame.material.set_shader_parameter("radius",r+6.)
		flame.material.set_shader_parameter("energy",power)

func tooltip(ui,b):
	var data=b.LEGION_SKILLS[b.legion_skill]
	var panel=Rect2(984,484,482,165)
	ui.plate(panel,ui.LEATHER,16.,3.)
	ui.recess(panel.grow(-8),12.)
	ui.label(1010,532,data.name,26,data.color)
	ui.label(1348,530,"空格  ·  冷却 %d 秒"%data.cooldown,17,ui.DIM,true)
	ui.draw_line(Vector2(1010,547),Vector2(1440,547),ui.BRONZE,1.5)
	ui.draw_multiline_string(ui.font,Vector2(1010,580),data.effect,HORIZONTAL_ALIGNMENT_LEFT,428,20,2,ui.LIGHT)
