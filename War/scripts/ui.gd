extends "res://scripts/unit_art.gd"
var library=preload("res://scripts/library.gd").new()
var lineup_drag=preload("res://scripts/lineup_drag.gd").new()
var presets_open=false
var report=preload("res://scripts/battle_report.gd").new()
var test_bar=preload("res://scripts/test_bar.gd").new()
var orders=preload("res://scripts/recruit_bar.gd").new()
var legion=preload("res://scripts/legion_badge.gd").new()
const PRESET_NAMES=["阵容一","阵容二","阵容三"]
const ModeMenu=preload("res://scripts/modes.gd")
var modes=ModeMenu.new()
var summit=preload("res://scripts/summit.gd").new()
const Tower=preload("res://scripts/tower.gd")
const Units=preload("res://scripts/soldier.gd")
var models={}
var displayed=-1
var preview=-1
var camp=preload("res://scripts/camp.gd").new()
var preset:int:
	get:return game.tower.active_preset
var world=preload("res://scripts/world.gd").new()
var expedition=preload("res://scripts/expedition.gd").new()
const PANEL=Color("39271ffa")
const SLATE=TIMBER
const CYAN=AQUA
const BOTTOM=718
const SETTINGS=Rect2(370,140,860,546)
const VOLUME=Rect2(660,310,420,52)
const MUSIC_VOLUME=Rect2(660,224,420,52)
const MAP=Rect2(1306,766,257,93)
const GOLD=Color("ffca60")
const INK=COAL
const BLUE=Color("2aa8e8")
const RED=Color("e23b3b")
var game
var boxes={}
var mouse=Vector2.ZERO
var b
var last_hover
var styles={}
var suppressed=false
var suppress_at=Vector2.ZERO
var hover_since=0
var focused_key
var focus_time:=0.
func focus_amount(key):
	return smoothstep(0.,.15,focus_time) if is_same(key,focused_key) else 0.

func button_motion(key,r):
	var f=focus_amount(key)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		r.position.y+=2.
		return r
	r.position.y-=roundf(2.*f)
	return r.grow(roundf(1.5*f))
func _process(dt):
	var target=at(mouse)
	if not is_same(focused_key,target):
		focused_key=target
		focus_time=0.
	if target is String and focus_time<.42:
		focus_time+=dt
		queue_redraw()
	if game.screen=="prepare" and not game.settings_open:
		camp.advance(dt,preview)
		if not game.duel.in_room:camp.scroll(dt,self)
		camp.update_showcase(self)
		lineup_drag.advance(dt)
	report.age=report.age+dt if game.result else 0.
	if game.screen=="battle":
		legion.advance(self,dt)
		if not game.pause and not game.result and not game.transition.active:orders.advance(self,game.b,dt)
	if game.screen=="title":summit.advance(self,dt)
	if game.screen=="modes":modes.animate(self,dt)
	else:modes.hover.fill(0.)

const Trim=preload("res://scripts/battle_trim.gd")
var trim_texture
func _ready():
	trim_texture=Trim.create(self)
	camp.setup(self)
	orders.setup(self)
	world.setup(self)
	legion.setup(self)
	summit.setup(self)
	modes.setup(self)
	library.setup(self)
	lineup_drag.setup(self)
	# Keep the full-resolution skeletons behind labels, hover cards and dialogs.
	library.back.z_index=-40
	for id in Characters.SETS.size():
		var data=Characters.SETS[id]
		if not data.model or not data.live_preview:continue
		var actor=data.model.instantiate()
		models[id]=actor
		actor.position=data.preview_position
		actor.scale=Vector2.ONE*data.preview_scale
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
		actor.position=Characters.SETS[id].preview_position
		actor.scale=Vector2.ONE*Characters.SETS[id].preview_scale
		actor.process_mode=Node.PROCESS_MODE_INHERIT
		var player=actor.get_node("AnimationPlayer")
		player.clear_queue()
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
	if not game.show_damage:return
	canvas.draw_string_outline(bold,pos,msg,0,-1,23,5,Color(INK,a))
	canvas.draw_string(bold,pos,msg,0,-1,23,Color(GOLD,a))
func at(pos):
	if game.transition.active:return null
	if test_bar.opened and not game.settings_open and test_bar.PANEL.has_point(pos):
		return "test_bar" if test_bar.hit(pos)>=0 else null
	if game.screen=="prepare" and not game.settings_open:
		if legion.opened or (not presets_open and legion.KEY.has_point(pos)):return "legion"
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
	var offset=game.transition.top if game.screen=="battle" else Vector2.ZERO
	boxes[key]=hit if hit.has_area() else r
	var hot=(not game.settings_open or key=="done") and boxes[key].has_point(mouse)
	if hot:r=button_motion(key,r)
	if texture_key=="gold":action_face(r,hot)
	elif texture_key in ["steel","teal"]:plate(r,LEATHER,12.,3.,hot)
	else:
		var p=r.get_center()
		var radius=minf(r.size.x,r.size.y)*.425
		round_key(p,radius,LEATHER,hot)
		var angle=.31*focus_amount(key) if hot and texture_key in ["gear","settings"] else 0.
		draw_set_transform(p+offset,angle,Vector2.ONE*radius/33.)
		match texture_key:
			"gear","settings":
				for i in 8:
					var a=Vector2.from_angle(TAU*i/8)
					draw_line(a*10,a*19,PEARL,7,true)
				draw_circle(Vector2.ZERO,14,PEARL,true,-1,true)
				draw_circle(Vector2.ZERO,6,COAL,true,-1,true)
			"home":
				draw_colored_polygon([Vector2(-19,0),Vector2(0,-17),Vector2(19,0)],PEARL)
				draw_rect(Rect2(-13,-2,26,16),PEARL)
				draw_rect(Rect2(-4,4,8,10),COAL)
			"back":
				draw_colored_polygon([Vector2(-19,0),Vector2(-2,-16),Vector2(-2,-6),Vector2(16,-6),Vector2(16,6),Vector2(-2,6),Vector2(-2,16)],PEARL)
			"exit":
				for d in [-1,1]:draw_line(Vector2(12*d,12),Vector2(-12*d,-12),PEARL,6,true)
			"pause":
				for x in [-11,4]:draw_rect(Rect2(x,-13,7,26),PEARL)
			"resume":draw_colored_polygon([Vector2(-9,15),Vector2(15,0),Vector2(-9,-15)],PEARL)
		draw_set_transform(offset)
	return r

func button(id,r,msg,_base,_edge,_text_color=LIGHT,sz=21):
	boxes[id]=r
	var hot=r.has_point(mouse) and not game.settings_open
	if hot:r=button_motion(id,r)
	plate(r,LEATHER,10.,3.,hot)
	sheet(r.grow(-4),7.,hot)
	var p=r.get_center()
	label(p.x,p.y+sz*.36,msg,sz,SEPIA,true)

func face(i,x,y,w,h):
	var region=portrait_region(i)
	var crop=Vector2(region.size.x,minf(region.size.y,region.size.x*h/w))
	var center=region.get_center()
	var well=Rect2(x,y,w,h)
	if i>=13:portrait_back(corners(well,1.),well,i)
	draw_texture_rect_region(portrait_texture(i),well,Rect2(center-crop*.5,crop))

func primary(key,r,msg):
	var face_rect=sprite_button(key,"gold",r)
	var p=face_rect.get_center()
	if is_same(focused_key,key) and focus_time<.37 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var t=focus_time/.37
		var shine=p+Vector2((t-.5)*(r.size.x-58),-r.size.y*.5+9)
		draw_line(shine-Vector2(17,0),shine+Vector2(17,0),Color(PEARL,.89*sin(PI*t)),2.7,true)
		draw_line(shine-Vector2(0,6),shine+Vector2(0,6),Color(LIGHT,.95*sin(PI*t)),2.,true)
	var size=46 if r.size.y>100 else (28 if r.size.y>=68 else 23)
	label(p.x,p.y+size*.35,msg,size,Color("fff6d6"),true,true,roundi(size*.21))

func nav(key,x,y,w,msg):
	button(key,Rect2(x,y,w,46),msg,STEEL,DIM,LIGHT,19)

func stages():
	expedition.paint(self)

const LanMenu=preload("res://scripts/lan_menu.gd")
func prepare():
	var t=game.tower
	var data=Tower.stage(t.level)
	plaque(Rect2(78,88,179,65))
	label(167,131,"兵种库",29,SEPIA,true)
	plate(Rect2(276,110,157,39),TIMBER,9.,2.)
	sprite_button("lanback" if game.duel.in_room else "stages","back",Rect2(23,8,75,75))
	var drop=roundf(-68.*game.transition.settle(.14,.35))
	plaque(Rect2(117,12+drop,257,66))
	label(245,58+drop,"出战准备",34,SEPIA,true)
	var cap=Tower.SLOTS if game.duel.in_room else Tower.capacity(t.level)
	if not game.duel.in_room:sprite_button("title","home",Rect2(1440,11,64,64))
	sprite_button("settings","gear",Rect2(1518,11,63,62))
	label(354,136,"共 %d 种"%library.catalog.size(),19,PEARL,true)
	library.tabs()
	library.queue_redraw()
	if game.duel.in_room:
		LanMenu.briefing(self)
		camp.scenery(self,"meadow")
	else:
		camp.briefing(self,data,t.level)
		camp.scenery(self,Tower.terrain_key(t.level))
	display_idle(preview)
	if preview>=0 and not models.has(preview):
		var pack=Characters.SETS[preview]
		var image=pack.illustration
		var lift=sin(Time.get_ticks_msec()*.003)*3.
		var bounds=Rect2(1090,206,326,326) if preview==0 or pack.model else Rect2(1028,194+lift,450,397)
		var fit=bounds.size/image.get_size()
		var size=image.get_size()*minf(fit.x,fit.y)
		draw_texture_rect(image,Rect2(bounds.get_center()-size*.5,size),false)
	if preview>=0:
		crest(Vector2(1253,567),244,51)
		label(1253,578,Rules.UNITS[preview].name,29,LIGHT,true,true,5)
		plaque(Rect2(1108,600,304,73))
		label(1290,645,Rules.SKILLS[preview],27,SEPIA,true)
		art("skill_%d"%preview,Rect2(1090,593,87,87))
	else:
		label(1253,579,"点击兵种查看",24,PEARL,true,true,5)
	plate(Rect2(43,675,397,76),LEATHER,16.)
	art("helmet",Rect2(75,690,43,46))
	label(139,723,"出战阵容  %d / %d"%[mini(t.roster.size(),cap),cap],30,LIGHT,false,true,5)
	lineup_drag.paint()
	if game.duel.in_room:
		primary("lanready",Rect2(1181,750,380,126),"取消准备" if game.duel.ready[game.duel.side] else "准备就绪")
	else:primary("challenge",Rect2(1181,750+roundf(86.*game.transition.settle(.245,.32)),380,126),"开始挑战")
	if lineup_drag.dragging:
		preset_controls()
		lineup_drag.ghost()
		return
	var msg=game.toast if game.ttl>0 else ""
	if game.pending_unit>=0:msg="点击下方头像，换上"+Rules.UNITS[game.pending_unit].name
	if not game.duel.in_room and camp.panel.has_point(mouse):msg=data.intel
	preset_controls()
	if not presets_open and boxes.get("save_%d"%preset,Rect2()).has_point(mouse) and msg=="":msg="保存兵种和指挥官到"+PRESET_NAMES[preset]
	if msg!="" and not presets_open and not legion.opened:
		plate(Rect2(451,612,544,55),TIMBER,14.,3.)
		label(723,647,msg,19,LIGHT,true,true,3)

func preset_row(j):
	return Rect2(671,440+j*74,455,67)

func preset_controls():
	if presets_open:
		var frame=Rect2(658,427,481,243)
		plate(frame,STEEL,19.,4.)
		recess(frame.grow(-6),15.)
		for j in PRESET_NAMES.size():
			var r=preset_row(j)
			var y=r.position.y
			var active=preset==j
			var hot=r.has_point(mouse)
			plate(r,LEATHER if active else TIMBER,10.,2.,hot)
			if active:trace(r,11.,AQUA,2.)
			label(692,y+42,PRESET_NAMES[j],24,CYAN if active else LIGHT,false,true,3)
			var lineup=game.tower.lineup(j)
			if lineup.is_empty():label(854,y+41,"空阵容",19,DIM,true)
			else:
				for i in mini(3,lineup.size()):
					portrait_frame(Rect2(784+i*36,y+15,36,37),false,lineup[i])
				label(937,y+41,"%d / %d"%[lineup.size(),Rules.SLOTS],18,PEARL,true)
			var key=game.tower.equipped(j)
			legion.icon(self,key,Vector2(1001,y+33),20.)
			draw_arc(Vector2(1001,y+33),21,0,TAU,48,legion.SKILLS[key].color,1.5,true)
			label(1070,y+40,legion.LEADERS[key].name,19,LIGHT,true)
	var bar=Rect2(840,679,299,62)
	var save_rect=Rect2(bar.end.x-74,bar.position.y,74,bar.size.y)
	var selector=Rect2(bar.position,Vector2(bar.size.x-save_rect.size.x,bar.size.y))
	boxes["presets"]=selector
	boxes["save_%d"%preset]=save_rect
	var enabled=not game.settings_open and not legion.opened and not lineup_drag.dragging
	var hot=enabled and selector.has_point(mouse)
	var save_hot=enabled and not presets_open and save_rect.has_point(mouse)
	plate(bar,TIMBER,11.,3.)
	var divider=save_rect.position+Vector2(0,10)
	draw_line(divider,divider+Vector2(0,42),COAL,3.)
	draw_line(divider+Vector2.RIGHT,divider+Vector2(1,42),BRONZE,1.)
	label(931,720,PRESET_NAMES[preset],26,AQUA if hot or presets_open else LIGHT,true,true,4)
	var d=-1 if presets_open else 1
	var p=Vector2(1025,710)
	var arrow=PackedVector2Array([p+Vector2(-13,-7*d),p+Vector2(13,-7*d),p+Vector2(0,10*d)])
	draw_polyline([arrow[0],arrow[1],arrow[2],arrow[0]],INK,5.,true)
	draw_colored_polygon(arrow,PEARL)
	var edge=46 if save_hot else 40
	art("check" if game.pending_save==preset else "save",Rect2(save_rect.get_center()-Vector2.ONE*edge*.5,Vector2.ONE*edge))

func countdown():
	var begin=game.opening>0.
	var phase=1.-game.opening/.82 if begin else ceili(game.countdown)-game.countdown
	var pop=1.+.36*pow(1.-minf(phase/.24,1.),3.)-.07*sin(PI*minf(phase/.24,1.))
	var alpha=1.-smoothstep(.66,1.,phase)
	var y=360-26*smoothstep(.61,1.,phase)
	var msg="战斗开始" if begin else str(ceili(game.countdown))
	var size=roundi((76 if begin else 138)*pop)
	var pos=Vector2(800-bold.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,y+size*.34)
	draw_string_outline(bold,pos+Vector2(0,6),msg,0,-1,size,15,Color(COAL,alpha))
	draw_string_outline(bold,pos,msg,0,-1,size,11,Color("763118",alpha))
	draw_string(bold,pos,msg,0,-1,size,Color(PEARL,alpha))
	if not begin:label(800,688,"按住连续出兵，另一指可拖动战场" if game.mobile else "点击出兵，按住连续出兵",24,PEARL,true,true,6)

func audio_row(is_music:bool):
	var track=MUSIC_VOLUME if is_music else VOLUME
	var key="music_volume" if is_music else "volume"
	var toggle="music_mute" if is_music else "mute"
	var muted=game.music_mute if is_music else game.mute
	var v=0 if muted else (game.music_volume if is_music else game.volume)
	var y=track.get_center().y
	var p=Vector2(456,y)
	var tint=COPPER if is_music else PAPER
	var ink=DIM if muted else PEARL
	boxes[toggle]=Rect2(p-Vector2(34,34),Vector2(68,68))
	round_key(p,30.,TIMBER if muted else LEATHER,boxes[toggle].has_point(mouse))
	if is_music:
		draw_polyline([p+Vector2(-7,8),p+Vector2(-7,-8),p+Vector2(9,-12),p+Vector2(9,5)],ink,3.,true)
		draw_line(p+Vector2(-7,-5),p+Vector2(9,-9),ink,3.,true)
		for q in [Vector2(-11,9),Vector2(5,6)]:draw_circle(p+q,5,ink,true,-1,true)
	else:
		draw_colored_polygon([p+Vector2(-13,-5),p+Vector2(-7,-5),p+Vector2(0,-11),p+Vector2(0,11),p+Vector2(-7,5),p+Vector2(-13,5)],ink)
		for radius in [6,12]:draw_arc(p,radius,-.8,.8,16,ink,2.5,true)
	if muted:
		draw_line(p-Vector2(14,14),p+Vector2(14,14),COAL,6,true)
		draw_line(p-Vector2(14,14),p+Vector2(14,14),COPPER,3.5,true)
	label(513,y+10,"背景音乐" if is_music else "游戏音效",27,LIGHT)
	label(1150,y+10,str(v)+"%",26,DIM if muted else LIGHT,true)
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

func settings_switch(key:String,title:String,x:float,y:float,on:bool):
	var r=Rect2(x,y-32,318,64)
	boxes[key]=r
	var hot=r.has_point(mouse)
	label(x+4,y+10,title,27,PEARL if hot else LIGHT)
	var slot=Rect2(x+218,y-20,92,40)
	box(slot.grow(3),COAL,INK,2,23)
	box(slot,Color("798b2c") if on else TIMBER,PEARL if hot else COPPER,3,20)
	var p=Vector2(slot.position.x+(71 if on else 21),y)
	draw_circle(p+Vector2(0,2),17,COAL,true,-1,true)
	draw_circle(p,16,Color("d9a875"),true,-1,true)
	draw_circle(p-Vector2(0,1),14,PEARL,true,-1,true)

func audio_settings():
	boxes.clear()
	draw_rect(Rect2(0,0,1600,900),Color("170c08a8"))
	board(SETTINGS)
	crest(Vector2(800,155),354,74)
	label(800,168,"设置",36,PEARL,true,true,5)
	boxes["close_settings"]=Rect2(1166,120,64,64)
	var c=boxes["close_settings"].get_center()
	round_key(c,28,LEATHER,boxes["close_settings"].has_point(mouse))
	for i in [-9,9]:draw_line(c-Vector2(i,9),c+Vector2(i,9),PEARL,5.,true)
	audio_row(true)
	audio_row(false)
	draw_line(Vector2(415,391),Vector2(1185,391),Color("92654c"),1.5)
	settings_switch("ambience","环境动效",444,442,game.land.ambience)
	settings_switch("shake","重击震动",846,442,game.shake)
	settings_switch("damage","伤害数字",444,510,game.show_damage)
	settings_switch("fps","显示帧率",846,510,game.show_fps)
	primary("done",Rect2(660,573,280,76),"完成")

func gauge(r:Rect2,ratio:float,paint:Color,reverse=false):
	cut(r.grow(3),7,Color("93663e"),Color("fff3cc"))
	cut(r.grow(2),6,COAL,WELL)
	var amount=r.size.x*clampf(ratio,0.,1.)
	if amount<.5:return
	var fill=Rect2(r.position,Vector2(amount,r.size.y))
	if reverse:fill.position.x=r.end.x-amount
	cut(fill,4,paint.lightened(.20),paint.darkened(.13))
	if amount>8:
		draw_line(fill.position+Vector2(4,3),Vector2(fill.end.x-4,fill.position.y+3),Color(1,1,1,.38),2,true)

func notice(x,y,msg,size=20,col=PEARL):
	var width=bold.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var r=Rect2(x-width*.5-18,y-size-7,width+36,size+20)
	cut(r.grow(2),12.,Color("a67950"),Color("4e301f"))
	cut(r,10.,Color("442b1ef9"),Color("291d18f9"))
	label(x,y,msg,size,col,true)

func header():
	Trim.stamp(self,trim_texture,Trim.TOP,Vector2.ZERO)
	label(114,91,"%02d:%02d"%[int(b.elapsed/60),int(b.elapsed)%60],23,LIGHT,true)
	var heading="第 %d 关 · %s"%[game.tower.level,Tower.stage(game.tower.level).title]
	if b.duel:heading="红方  ·  右侧出兵" if b.local_side else "蓝方  ·  左侧出兵"
	label(160,42,heading,24,SEPIA,true)
	for side in 2:
		var hp=Rect2(897 if side else 518,31,185,19)
		gauge(hp,float(b.towers[side])/Rules.BASE,RED if side else BLUE,side==1)
		label(1130 if side else 470,50,str(b.towers[side]),25,SEPIA,true)
		jewel(Vector2(1190 if side else 410,40),21.,RED if side else BLUE)
	label(800,32,"军 饷",20,PEARL,true)
	label(800,65,"%d 秒"%ceili(b.remaining),30,GOLD,true,true,3)
	gauge(Rect2(742,76,116,7),b.remaining/Rules.PERIOD,AMBER)
	if b.duel:
		button("lanquit",Rect2(1288,13,150,61),"确认认输" if game.duel.confirm_until>Time.get_ticks_msec() else "认输",TIMBER,COAL,PEARL,22)
	elif game.pause and not game.settings_open:
		button("prepare",Rect2(1284,17,78,54),"备战",STEEL,LIGHT,DIM,18)
		button("reset",Rect2(1366,17,78,54),"重开",STEEL,LIGHT,DIM,18)
	else:
		var speed=Rect2(1321,11,121,66)
		boxes["speed"]=speed
		var hot=speed.has_point(mouse) and not game.settings_open
		plate(speed,LEATHER,14.,4.,hot)
		var ink=PEARL
		for x in [1346,1362]:
			var p=Vector2(x,44)
			draw_colored_polygon([p+Vector2(-2,-14),p+Vector2(16,0),p+Vector2(-2,14)],INK)
			draw_colored_polygon([p+Vector2(0,-11),p+Vector2(13,0),p+Vector2(0,11)],ink)
		label(1404,53,"%d×"%game.rate,24,ink,true,true,4)
	var paused=game.pause and (not game.settings_open or game.was_paused)
	if not b.duel or (b.wave and not game.result):
		sprite_button("pause","resume" if paused else "pause",Rect2(1448,7,72,74))
	sprite_button("settings","settings",Rect2(1524,7,72,74))
	var line=244 if test_bar.opened else 127
	if game.alert_time>0:notice(339,line,"我方水晶正在受击",21,PEARL)
	if not b.duel and b.shout[1]>40.:notice(1260,line,"敌军发动战吼",21,PEARL)
	if b.elapsed>=540:notice(800,line+91,"距终局 %d 秒"%ceili(600.-b.elapsed))

func pause_offer():
	var d=game.duel
	var waiting=d.requester==d.side
	var y=225 if test_bar.opened else 110
	var left=590 if waiting else 546
	var seconds=maxi(0,ceili((d.deadline-Time.get_ticks_msec())*.001))
	plate(Rect2(left,y,2*(800-left),78),TIMBER,12.,4.,false)
	label(left+143,y+47,("等待对方确认" if waiting else "对方申请暂停")+"  %d 秒"%seconds,22,PEARL,true)
	if waiting:
		button("lanwithdraw",Rect2(left+284,y+10,124,58),"撤回",LEATHER,GOLD,PEARL,22)
	else:
		button("landecline",Rect2(left+278,y+10,102,58),"拒绝",LEATHER,GOLD,PEARL,22)
		button("lanaccept",Rect2(left+390,y+10,106,58),"同意",LEATHER,GOLD,PEARL,22)

func card(slot):
	var i=b.allowed[slot] if slot<b.allowed.size() else -1
	var x=0
	var r=Rect2(0,0,82,133)
	Trim.stamp(self,trim_texture,Rect2(-Trim.PAD,Trim.CARD),Trim.card_position(i))
	if i<0:
		if slot>=Tower.capacity(b.level):
			art("lock",Rect2(21,45,40,40))
		return
	var d=Rules.UNITS[i]
	var down=b.pressed and b.selected[b.local_side]==i
	focus_portrait(Rect2(5,5,72,71),i,orders.clock,orders.zoom[slot])
	if down or orders.zoom[slot]>.4:trace(r.grow(-1),10.,accent(i),2.5)
	if b.history[b.local_side][i]:
		label(x+55,71,"×%d"%b.history[b.local_side][i],15,LIGHT,true,true,5)
	if down:draw_rect(Rect2(x+8,77,66,2),PAPER)
	if down and b.affordable(b.local_side,i):
		draw_rect(Rect2(x+8,75,66*(1.-b.cooldown[b.local_side]/b.repeat_span),4),GOLD)
	label(x+41,97,d.name,14 if i==5 else 17,SEPIA,true)
	label(x+53,122,str(d.cost),19,SEPIA if b.gold[b.local_side]>=d.cost else Color("9b4b33"),true)

# A shared antialiased dot batches the minimap instead of tessellating
# hundreds of tiny circles each time a unit moves.
var map_dot:GradientTexture2D
func minimap():
	if not map_dot:
		map_dot=GradientTexture2D.new()
		map_dot.width=24
		map_dot.height=24
		map_dot.fill=GradientTexture2D.FILL_RADIAL
		map_dot.fill_from=Vector2(.5,.5)
		map_dot.fill_to=Vector2(1.,.5)
		map_dot.gradient=Gradient.new()
		map_dot.gradient.offsets=PackedFloat32Array([.72,1.])
		map_dot.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var r=MAP
	boxes["map"]=r
	recess(r.grow(5),10.)
	for j in 3:
		var y=r.position.y+22+j*24
		draw_line(Vector2(r.position.x+4,y),Vector2(r.end.x-4,y),Color("c5a27630"),1.)
	var k=r.size.x/Rules.WORLD
	for t in 2:
		var col=RED if t else BLUE
		var start=r.position.x+Rules.GATE*k if t==0 else r.end.x-Rules.GATE*k
		draw_rect(Rect2(start-3,r.position.y+11,6,r.size.y-22),Color(col,.76))
		for s in b.team[t]:
			var y=remap(s.y,Rules.TOP,Rules.BOTTOM,r.position.y+11,r.end.y-11)
			var point=Vector2(r.position.x+s.x*k,y)
			if s.evo:draw_texture_rect(map_dot,Rect2(point-Vector2(6,6),Vector2(12,12)),false,GOLD)
			draw_texture_rect(map_dot,Rect2(point-Vector2(4,4),Vector2(8,8)),false,col)
	var view=Rect2(r.position.x+game.scroll*k,r.position.y+2,Rules.VIEW*k,r.size.y-4)
	draw_rect(view,Color(1,1,1,.055))
	draw_rect(view,LIGHT,false,2.)
	if not game.follow:
		if game.mobile:
			button("front",Rect2(1346,717,180,46),"回前线",STEEL,INK,GOLD,22)
		else:button("front",Rect2(1364,728,144,34),"回前线   F",STEEL,INK,GOLD,16)

func footer():
	Trim.stamp(self,trim_texture,Trim.BOTTOM,Vector2(0,120))
	for i in 3:
		var y=750+43*i
		var pulse=orders.payout.gold_hit if i==0 else (orders.payout.food_hit if i==2 else 0.)
		if game.result:pulse=0.
		var icon_rect=Rect2(31,y+4 if i==0 else y,41 if i==0 else 37,31 if i==0 else 39)
		if pulse>0.:
			pulse*=.75+.25*sin(orders.payout.age*39.)
			var tint=GOLD if i==0 else AQUA
			cut(Rect2(29,y-1,208,41),9.,Color(tint,.35*pulse),Color(tint,.06*pulse))
			orders.payout.glow(self,icon_rect.get_center(),42.,Color(tint,pulse))
			icon_rect=icon_rect.grow(5.*pulse)
		art(["coins","income","population"][i],icon_rect)
		label(74,y+27,["金币","下次收入","人口"][i],19,LIGHT,false,true,4)
		var value=[str(b.gold[b.local_side]),"+"+str(b.income[b.local_side]),"%d/%d"%[b.left[b.local_side],Rules.FOOD]][i]
		var size=18 if value.length()>5 else (21 if value.length()>4 else 24)
		var ink=[GOLD,Color("93df80"),LIGHT][i]
		label(200,y+28-roundf(pulse*3.),value,size+roundi(3.*pulse),ink.lerp(Color.WHITE,pulse),true,true,4)
	orders.paint(self,b)
	boxes["act"]=legion.AREA
	legion.paint(self,b)
	minimap()
	if not game.pause and b.pressed and not b.affordable(b.local_side,b.selected[b.local_side]):
		notice(800,616,"本轮人口不足" if b.left[b.local_side]<Rules.UNITS[b.selected[b.local_side]].food else "金币不足")
	if game.ttl>0 and not game.result and not game.pause:
		var toast_y=294 if test_bar.opened else (206 if b.encounter else 183)
		if b.duel and game.duel.requester>=0:toast_y+=72
		if orders.payout.age<.98:toast_y+=48
		notice(800,toast_y,game.toast,22)

var inspected_actor
func highlight(unit):
	var actor=game.sprites.get(unit.id) if unit else null
	if actor==inspected_actor:return
	if is_instance_valid(inspected_actor):inspected_actor.inspect(false)
	inspected_actor=actor
	if actor:actor.inspect(true)

func clear_hover():
	highlight(null)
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
	var pos=mouse-game.field.position
	for o:Units in game.all_actors:
		if not o.visible:continue
		var delta=pos-o.position
		if delta.y>4 or delta.y< -o.h*o.grow-(20 if o.s.type==2 else 12) or absf(delta.x)>o.h*.44:continue
		if not selected or o.s.y>selected.y:selected=o.s
	if selected and selected.y<Units.TowerDepth.FOOT_Y:
		for tower in game.land.towers:
			if tower.covers(pos):return null
	return selected

const INFO_SIZE=Vector2(528,440)

func stat_cell(p:Vector2,key,title,value,color=LIGHT):
	art(key,Rect2(p.x,p.y-21,25,25))
	label(p.x+33,p.y,title,18,DIM)
	draw_string(bold,p+Vector2(106,0),str(value),HORIZONTAL_ALIGNMENT_RIGHT,114,18,color)

func unit_info(k,unit,x,y):
	var wisp=unit and unit.summoned
	var d=Rules.WISP if wisp else Rules.UNITS[k]
	var frame=Rect2(x,y,INFO_SIZE.x,INFO_SIZE.y)
	plate(frame,LEATHER,19.,4.)
	recess(frame.grow(-8),12.)
	if wisp:draw_texture_rect(preload("res://art/characters/15_萤灯灵猫/晶光小偶.png"),Rect2(x+15,y+26,89,56),false)
	else:portrait_frame(Rect2(x+24,y+18,72,72),false,k)
	var evolved=unit and unit.evo
	var title="狂暴雪怪" if evolved else d.name
	if unit and b.encounter and unit==b.encounter.unit:title=b.encounter.title
	label(x+112,y+47,title,26,PEARL)
	if unit:label(x+462,y+46,"敌方" if unit.team!=b.local_side else "我方",18,Color("ff9b84") if unit.team else Color("80ceff"),true)
	label(x+113,y+79,"战术定位",17,DIM)
	label(x+194,y+80,Rules.Units.ROLES[d.role],20,GOLD)
	art("heavy_armor" if d.armor=="heavy" else "light_armor",Rect2(x+284,y+59,24,24))
	label(x+315,y+79,Rules.Units.ARMOR_NAMES[d.armor]+"  ·  "+Rules.Units.ATTACK_NAMES[d.attack],18,DIM)
	label(x+257,y+46,d.hint,18,AQUA)
	var stats={"health":1.,"damage":1.}
	if not unit and game.screen=="prepare" and not str(at(mouse)).begins_with("intel_"):
		var profile=legion.LEADERS[game.tower.equipped()]
		if profile.has("modifier"):stats=Rules.Units.modifiers(k,0,[profile.modifier])
	elif not unit and game.screen=="battle" and not b.stat_cache[b.local_side].is_empty():
		stats=b.stat_cache[b.local_side][k]
	var hp_text="%d / %d"%[ceili(unit.hp),unit.cap] if unit else str(roundi(d.hp*stats.health))
	var power=(unit.strength if unit else stats.damage)*(Rules.Units.PERKS.evolve_power if evolved else 1.)
	var speed=(1.35 if unit and unit.buff>0 else 1.)*(Rules.Units.PERKS.evolve_speed if evolved else 1.)
	var interval=d.rate/(speed*(1.+Rules.Units.PERKS.swarm_speed*(unit.surround if unit else 0)))
	var left=Vector2(x+28,y+131)
	var right=Vector2(x+280,y+131)
	var row=Vector2(0,43)
	for j in [0,2]:cut(Rect2(x+19,y+102+j*43,490,41),7.,Color("4e3526"),Color("493124"))
	draw_line(Vector2(x+264,y+107),Vector2(x+264,y+266),Color("795238"),1.4)
	stat_cell(left,"coin","招募费用",d.cost,GOLD)
	stat_cell(right,"income","每轮收入","+%d"%d.gain,GOLD)
	stat_cell(left+row,"health","生命",hp_text)
	stat_cell(right+row,"population","占用人口",d.food)
	var damage=[]
	for armor in Rules.Units.ARMOR:
		var value=Rules.Units.PERKS.summon_base*Rules.Units.MATRIX.magic[armor] if wisp else Rules.Units.against(k,armor)
		damage.append(roundi(value*power))
	stat_cell(left+row*2,"attack","轻中重","%d/%d/%d"%damage)
	stat_cell(right+row*2,"interval","攻击间隔","%.2f 秒"%interval)
	var throwing=k==4 and unit and unit.throwing and unit.action>0.
	stat_cell(left+row*3,"range","投掷射程" if throwing else "射程",int(Rules.Units.PERKS.snow_reach) if throwing else d.reach)
	var slow=1.-Rules.Units.PERKS.frost_slow*minf(unit.control_factor,1.) if unit and unit.chilled else 1.
	stat_cell(right+row*3,"speed","霜冻移速" if slow<1. else "移速",roundi(d.speed*speed*slow*(unit.speed_factor if unit else 1.)))
	var traits=Rules.Units.traits_for(d)
	if unit and unit.chilled:traits.append("易伤")
	if unit and unit.toxic_until>b.elapsed:traits.append("毒蚀")
	var step=minf(105.,490./traits.size())
	for i in traits.size():
		var tx=x+19+i*step
		cut(Rect2(tx,y+280,step-5,32),7.,Color("38261d"),Color("312017"))
		label(tx+step*.5-2,y+303,traits[i],17,AQUA if i==0 else PEARL,true)
	sheet(Rect2(x+19,y+323,490,98),11.)
	art("skill_%d"%k,Rect2(x+31,y+337,70,70))
	var skill=Rules.SKILLS[k]
	if unit:
		if unit.guarding():skill+="  ·  举盾 %.1f 秒"%maxf(.1,Rules.Units.PERKS.guard_duration-unit.age+unit.guard_started)
		elif throwing:skill+="  ·  投掷中"
		elif wisp:skill="碎晶  ·  %.1f 秒"%maxf(0.,(unit.expires-b.ticks)*Rules.STEP)
		elif k==Rules.LYNX:skill+="  ·  小偶 %d/%d"%[unit.wisps,Rules.Units.PERKS.summon_cap]
		elif k==Rules.PORCUPINE:skill+="  ·  "+("就绪" if unit.thorn_ready<=b.ticks else "%.1f 秒"%((unit.thorn_ready-b.ticks)*Rules.STEP))
		elif k in [Rules.PANDA,Rules.DRUMMER,Rules.PENGUIN]:
			skill+="  ·  "+("蓄力中" if unit.special_attack and unit.pending else "还差 %d 击"%(3-unit.strike%3))
		elif k==9 and unit.rank_scale==1.:
			if unit.rush_time>=0.:skill+="  ·  冲阵中"
			elif not unit.rush_used:skill+="  ·  蓄势 %d%%"%int(100.*unit.momentum/Rules.Units.PERKS.rush_distance)
	label(x+115,y+352,skill,21,SEPIA)
	var desc=d.desc
	if k==9 and unit and unit.rank_scale>1.:
		desc="象王以大地震击攻击预警区。每三击践踏，攻城伤害三倍。"
	if k==3 and unit:
		desc="已进化，重拳范围和伤害提升。" if evolved else "已存活 %d / %d 秒，参与击杀 %d / %d。"%[int(unit.age),Rules.Units.PERKS.evolve_seconds,unit.credit,Rules.Units.PERKS.evolve_kills]
	if font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>378:
		# Prefer a complete clause to an isolated word on the second line.
		for i in range(7,desc.length()-1):
			if desc[i] in "，。" and font.get_string_size(desc.left(i+1),0,-1,17).x<=378 and font.get_string_size(desc.substr(i+1),0,-1,17).x<=378:
				desc=desc.insert(i+1,"\n")
				break
	draw_multiline_string(font,Vector2(x+115,y+380),desc,HORIZONTAL_ALIGNMENT_LEFT,378,17,2,TIMBER)

func tip():
	var h=at(mouse)
	var k=-1
	var unit=null
	var menu=game.screen=="prepare"
	if h is int and h<b.allowed.size():k=b.allowed[h]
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
	highlight(unit)
	if not is_same(h,last_hover):
		if not (suppressed and mouse.distance_to(suppress_at)<4. and unit):suppressed=false
		hover_since=Time.get_ticks_msec()
		last_hover=h
	if suppressed and mouse.distance_to(suppress_at)>10. and unit:suppressed=false
	if game.b.pressed or game.drag!="" or suppressed:return
	if not game.pause and not game.touch.holding() and Time.get_ticks_msec()-hover_since<225:return
	if k>=0:
		var x=clampf(mouse.x-INFO_SIZE.x*.5,12.,1588.-INFO_SIZE.x)
		var y=BOTTOM-INFO_SIZE.y-58.
		if unit or menu:
			x=mouse.x+24 if mouse.x<1040 else mouse.x-INFO_SIZE.x-24
			y=clampf(mouse.y-INFO_SIZE.y*.5,14.,884.-INFO_SIZE.y)
			if menu and mouse.y>750:y=746.-INFO_SIZE.y
			if menu and h.begins_with("unit_"):
				var card=library.card_at(mouse)
				x=card.position.x-INFO_SIZE.x-18 if card.position.x>560 else card.end.x+18
				y=clampf(card.get_center().y-INFO_SIZE.y*.5,120.,660.-INFO_SIZE.y)
		unit_info(k,unit,x,y)
	elif h=="act":legion.tooltip(self,b)
	elif not game.pause and h=="map":
		var msg="点按或拖动小地图，点上方按钮回前线" if game.mobile else "点按或拖动小地图，按 F 回到前线"
		box(Rect2(1090,647,486,48),PANEL,INK,0,8)
		label(1333,678,msg,18,LIGHT,true)

func encounter_overlay(enc):
	var s=enc.unit
	if not s or s.dead or test_bar.opened:return
	var danger=enc.wind>0.
	var color=Color("ff7253") if enc.phase==2 or danger else GOLD
	var title=enc.title
	if enc.boss:title+="  ·  "+("狂暴" if enc.phase==2 else "守护")
	var x=s.x-game.cam_display
	if x<0:title="◀ "+title
	elif x>1600:title+=" ▶"
	var r=Rect2(569,105,462,68)
	plate(r,TIMBER,14.,3.)
	label(592,134,title,20,color)
	label(937,134,"%d / %d"%[ceili(s.hp),s.cap],18,PEARL,true)
	gauge(Rect2(591,144,418,13),s.hp/s.cap,color)
	if enc.boss and enc.phase==1:draw_line(Vector2(800,141),Vector2(800,160),PEARL,2.)
	if x>=0 and x<=1600:
		var top=Vector2(x,s.y-Rules.UNITS[s.type].size*s.rank_scale-64.)
		draw_colored_polygon([top+Vector2(-12,-12),top+Vector2(12,-12),top+Vector2(0,4)],color)
		label(x,top.y-19,"首领" if enc.boss else "精英",19,color,true,true,5)
	if not danger and enc.flash<=0.:return
	var p=enc.center-Vector2(game.cam_display,0.)
	var f=1.-enc.wind/enc.spec.wind
	var alpha=1. if danger else enc.flash/.32
	var red=Color("ff4b35")
	draw_circle(p,enc.radius,Color(red,(.10+.17*f)*alpha))
	draw_arc(p,enc.radius,0,TAU,72,Color(red,.9*alpha),4.,true)
	draw_arc(p,enc.radius-6.,-PI*.5,TAU*f-PI*.5,72,Color(PEARL,alpha),3.,true)
	if danger:
		var countdown="%s  %.1f 秒"%[enc.spec.move,enc.wind]
		label(clampf(p.x,168,1432),p.y-enc.radius-10,countdown,23,LIGHT,true,true,6)
	else:
		draw_circle(p,enc.radius*(1.-alpha),Color(GOLD,alpha*.6),false,6.,true)

func tactical_overlay():
	if b.encounter:encounter_overlay(b.encounter)
	for item in b.drops:
		var t=float(b.ticks-item.born)/Rules.PICKUP_TICKS
		var p=item.pos-Vector2(game.cam_display,48.+sin(t*PI)*42.)
		p=p.lerp(Vector2(53,768),smoothstep(.45,1.,t))
		art("coin",Rect2(p-Vector2.ONE*17.,Vector2.ONE*34.))
		label(p.x,p.y-23,"+%d"%item.gold,21,GOLD,true,true,4)
	if not game.aiming:return
	notice(800,242,"定点壁垒  ·  按住战场预览，松手施放，再点技能取消",21,AQUA)
	if mouse.y<105 or mouse.y>=BOTTOM or mouse.x<0 or mouse.x>=1600:return
	var center=game.aim_point(mouse)
	var p=center-Vector2(game.cam_display,0.)
	var radius=Rules.LEGION_SKILLS[b.legion_skill].radius
	draw_circle(p,radius,Color(AQUA,.12))
	draw_arc(p,radius,0,TAU,72,AQUA,3.,true)
	draw_circle(p,6.,PEARL)
	for s in b.team[b.local_side]:
		var pos=Vector2(s.x,s.y)
		if not s.dead and pos.distance_to(center)<=radius:
			draw_arc(pos-Vector2(game.cam_display,0.),27.,0,TAU,40,GOLD,3.,true)

func _draw():
	b=game.b
	if game.screen!="battle" or game.settings_open or game.result or test_bar.opened:highlight(null)
	if game.screen!="battle":orders.hide()
	world.sea.visible=game.screen=="world"
	legion.flame.visible=game.screen=="battle" and not game.result and not game.settings_open
	modes.visible=game.screen=="modes"
	library.back.visible=game.screen=="prepare"
	camp.sign.visible=library.back.visible and not game.duel.in_room
	if not library.back.visible:
		camp.spot.hide()
		display_idle(-1)
	boxes.clear()
	match game.screen:
		"title":summit.controls(self)
		"modes":modes.draw_menu(self)
		"lan":LanMenu.paint(self)
		"world":world.paint(self)
		"stages":stages()
		"prepare":
			prepare()
			legion.selector(self)
			if game.duel.in_room and game.duel.ready[game.duel.side]:
				draw_rect(Rect2(0,80,1600,650),Color("140d1844"))
				notice(800,434,"已准备，等待对方",30,PEARL)
			var inspecting=not library.tracking or (game.touch.holding() and not library.dragging)
			if not legion.opened and not presets_open and not game.settings_open and inspecting and not camp.dragging and lineup_drag.source<0 and not lineup_drag.sliding:tip()
		"battle":
			if not game.result and not game.settings_open:tactical_overlay()
			draw_set_transform(game.transition.top)
			header()
			draw_set_transform(game.transition.bottom)
			footer()
			draw_set_transform(Vector2.ZERO)
			if game.transition.entering:
				boxes.clear()
				Input.set_default_cursor_shape(Input.CURSOR_ARROW)
				return
			if not game.result:
				orders.payout.draw(self)
				if not game.pause:orders.draw_deltas(self)
			if (game.countdown>0. or game.opening>0.) and not game.pause and not game.result:countdown()
			if game.result:
				boxes.clear()
				report.draw(self)
			else:
				if game.pause and not game.settings_open:
					label(800,468,"暂停",70,PEARL,true,true,10)
					if b.duel:button("lanresume",Rect2(686,500,228,70),"继续战斗",TIMBER,GOLD,PEARL,27)
				if not game.settings_open:
					if not game.aiming and (b.wave or game.pause or legion.AREA.has_point(mouse)) and not (test_bar.opened and test_bar.PANEL.has_point(mouse)):tip()
					if test_bar.opened:test_bar.paint(self)
					if b.duel and game.duel.requester>=0:pause_offer()
	if game.settings_open:audio_settings()
	if game.show_fps:label(24,123,"%d FPS    %d 兵"%[game.last_fps,game.sprites.size()],18,CYAN,false,true,4)
	var cursor=Input.CURSOR_POINTING_HAND if at(mouse)!=null else Input.CURSOR_ARROW
	Input.set_default_cursor_shape(Input.CURSOR_DRAG if lineup_drag.dragging or lineup_drag.sliding else cursor)
