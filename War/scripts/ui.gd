extends "res://scripts/unit_art.gd"
var library=preload("res://scripts/library.gd").new()
var presets_open=false
const PRESET_NAMES=["阵容一","阵容二","阵容三"]
const ModeMenu=preload("res://scripts/modes.gd")
var modes=ModeMenu.new()
const Tower=preload("res://scripts/tower.gd")
const Units=preload("res://scripts/soldier.gd")
const HEROES=preload("res://art/ui/heroes.png")
const HERO_RECTS=[
	Rect2(0,0,396,384),Rect2(399,0,380,384),Rect2(786,0,392,384),
	Rect2(1186,0,397,384),Rect2(1590,0,390,384),Rect2(0,396,405,384),
	Rect2(409,396,357,384),Rect2(782,396,379,384),Rect2(1176,396,377,384),
	Rect2(1558,396,425,384)]
const SHOWCASE={
	1:[preload("res://Fox.tscn"),Vector2(1245,541),.526],
	2:[preload("res://Owl.tscn"),Vector2(1250,538),.328],
	3:[preload("res://Yeti.tscn"),Vector2(1241,541),.416],
	10:[preload("res://Wolf.tscn"),Vector2(1271,531),.432]
}
var models={}
var displayed=-1
var preview=3
var preset=0
const CLIFF=preload("res://art/tower.png")
const VALLEY=preload("res://art/spring/map.png")
const PANEL=Color("3e2626fa")
const SLATE=Color("236063")
const CYAN=Color("89f5db")
const BOTTOM=718
const SETTINGS=Rect2(490,234,620,432)
const VOLUME=Rect2(620,482,424,44)
const MUSIC_VOLUME=Rect2(620,370,424,44)
const MAP=Rect2(1306,766,257,93)
const GOLD=Color("ffcf74")
const DIM=Color("e7cda9")
const INK=Color("23151a")
const BLUE=Color("72dcff")
const RED=Color("ff9284")
var game
var boxes={}
var mouse=Vector2.ZERO
var b
var last_hover
var styles={}
var suppressed=false
var suppress_at=Vector2.ZERO
var hover_since=0
func _ready():
	modes.setup(self)
	library.setup(self)
	# Keep the full-resolution skeletons behind labels, hover cards and dialogs.
	library.back.z_index=-40
	for id in SHOWCASE:
		var data=SHOWCASE[id]
		var actor=data[0].instantiate()
		models[id]=actor
		actor.position=data[1]
		actor.scale=Vector2.ONE*data[2]
		actor.z_index=-25
		actor.hide()
		actor.process_mode=Node.PROCESS_MODE_DISABLED
		add_child(actor)

func display_idle(id):
	if displayed==id:return
	if models.has(displayed):
		models[displayed].hide()
		models[displayed].process_mode=Node.PROCESS_MODE_DISABLED
	displayed=id
	if models.has(id):
		var actor=models[id]
		actor.process_mode=Node.PROCESS_MODE_INHERIT
		var player=actor.get_node("AnimationPlayer")
		player.play("idle")
		player.advance(0.)
		if id==2:actor.start_preview()
		actor.show()

func box(rect,bg,edge,width=2,roundness=6):
	var k=[bg,edge,width,roundness]
	if not styles.has(k):
		var s=StyleBoxFlat.new()
		s.bg_color=bg
		s.border_color=edge
		s.set_border_width_all(width)
		s.set_corner_radius_all(roundness)
		styles[k]=s
	draw_style_box(styles[k],rect)
func number(canvas,pos,msg,a):
	canvas.draw_string_outline(bold,pos,msg,0,-1,23,5,Color(INK,a))
	canvas.draw_string(bold,pos,msg,0,-1,23,Color(GOLD,a))
func at(pos):
	if game.screen=="prepare" and not game.settings_open:
		if presets_open:
			for j in PRESET_NAMES.size():
				if preset_row(j).has_point(pos):return "preset_%d"%j
			for key in ["presets","save_%d"%preset]:
				if boxes.get(key,Rect2()).has_point(pos):return key
			return null
		var id=library.unit_at(pos)
		if id>=0:return "unit_%d"%id
	for key in boxes:
		if boxes[key].has_point(pos):return key
	return null
func sprite_button(key,texture_key,r:Rect2,hit:=Rect2()):
	boxes[key]=hit if hit.has_area() else r
	var hot=(not game.settings_open or key=="done") and boxes[key].has_point(mouse)
	var tint=Color.WHITE
	if hot:
		var down=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		var half=r.size*(-.015 if down else .012)
		r=r.grow_individual(half.x,half.y,half.x,half.y)
		r.position.y+=2 if down else -3
		tint=Color(.86,.86,.9) if down else Color(1.16,1.16,1.13)
	art(texture_key,r,tint)
	return r

func button(id,r,msg,base,_edge,text_color=LIGHT,sz=21):
	var face_rect=sprite_button(id,"teal" if base in [OCEAN,SLATE] else "steel",r)
	var p=face_rect.get_center()
	label(p.x,p.y+sz*.36,msg,sz,text_color,true,true,3)

func face(i,x,y,w,h):
	var region=portrait_region(i)
	var crop=Vector2(region.size.x,minf(region.size.y,region.size.x*h/w))
	draw_texture_rect_region(HUNT if i in [2,10] else FACES,Rect2(x,y,w,h),Rect2(region.get_center()-crop*.5,crop))

func primary(key,r,msg):
	var p=sprite_button(key,"gold",r).get_center()
	var size=48 if r.size.y>100 else (28 if r.size.y>=68 else 23)
	label(p.x,p.y+size*.35,msg,size,Color("fff6d6"),true,true,roundi(size*.21))

func nav(key,x,y,w,msg):
	button(key,Rect2(x,y,w,46),msg,STEEL,DIM,LIGHT,19)

func stages():
	var t=game.tower
	var start=t.page*6+1
	var spring=Tower.spring(start)
	draw_texture_rect(VALLEY if spring else CLIFF,Rect2(0,0,1600,900),false)
	nav("modes",42,33,150,"返回模式选择")
	var way=[Vector2(172,790),Vector2(489,596),Vector2(324,492),Vector2(596,416),Vector2(759,317),Vector2(844,166)]
	if spring:
		way=[Vector2(368,818),Vector2(249,639),Vector2(518,573),Vector2(601,438),Vector2(785,325),Vector2(836,189)]
	board(Rect2(1024,36,536,828))
	sprite_button("settings","gear",Rect2(204,29,56,54))
	label(1067,100,"爬塔选关 · "+("春风谷地" if spring else "雪岭关隘"),36)
	var status="第 %d 段     已通关 %d 层"%[t.page+1,t.unlocked-1]
	if t.free_select:status+="     测试 · 全关开放"
	label(1068,143,status,21,CYAN)
	for i in 6:
		var level=start+i
		var data=Tower.stage(level)
		var open=t.can_play(level)
		var p=way[i]
		var r=Rect2(1054,179+i*97,474,84)
		var key="level_%d"%level
		var selected=level==t.selected_on_page()
		var color=CYAN if selected else (LIGHT if open else Color("b5988d"))
		if open:
			boxes[key]=r
			boxes[key+"_pin"]=Rect2(p-Vector2(45,45),Vector2(90,90))
		var hot=open and (r.has_point(mouse) or p.distance_to(mouse)<42.)
		if open:plate(r,OCEAN if selected else LEATHER,12.,3.,hot)
		else:cut(r,10.,Color("352022"),Color("28191d"))
		round_key(p,33 if selected else 26,OCEAN if open else Color("56474a"),hot)
		label(p.x,p.y+9,str(level),25,PEARL,true,true,4)
		label(1075,r.position.y+33,"第 %d 关    %s"%[level,data.title],22,color)
		label(1076,r.position.y+65,data.style,17,DIM)
		if open:
			label(1450,r.position.y+50,"已通关" if level<t.unlocked else "挑战",18,color,true)
			var arrow=Vector2(1503,r.position.y+42)
			draw_polyline([arrow-Vector2(6,7),arrow,arrow+Vector2(-6,7)],color,2.5,true)
		else:
			modes.lock_icon(self,Vector2(1470,r.position.y+42),color,.76)
	if t.page>0:nav("page_%d"%(t.page-1),1062,785,145,"上一段")
	if t.can_play(start+6):nav("page_%d"%(t.page+1),1366,785,145,"下一段")

func prepare():
	var t=game.tower
	var data=Tower.stage(t.level)
	label(155,129,"兵种库",32,LIGHT,true,true,5)
	sprite_button("stages","back",Rect2(23,8,75,75))
	label(147,64,"出战准备",49,LIGHT,false,true,8)
	sprite_button("title","home",Rect2(1440,11,64,64))
	sprite_button("settings","gear",Rect2(1518,11,63,62))
	nav("suggest",506,103,182,"本关推荐阵容")
	nav("empty",704,103,95,"清空")
	nav("all",815,103,95,"补满")
	label(260,130,"共 %d 种  ↓"%Rules.UNITS.size(),17,DIM,false,true,3)
	var hovered=library.unit_at(mouse)
	if hovered>=0 and not (game.settings_open or presets_open or library.dragging):preview=hovered
	library.queue_redraw()
	# Enemy lineup is derived from the recruitment route, in order of appearance.
	var opponents=[]
	for k in data.plan:
		if not opponents.has(k):opponents.append(k)
	art("sign",Rect2(970,0,472,206))
	label(1206,101,"第 %d 关 · %s"%[t.level,data.title],29,LIGHT,true,true,5)
	var step=mini(71,floori(354./opponents.size()))
	for j in opponents.size():
		var k=opponents[j]
		var x=1206+step*(j-opponents.size()*.5)+3
		var w=step-6
		var area=Rect2(x,114,w,mini(60,w))
		boxes["intel_%d"%k]=area
		box(area.grow(3),INK,INK)
		face(k,x,114,w,area.size.y)
	display_idle(preview)
	if not models.has(preview):
		var src=HERO_RECTS[preview]
		var lift=sin(Time.get_ticks_msec()*.003)*3.
		draw_texture_rect_region(HEROES,Rect2(1253-src.size.x*.52,194+lift,src.size.x*1.04,397),src)
	art("steel",Rect2(1140,536,226,70))
	label(1253,578,Rules.UNITS[preview].name,29,LIGHT,true,true,5)
	art("teal",Rect2(1127,591,269,87))
	label(1290,645,Rules.SKILLS[preview],29,LIGHT,true,true,4)
	art("skill_%d"%preview,Rect2(1100,587,94,94))
	atlas.patch(self,"deck",Rect2(-8,695,1616,218))
	art("steel",Rect2(43,675,397,76))
	art("helmet",Rect2(75,690,43,46))
	label(139,723,"出战阵容  %d / 10"%t.roster.size(),30,LIGHT,false,true,5)
	for j in 10:
		var x=44+j*111
		var r=Rect2(x,762,99,103)
		var empty=j>=t.roster.size()
		portrait_frame(r,not empty and (j==t.slot or r.has_point(mouse)),t.roster[j] if not empty else -1)
		if not empty:
			boxes["slot_%d"%j]=r
	primary("challenge",Rect2(1181,750,380,126),"开始挑战")
	var msg=game.toast if game.ttl>0 else ("再点一个头像交换位置" if t.slot>=0 else "")
	if game.pending_unit>=0:msg="点击下方头像，换上"+Rules.UNITS[game.pending_unit].name
	if boxes.suggest.has_point(mouse):msg=data.advice
	if Rect2(980,60,448,133).has_point(mouse):msg=data.intel
	preset_controls()
	if not presets_open and boxes.get("save_%d"%preset,Rect2()).has_point(mouse) and msg=="":msg="保存当前编队到"+PRESET_NAMES[preset]
	if msg!="" and not presets_open:
		plate(Rect2(451,612,544,55),OCEAN,14.,3.)
		label(723,647,msg,19,LIGHT,true,true,3)

func preset_row(j):
	return Rect2(694,447+j*74,316,67)

func preset_controls():
	if presets_open:
		var frame=Rect2(681,434,342,243)
		plate(frame,STEEL,19.,4.)
		cut(frame.grow(-6),15,Color("11192b"),Color("17243e"))
		for j in PRESET_NAMES.size():
			var r=preset_row(j)
			var y=r.position.y
			var active=preset==j
			var hot=r.has_point(mouse)
			cut(r,11,Color("317789" if active else "3a516e").lightened(.14 if hot else 0.),Color("134359" if active else "223048"))
			label(715,y+42,PRESET_NAMES[j],24,CYAN if active else LIGHT,false,true,3)
			var saved=game.tower.saves[j]
			if saved.is_empty():
				label(872,y+41,"空位",19,DIM,true)
			else:
				label(875,y+41,"载入 %d / 10"%saved.size(),18,GOLD,true)
			if active:art("check",Rect2(958,y+13,40,40))
	var bar=Rect2(695,675,315,76)
	art("steel",bar)
	var selector=Rect2(708,685,194,55)
	boxes["presets"]=selector
	var hot=selector.has_point(mouse) and not game.settings_open
	cut(selector.grow(2),13,Color("0b1221"),Color("65829e"))
	cut(selector,12,Color("203858" if hot else "111b31"),Color("355374" if hot else "22334c"))
	label(780,722,PRESET_NAMES[preset],26,LIGHT,true,true,4)
	var d=-1 if presets_open else 1
	var p=Vector2(866,713)
	var arrow=PackedVector2Array([p+Vector2(-13,-7*d),p+Vector2(13,-7*d),p+Vector2(0,10*d)])
	draw_polyline([arrow[0],arrow[1],arrow[2],arrow[0]],INK,5.,true)
	draw_colored_polygon(arrow,PEARL)
	var save_rect=sprite_button("save_%d"%preset,"teal",Rect2(907,681,91,64))
	art("check" if game.pending_save==preset else "save",Rect2(save_rect.get_center()-Vector2(21,21),Vector2(42,42)))

func countdown():
	var t=game.countdown
	var phase=ceilf(t)-t
	var pulse=1.+.22*pow(1.-phase,5.)
	var fade=clampf((3.-t)*6.,0.,1.)
	var center=Vector2(800,324)
	var angle=phase*TAU
	for side in [-1,1]:
		var from=center+Vector2(100*side,0)
		draw_line(from,from+Vector2(fade*157*side,0),Color("ffe3a4",fade),3,true)
		draw_circle(from,5,Color("ffe3a4",fade))
	draw_circle(center,78,Color("101c39c7"))
	draw_arc(center,76,-PI*.5,TAU-PI*.5,90,Color("705146"),6,true)
	draw_arc(center,76,angle-PI*.5,TAU-PI*.5,90,GOLD,6,true)
	label(800,210,"战斗即将开始",39,LIGHT,true,true,8)
	label(800,324+29*pulse,str(ceili(t)),int(80*pulse),GOLD,true,true,8)
	label(800,468,"开战后点一下出一名，按住连续出兵",22,LIGHT,true,true,6)

func audio_row(is_music:bool):
	var track=MUSIC_VOLUME if is_music else VOLUME
	var key="music_volume" if is_music else "volume"
	var toggle="music_mute" if is_music else "mute"
	var muted=game.music_mute if is_music else game.mute
	var v=0 if muted else (game.music_volume if is_music else game.volume)
	var y=track.get_center().y
	var p=Vector2(562,y-17)
	var tint=Color("49e5cc") if is_music else Color("ffbc4e")
	var ink=DIM if muted else PEARL
	boxes[toggle]=Rect2(p-Vector2(34,34),Vector2(68,68))
	round_key(p,30.,Color("614241") if muted else (OCEAN if is_music else Color("a85725")),boxes[toggle].has_point(mouse))
	if is_music:
		draw_polyline([p+Vector2(-7,8),p+Vector2(-7,-8),p+Vector2(9,-12),p+Vector2(9,5)],ink,3.,true)
		draw_line(p+Vector2(-7,-5),p+Vector2(9,-9),ink,3.,true)
		for q in [Vector2(-11,9),Vector2(5,6)]:draw_circle(p+q,5,ink,true,-1,true)
	else:
		draw_colored_polygon([p+Vector2(-13,-5),p+Vector2(-7,-5),p+Vector2(0,-11),p+Vector2(0,11),p+Vector2(-7,5),p+Vector2(-13,5)],ink)
		for radius in [6,12]:draw_arc(p,radius,-.8,.8,16,ink,2.5,true)
	if muted:
		draw_line(p-Vector2(14,14),p+Vector2(14,14),COAL,6,true)
		draw_line(p-Vector2(14,14),p+Vector2(14,14),RED,3.5,true)
	label(615,y-29,"背景音乐" if is_music else "游戏音效",23,LIGHT)
	label(1022,y-29,str(v)+"%",22,DIM if muted else tint,true)
	boxes[key]=track.grow_individual(14,0,14,0)
	var start=Vector2(track.position.x,y)
	var length=track.size.x
	var knob=start+Vector2(length*v*.01,0)
	cut(Rect2(start-Vector2(10,9),Vector2(length+20,20)),8,Color("211315"),BRONZE)
	cut(Rect2(start-Vector2(8,8),Vector2(length+16,16)),7,COAL,Color("28191c"))
	if v>0:
		cut(Rect2(start-Vector2(4,5),Vector2(length*v*.01+5,10)),4,tint.lightened(.18),tint.darkened(.36))
	var hot=boxes[key].has_point(mouse) or game.drag==key
	jewel(knob,19. if hot else 16.,PEARL if muted else tint)

func audio_settings():
	boxes.clear()
	draw_rect(Rect2(0,0,1600,900),Color("110d19a6"))
	board(SETTINGS)
	crest(Vector2(800,251),302,66)
	label(800,262,"设置",31,PEARL,true,true,5)
	boxes["close_settings"]=Rect2(1059,216,60,60)
	var c=boxes["close_settings"].get_center()
	round_key(c,25,Color("ae4930"),boxes["close_settings"].has_point(mouse))
	for i in [-8,8]:draw_line(c-Vector2(i,8),c+Vector2(i,8),PEARL,4.,true)
	audio_row(true)
	draw_line(Vector2(536,431),Vector2(1064,431),Color("755045"),1.5)
	audio_row(false)
	primary("done",Rect2(684,565,232,62),"完成")

func gauge(r:Rect2,ratio:float,paint:Color,reverse=false):
	cut(r.grow(3),7,Color("141426"),Color("778198"))
	cut(r.grow(2),6,Color("090e1a"),Color("160f19"))
	var amount=r.size.x*clampf(ratio,0.,1.)
	if amount<.5:return
	var fill=Rect2(r.position,Vector2(amount,r.size.y))
	if reverse:fill.position.x=r.end.x-amount
	cut(fill,4,paint.lightened(.20),paint.darkened(.13))
	if amount>8:
		draw_line(fill.position+Vector2(4,3),Vector2(fill.end.x-4,fill.position.y+3),Color(1,1,1,.38),2,true)

func header():
	# Both sides run from the crystal toward the central payday counter.
	atlas.patch(self,"hp_left",Rect2(394,-13,406,133))
	atlas.patch(self,"hp_right",Rect2(800,-13,406,133))
	for t in 2:
		var hp=Rect2(900 if t else 462,46,238,18)
		gauge(hp,float(b.towers[t])/Rules.BASE,Color("fa3d36" if t else "00acff"),t==1)
		var x=965 if t else 635
		cut(Rect2(x-54,18,108,22),8,Color("090b18"),Color("0c1526"))
		cut(Rect2(x-51,19,102,18),6,Color("4f3941"),Color("261e2c"))
		label(x,32,str(b.towers[t]),29,LIGHT,true,true,7)
		art("red" if t else "blue",Rect2(1136 if t else 365,-11,99,112))
	label(800,34,"军饷",26,LIGHT,true,true,5)
	label(800,78,"%d 秒"%ceili(b.remaining),38,GOLD,true,true,7)
	gauge(Rect2(735,90,130,8),b.remaining/Rules.PERIOD,Color("ffd36b"))

	cut(Rect2(7,48,170,54),16,Color("12121e"),Color("0b0e20"))
	cut(Rect2(10,51,164,47),14,Color("655169"),Color("1a1a2c"))
	cut(Rect2(13,53,158,42),12,Color("372536"),Color("211923"))
	art("clock",Rect2(32,66,27,27))
	label(114,88,"%02d:%02d"%[int(b.elapsed/60),int(b.elapsed)%60],24,LIGHT,true,true,5)
	atlas.patch(self,"stage",Rect2(-6,3,316,65))
	label(152,46,"第 %d 关 · %s"%[game.tower.level,Tower.stage(game.tower.level).title],27,LIGHT,true,true,5)

	if game.pause and not game.settings_open:
		button("prepare",Rect2(1284,17,78,54),"备战",STEEL,LIGHT,DIM,18)
		button("reset",Rect2(1366,17,78,54),"重开",STEEL,LIGHT,DIM,18)
	else:
		var speed=Rect2(1321,11,121,66)
		boxes["speed"]=speed
		var hot=speed.has_point(mouse) and not game.settings_open
		atlas.patch(self,"steel",speed.grow(2 if hot else 0),Color(1.2,1.2,1.2) if hot else Color.WHITE)
		var ink=CYAN if game.rate>1 else LIGHT
		for x in [1346,1362]:
			var p=Vector2(x,44)
			draw_colored_polygon([p+Vector2(-2,-14),p+Vector2(16,0),p+Vector2(-2,14)],INK)
			draw_colored_polygon([p+Vector2(0,-11),p+Vector2(13,0),p+Vector2(0,11)],ink)
		label(1404,53,"%d×"%game.rate,24,ink,true,true,4)
	var paused=game.pause and (not game.settings_open or game.was_paused)
	sprite_button("pause","resume" if paused else "pause",Rect2(1448,7,72,74))
	sprite_button("settings","settings",Rect2(1524,7,72,74))
	if game.alert_time>0:label(511,127,"我方水晶正在受击",21,Color("ffbfa1"),true,true,7)
	if b.shout[1]>40.:label(1085,127,"敌军发动战吼",21,RED,true,true,6)
	if b.elapsed>=540:label(800,148,"距终局 %d 秒"%ceili(600.-b.elapsed),20,GOLD,true,true,6)

func card(slot):
	var i=game.tower.roster[slot] if slot<game.tower.roster.size() else -1
	var x=253+slot*90
	var r=Rect2(x,744,82,133)
	if i<0:
		portrait_frame(r,false,-1)
		return
	var d=Rules.UNITS[i]
	var down=b.pressed and b.selected[0]==i
	boxes[slot]=r.grow(4)
	portrait_frame(r,down or (r.has_point(mouse) and not game.settings_open),i,76)
	if b.history[0][i]:
		label(x+55,815,"×%d"%b.history[0][i],15,LIGHT,true,true,5)
	if down:draw_rect(Rect2(x+8,821,66,2),CYAN)
	if down and b.affordable(0,i):
		draw_rect(Rect2(x+8,819,66*(1.-b.cooldown[0]/Rules.TRAIN),4),GOLD)
	label(x+41,841,d.name,14 if i==5 else 17,GOLD if down else LIGHT,true,true,3)
	icon(0,x+11,846,24)
	label(x+53,866,str(d.cost),19,GOLD if b.gold[0]>=d.cost else RED,true,true,2)

func minimap():
	var r=MAP
	boxes["map"]=r
	cut(r.grow(7),8,Color("0d1323"),Color("21344b"))
	cut(r.grow(4),6,Color("438198"),Color("2e5369"))
	cut(r,4,Color("142a3a"),Color("0e2031"))
	var k=r.size.x/Rules.WORLD
	for t in 2:
		var col=Color("ff7167" if t else "3ddcff")
		var start=r.position.x+Rules.GATE*k if t==0 else r.end.x-Rules.GATE*k
		draw_rect(Rect2(start-3,r.position.y+11,6,r.size.y-22),Color(col,.76))
		for s in b.team[t]:
			var y=remap(s.y,Rules.TOP,Rules.BOTTOM,r.position.y+11,r.end.y-11)
			var point=Vector2(r.position.x+s.x*k,y)
			if s.evo:draw_circle(point,5.,GOLD)
			draw_circle(point,3.5,col,true,-1,true)
	var view=Rect2(r.position.x+game.scroll*k,r.position.y+2,Rules.VIEW*k,r.size.y-4)
	draw_rect(view,Color(1,1,1,.055))
	draw_rect(view,LIGHT,false,2.)
	if not game.follow:
		button("front",Rect2(1364,728,144,34),"回前线   F",STEEL,INK,GOLD,16)

func deck_joint(x):
	# Recessed vertical seam with a beveled foot, independent of panel width.
	var p=Vector2(x,735)
	draw_line(p,p+Vector2(0,145),Color("080e1a"),6)
	draw_line(p+Vector2(3,0),p+Vector2(3,145),Color("354666"),2)
	for y in [734,885]:
		var direction=1. if y==734 else -1.
		var anchor=Vector2(x,y)
		var pts=[anchor+Vector2(-20,0),anchor+Vector2(-8,direction*10),anchor+Vector2(8,direction*10),anchor+Vector2(20,0)]
		draw_colored_polygon(pts,Color("263953"))
		draw_polyline(pts,Color("597496"),2,true)

func footer():
	atlas.patch(self,"deck",Rect2(-8,702,1616,210))
	for x in [245,1150,1290]:deck_joint(x)
	for i in 3:
		var y=750+43*i
		art(["coins","income","population"][i],Rect2(37,y+4 if i==0 else y,41 if i==0 else 37,31 if i==0 else 39))
		label(82,y+27,["金币","下次收入","人口"][i],19,LIGHT,false,true,4)
		var value=[str(b.gold[0]),"+"+str(b.income[0]),"%d/%d"%[b.left[0],Rules.FOOD]][i]
		label(200,y+28,value,18 if value.length()>5 else (21 if value.length()>4 else 24),[GOLD,Color("a7f886"),LIGHT][i],true,true,4)
	for i in Rules.SLOTS:card(i)
	var ready=b.wave>0 and b.shout[0]<=.00001
	var r=Rect2(1156,733,129,145)
	boxes["act"]=r
	var hot=r.has_point(mouse) and not game.pause
	var tint=Color(1.15,1.11,1.) if hot else Color.WHITE
	var p=Vector2(1220,791)
	if ready:
		draw_circle(p,68,Color("ff8b1e",.14+.06*sin(game.seconds*5.)),true,-1,true)
	art("horn",Rect2(1152,723,136,136).grow(3 if hot else 0),tint if ready else Color("d8c3bf"))
	if not ready:
		draw_circle(p,51,Color("130f1c8c"))
		draw_arc(p,53,-PI*.5,TAU*(1.-b.shout[0]/Rules.SHOUT_CD)-PI*.5,72,GOLD,4,true)
		label(p.x,p.y+10,"%d"%ceili(b.shout[0]),30,LIGHT,true,true,6)
	cut(Rect2(1151,830,138,52),13,Color("291526"),Color("120f1b"))
	cut(Rect2(1154,833,132,46),11,Color("ffda76"),Color("88512f"))
	cut(Rect2(1158,837,124,38),8,Color("532c25"),Color("281524"))
	label(p.x,864,"全军战吼",23,LIGHT,true,true,5)
	minimap()
	if b.pressed and not b.affordable(0,b.selected[0]):
		label(800,693,"本轮人口不足" if b.left[0]<Rules.UNITS[b.selected[0]].food else "金币不足",19,LIGHT,true,true,6)
	if game.ttl>0 and not game.result and not game.pause:label(800,165,game.toast,22,LIGHT,true,true,7)

func clear_hover():
	last_hover=null
	hover_since=0
	suppressed=false

func suppress_hover():
	suppressed=true
	last_hover=at(mouse)
	queue_redraw()
	suppress_at=mouse
	hover_since=Time.get_ticks_msec()

func soldier_at():
	var selected=null
	var pos=Vector2(mouse.x+game.cam_display,mouse.y)
	for o:Units in game.all_actors:
		if not o.visible:continue
		var delta=pos-o.position
		if delta.y>4 or delta.y< -o.h*o.grow-(20 if o.s.type==2 else 12) or absf(delta.x)>o.h*.44:continue
		if not selected or o.s.y>selected.y:selected=o.s
	return selected

func stat(key,x,y,msg,color=LIGHT):
	art(key,Rect2(x,y-22,28,28))
	label(x+34,y,msg,17,color)

func unit_info(k,unit,x,y):
	var d=Rules.UNITS[k]
	var frame=Rect2(x,y,480,340)
	cut(frame.grow(4),20,Color("080d19"),Color("080d19"))
	cut(frame,17,Color("a9c5e9"),Color("354766"))
	cut(frame.grow(-4),15,Color("111829"),Color("101729"))
	cut(frame.grow(-7),12,Color("263755"),Color("111a2f"))
	portrait_frame(Rect2(x+21,y+18,74,74),false,k)
	var evolved=unit and unit.evo
	var name_text="狂暴雪怪" if evolved else d.name
	var allegiance=("   敌方" if unit.team else "   我方") if unit else ""
	label(x+110,y+48,name_text+allegiance,25,RED if unit and unit.team else LIGHT,false,true,3)
	stat("role",x+110,y+81,Rules.ROLES[k],CYAN)
	stat("heavy_armor" if d.armor else "light_armor",x+261,y+81,"重甲" if d.armor else "轻甲",CYAN)
	cut(Rect2(x+18,y+104,444,42),8,Color("131b30"),Color("172139"))
	stat("coin",x+26,y+131,"%d 金"%d.cost,GOLD)
	stat("population",x+160,y+131,"人口 %d"%d.food,GOLD)
	stat("income",x+292,y+131,"每轮收入 +%d"%d.gain,GOLD)
	var hp_text="%d / %d"%[ceili(unit.hp),unit.cap] if unit else str(d.hp)
	var power=(unit.strength if unit else 1.)*(1.22 if evolved else 1.)
	var speed=(1.35 if unit and unit.buff>0 else 1.)*(1.15 if evolved else 1.)
	var interval=d.rate/(speed*(1.+.05*(unit.surround if unit else 0)))
	stat("health",x+26,y+178,"生命  "+hp_text)
	stat("attack",x+238,y+178,"对轻 / 重甲  %d / %d"%[roundi(d.power[0]*power),roundi(d.power[1]*power)])
	stat("range",x+26,y+216,"射程 %d"%d.reach)
	stat("speed",x+160,y+216,"移速 %d"%roundi(d.speed*speed))
	stat("interval",x+292,y+216,"攻击间隔 %.2f 秒"%interval)
	cut(Rect2(x+17,y+235,446,88),11,Color("153c4c"),Color("102636"))
	art("skill_%d"%k,Rect2(x+24,y+244,70,70))
	label(x+105,y+261,Rules.SKILLS[k],20,CYAN,false,true,2)
	var desc=d.desc
	if k==3 and unit:
		desc="已进化，重拳范围和伤害提升。" if evolved else "已存活 %d / 12 秒，参与击杀 %d / 2。"%[mini(int(unit.age),12),mini(unit.credit,2)]
	var split=desc.length()
	if font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>344.:
		split=desc.rfind("，",20)+1
		if split<8:split=20
	label(x+105,y+286,desc.left(split),16,LIGHT,false,false)
	if split<desc.length():label(x+105,y+309,desc.substr(split),16,LIGHT,false,false)

func tip():
	var h=at(mouse)
	var k=-1
	var unit=null
	var menu=game.screen=="prepare"
	if h is int and h<game.tower.roster.size():k=game.tower.roster[h]
	elif h is String:
		if h.begins_with("unit_") or h.begins_with("intel_"):k=int(h.get_slice("_",1))
		elif h.begins_with("slot_"):k=game.tower.roster[int(h.get_slice("_",1))]
	elif menu and Rect2(1100,588,298,92).has_point(mouse):
		k=preview
		h="skill_%d"%preview
	elif not menu and mouse.y<BOTTOM and mouse.y>105:
		unit=soldier_at()
		if unit:
			k=unit.type
			h="soldier_%d"%unit.id
	if not is_same(h,last_hover):
		if not (suppressed and mouse.distance_to(suppress_at)<4. and unit):suppressed=false
		hover_since=Time.get_ticks_msec()
		last_hover=h
	if suppressed and mouse.distance_to(suppress_at)>10. and unit:suppressed=false
	if game.b.pressed or game.drag!="" or suppressed or (not game.pause and Time.get_ticks_msec()-hover_since<225):return
	if k>=0:
		var x=clampf(mouse.x-240.,12.,1108.)
		var y=360.
		if unit or menu:
			x=mouse.x+24 if mouse.x<1080 else mouse.x-504
			y=clampf(mouse.y-170,14.,544.)
			if menu and mouse.y>750:y=370.
			if menu and h.begins_with("unit_"):
				var card=library.card_at(mouse)
				x=card.position.x-502 if card.position.x>550 else card.end.x+20
				y=clampf(card.get_center().y-170,155.,307.)
		unit_info(k,unit,x,y)
	elif not game.pause and (h=="act" or h=="map"):
		var msg="战吼使在场友军加速 35%，减伤 25%，持续 5 秒" if h=="act" else "点按或拖动小地图，按 F 回到前线"
		box(Rect2(1090,647,486,48),PANEL,INK,0,8)
		label(1333,678,msg,18,LIGHT,true)

func modal():
	draw_rect(Rect2(0,0,1600,900),Color(.02,.04,.10,.66))
	board(Rect2(415,168,770,554))
	var msg=["攻破敌方水晶","我方水晶失守","势均力敌"][b.won]
	if b.elapsed>=Rules.TIME_LIMIT:msg=["守城获胜","惜败","势均力敌"][b.won]
	icon(5 if b.won==1 else 3,751,198,98)
	label(800,349,msg,44,LIGHT,true)
	label(800,398,"第 %d 关    %s    ·    %02d:%02d"%[b.level,Tower.stage(b.level).title,int(b.elapsed/60),int(b.elapsed)%60],22,DIM,true)
	label(800,451,"击败 %d 名敌军     进化 %d 只雪怪"%[b.kills[0],b.evolved[0]],22,LIGHT,true)
	label(800,494,"我方水晶  %d       敌方水晶  %d"%b.towers,23,CYAN,true)
	if game.save_error:label(800,536,"本地存档写入失败",17,RED,true)
	button("stages",Rect2(461,584,176,65),"选择关卡",SLATE,INK)
	button("reset",Rect2(654,584,181,65),"重新挑战",SLATE,INK)
	primary("next" if b.won==0 else "prepare",Rect2(854,584,276,65),"下一关备战" if b.won==0 else "调整阵容")

func _draw():
	b=game.b
	modes.layer.visible=game.screen=="modes"
	library.back.visible=game.screen=="prepare"
	if not library.back.visible:display_idle(-1)
	boxes.clear()
	match game.screen:
		"title":modes.title(self)
		"modes":modes.draw(self)
		"stages":stages()
		"prepare":
			prepare()
			if not presets_open and not game.settings_open and not library.tracking:tip()
		"battle":
			header()
			footer()
			if not b.wave and not game.pause:countdown()
			if game.result:
				boxes.clear()
				modal()
			else:
				if game.pause and not game.settings_open:
					plate(Rect2(731,343,138,58),STEEL,14.,3.)
					label(800,383,"暂停",30,LIGHT,true)
				if not game.settings_open and (b.wave or game.pause):tip()
	if game.settings_open:audio_settings()
	if game.show_fps:label(24,123,"%d FPS    %d 兵"%[game.last_fps,game.sprites.size()],18,CYAN,false,true,4)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if at(mouse)!=null else Input.CURSOR_ARROW)
