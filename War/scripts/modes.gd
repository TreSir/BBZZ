extends RefCounted

const HOME=preload("res://art/ui/modes/home.png")
const RAMPART=preload("res://art/ui/modes/rampart.png")

const FRAME=preload("res://art/ui/modes/mode_frame.png")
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
const AREAS=[Rect2(180,210,467,626),Rect2(638,243,392,557),Rect2(1029,243,392,557)]
const COMMANDS=["climb","",""]
var layer=TextureRect.new()
var cards=[]

func setup(ui):
	layer.name="ModeGallery"
	layer.texture=RAMPART
	layer.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	layer.size=Vector2(1600,900)
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.show_behind_parent=true
	layer.hide()
	ui.add_child(layer)
	for i in AREAS.size():
		var card=TextureRect.new()
		card.name=["Climb","Duel","Story"][i]
		card.texture=FRAME
		card.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.position=AREAS[i].position
		card.size=AREAS[i].size
		card.material=ShaderMaterial.new()
		card.material.shader=CARD_SHADER
		card.material.set_shader_parameter("scenes",SCENES[i])
		card.material.set_shader_parameter("badges",BADGES[i])
		card.material.set_shader_parameter("locked",COMMANDS[i].is_empty())
		layer.add_child(card)
		cards.append(card)

func lock_icon(ui,p:Vector2,_color:Color,k=1.):
	ui.art("lock",Rect2(p-Vector2(15,17)*k,Vector2(30,34)*k))

func title(ui):
	ui.draw_texture_rect(HOME,Rect2(0,0,1600,900),false)
	ui.art("logo",Rect2(744,23,748,377))
	var r=ui.sprite_button("play","start",Rect2(826,397,555,390),Rect2(828,454,551,217))
	ui.label(r.get_center().x,r.position.y+r.size.y*.418+21,"开始游戏",64,ui.LIGHT,true,true,13)
	ui.sprite_button("settings","gear",Rect2(1378,17,82,82))
	ui.sprite_button("exit","exit",Rect2(1492,19,82,82))

func draw(ui):
	ui.art("logo",Rect2(570,-2,460,219))
	ui.art("steel",Rect2(640,170,320,77))
	ui.label(800,219,"选择模式",33,ui.LIGHT,true,true,6)
	ui.sprite_button("title","home",Rect2(22,18,78,78))
	ui.sprite_button("settings","gear",Rect2(1499,18,78,78))
	for i in cards.size():
		var rect=AREAS[i]
		var hit=rect.grow_individual(-20,-32,-20,-23)
		var cmd=COMMANDS[i]
		var active=not cmd.is_empty()
		var hover=active and not ui.game.settings_open and hit.has_point(ui.mouse)
		var offset=Vector2(0,-7 if hover else 0)
		cards[i].position=rect.position+offset
		cards[i].material.set_shader_parameter("focus",1.0 if hover else (0.72 if active else 0.0))
		if active:ui.boxes[cmd]=hit
		var p=rect.get_center()+offset
		if i==0:
			climb_footer(ui,p)
		else:
			ui.label(p.x,p.y+101,"PVP" if i==1 else "剧情",49,ui.LIGHT,true,true,8)
			ui.art("steel",Rect2(p+Vector2(-132,119),Vector2(264,78)),Color("aaa4ac"))
			if not active:lock_icon(ui,p+Vector2(-79,158),ui.DIM,1.15)
			ui.label(p.x+(0 if active else 20),p.y+167,"进入" if active else "暂未开放",26,ui.LIGHT,true,true,4)

func climb_footer(ui,p):
	var level=ui.game.tower.unlocked
	var msg="第 %d 关 · %s"%[level,ui.Tower.stage(level).title]
	ui.label(p.x,p.y+93,"爬塔",55,ui.LIGHT,true,true,10)
	for d in [-1,1]:ui.jewel(p+Vector2(d*93,74),13,ui.GOLD)
	ui.art("inset",Rect2(p+Vector2(-158,108),Vector2(316,58)))
	ui.label(p.x,p.y+145,msg,24 if level<100 else 21,ui.LIGHT,true,true,4)
	ui.art("gold",Rect2(p+Vector2(-142,168),Vector2(284,81)))
	ui.label(p.x,p.y+222,"选关",39,ui.LIGHT,true,true,8)
