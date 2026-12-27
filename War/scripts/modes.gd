extends "res://scripts/unit_art.gd"

const VALLEY=preload("res://art/ui/modes/valley.png")
const THEMES=["城堡原景","手绘山谷"]
var theme_id:=1
var terrace=preload("res://scripts/mode_terrace.gd").new()

const HOME=preload("res://art/ui/modes/home.png")
const RAMPART=preload("res://art/ui/modes/rampart.png")

const SCENES=[
	preload("res://art/ui/modes/climb/scene.png"),
	preload("res://art/ui/modes/duel/scene.png"),
	preload("res://art/ui/modes/story/scene.png"),
]
const BADGES=[
	preload("res://art/ui/modes/climb/badge.png"),
	preload("res://art/ui/modes/duel/badge.png"),
	preload("res://art/ui/modes/story/badge.png"),
]
const CARD_SHADER=preload("res://fx/mode_card.gdshader")
const AREAS=[Rect2(176,213,384,554),Rect2(608,213,384,554),Rect2(1040,213,384,554)]
const HOVER_SCALE=1.085
var hover=[0.,0.,0.]
var landing=[0.,0.,0.]
const COMMANDS=["climb","",""]
var layer=TextureRect.new()
var cards=[]

func setup(ui):
	name="ModeGallery"
	z_index=-2
	hide()
	ui.add_child(self)
	layer.name="Backdrop"
	layer.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.z_index=-2
	add_child(layer)
	for i in 3:
		var card=TextureRect.new()
		card.texture=SCENES[i]
		card.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.material=ShaderMaterial.new()
		card.material.shader=CARD_SHADER
		card.material.set_shader_parameter("locked",COMMANDS[i].is_empty())
		card.z_index=-1
		add_child(card)
		cards.append(card)

	# Scenery sits over the card frames, below navigation and modal controls.
	terrace.z_index=1
	add_child(terrace)
	select_theme(theme_id)

func select_theme(id:int):
	theme_id=clampi(id,0,THEMES.size()-1)
	var painted=theme_id==1
	terrace.visible=painted
	terrace.position=Vector2.ZERO
	layer.texture=VALLEY if painted else RAMPART
	layer.position=Vector2(-8,-5) if painted else Vector2.ZERO
	layer.size=Vector2(1616,910) if painted else Vector2(1600,900)
	layer.modulate=Color(.93,.94,.94) if painted else Color(.68,.59,.52)
	for card in cards:card.material.set_shader_parameter("painted",painted)
	queue_redraw()

func title(ui):
	ui.draw_texture_rect(HOME,Rect2(0,0,1600,900),false)
	var motion=ui.game.transition
	var bob=motion.settle(.12,.43)
	var button=roundf(52.*motion.settle(.21,.38))
	ui.art("logo",Rect2(717,27-80.*bob,750,390))
	var p=Vector2(1105,558+button)
	ui.crest(p,484,133)
	ui.primary("play",Rect2(888,504+button,434,108),"开始游戏")
	ui.sprite_button("settings","gear",Rect2(1378,17,82,82))
	ui.sprite_button("exit","exit",Rect2(1492,19,82,82))

func bounds(i):
	var r=AREAS[i]
	var zoom=lerpf(1.,HOVER_SCALE,smoothstep(0.,1.,hover[i]))*(1.-.075*landing[i])
	r.position.y+=roundf(89.*landing[i])
	return Rect2(r.get_center()-r.size*.5*zoom,r.size*zoom)

func animate(ui,dt):
	if theme_id==1 and not ui.game.settings_open:
		var aim=(ui.mouse/Vector2(800,450)-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)
		terrace.position=terrace.position.lerp(-aim*Vector2(10,4),1.-exp(-4.*dt))
		layer.position=Vector2(-8,-5)-terrace.position*.46
	var changed=false
	for i in AREAS.size():
		landing[i]=ui.game.transition.settle(ui.game.transition.delay_at(AREAS[i].get_center().x),.39)
		var target=1. if not ui.game.transition.active and not ui.game.settings_open and bounds(i).has_point(ui.mouse) else 0.
		var next=move_toward(hover[i],target,dt/.18)
		if next!=hover[i]:
			hover[i]=next
			changed=true
	if changed:ui.queue_redraw()

func draw_menu(ui):
	var header=roundf(-74.*ui.game.transition.settle(.165,.38))
	ui.crest(Vector2(800,80+header),350,76)
	ui.label(800,94+header,"选择模式",40,ui.PEARL,true,true,4)
	ui.sprite_button("title","home",Rect2(22,18,78,78))
	ui.sprite_button("settings","gear",Rect2(1499,18,78,78))
	var bar=Rect2(598,806-header,404,64)
	ui.plate(bar,TIMBER,14.,3.)
	ui.label(bar.position.x+49,bar.position.y+40,"主题",22,PAPER,true)
	for i in THEMES.size():
		var tab=Rect2(bar.position+Vector2(92+153*i,8),Vector2(145,48))
		ui.boxes["theme_%d"%i]=tab
		var hot=not ui.game.settings_open and tab.has_point(ui.mouse)
		if theme_id==i:ui.sheet(tab,8.,hot)
		elif hot:ui.cut(tab,8.,LEATHER,STEEL)
		ui.label(tab.get_center().x,tab.get_center().y+8,THEMES[i],23,SEPIA if theme_id==i else PEARL,true)
	for i in 3:
		var r=AREAS[i]
		var active=not COMMANDS[i].is_empty()
		var area=bounds(i)
		if active:ui.boxes[COMMANDS[i]]=area
		var p=area.get_center()
		var zoom=area.size.x/r.size.x
		var inset=r.grow(-18)
		inset.size.y-=133
		cards[i].position=p+(inset.position-r.get_center())*zoom
		cards[i].size=inset.size*zoom
		cards[i].material.set_shader_parameter("focus",hover[i])
	queue_redraw()

func art_badge(texture,p,active):
	round_key(p,47,LEATHER)
	draw_texture_rect(texture,Rect2(p-Vector2(40,42),Vector2(80,84)),false,Color.WHITE if active else Color(.69,.60,.51))

func _draw():
	var ui=get_parent()
	for i in 3:
		var r=AREAS[i]
		var area=bounds(i)
		var active=not COMMANDS[i].is_empty()
		var hot=not ui.game.transition.active and not ui.game.settings_open and area.has_point(ui.mouse)
		var zoom=area.size.x/r.size.x
		var p=area.get_center()
		draw_set_transform(p-r.get_center()*zoom,0.,Vector2.ONE*zoom)
		p=r.get_center()
		trace(r.grow(-9),18,COAL,23.)
		trace(r.grow(-9),18,LEATHER,16.)
		trace(r.grow(-4),20,COPPER,2.)
		if hot and active:trace(r.grow(-2),20,AQUA,3.)
		for side in [-1,1]:
			tack(Vector2(p.x+side*(r.size.x*.5-11),r.position.y+12))
		art_badge(BADGES[i],Vector2(p.x,r.position.y+13),active)
		var y=r.end.y
		plate(Rect2(r.position.x+4,y-154,r.size.x-8,150),TIMBER,13.,3.)
		plaque(Rect2(p.x-147,y-187,294,69))
		label(p.x,y-140,["爬塔远征","竞技对决","剧情冒险"][i],32,SEPIA,true)
		if active:
			action_face(Rect2(p.x-130,y-103,260,66),hot)
			label(p.x,y-60,"进入地图",29,PEARL,true,true,4)
		else:
			recess(Rect2(p.x-127,y-103,254,66))
			padlock(Vector2(p.x-75,y-70),DIM)
			label(p.x+19,y-61,"暂未开放",25,DIM,true)
		draw_set_transform(Vector2.ZERO)
