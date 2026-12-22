extends "res://scripts/skin.gd"
const ModeMenu=preload("res://scripts/modes.gd")
var modes=ModeMenu.new()
const Rules=preload("res://scripts/battle.gd")
const Tower=preload("res://scripts/tower.gd")
const Units=preload("res://scripts/soldier.gd")
const TITLE=preload("res://art/title.png")
const ART=preload("res://art/keyart.png")
const CLIFF=preload("res://art/tower.png")
const PANEL=Color("3e2626fa")
const SLATE=Color("236063")
const CYAN=Color("89f5db")
const ICONS=preload("res://art/icons.png")
const FACES=preload("res://art/portraits.png")
const BOTTOM=742
const SETTINGS=Rect2(490,234,620,432)
const VOLUME=Rect2(620,482,424,44)
const MUSIC_VOLUME=Rect2(620,370,424,44)
const MAP=Rect2(1270,792,312,86)
const GOLD=Color("ffcf74")
const LIGHT=Color("fff5df")
const DIM=Color("e7cda9")
const INK=Color("23151a")
const BLUE=Color("72dcff")
const RED=Color("ff9284")
var game
var font=SystemFont.new()
var bold=SystemFont.new()
var boxes={}
var mouse=Vector2.ZERO
var b
var hover_time=0.
var last_hover
var styles={}
var suppressed=false
var suppress_at=Vector2.ZERO
var hover_since=0
func _ready():
	font.font_names=["Microsoft YaHei","SimHei","Noto Sans CJK SC"]
	bold.font_names=font.font_names
	bold.font_weight=800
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
func label(x,y,msg,size=20,col=LIGHT,center=false,heavy=true,stroke=0):
	var f=bold if heavy else font
	var pos=Vector2(x,y)
	if center:pos.x-=roundf(f.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2)
	if stroke:draw_string_outline(f,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke,Color("24151b"))
	draw_string(f,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func number(canvas,pos,msg,a):
	canvas.draw_string_outline(bold,pos,msg,0,-1,23,5,Color(INK,a))
	canvas.draw_string(bold,pos,msg,0,-1,23,Color(GOLD,a))
func at(pos):
	for key in boxes:
		if boxes[key].has_point(pos):return key
	return null
func button(id,r,msg,base,edge,text_color=LIGHT,sz=21):
	boxes[id]=r
	var hot=r.has_point(mouse)
	plate(r,base,mini(12,int(r.size.y*.3)),3.,hot)
	label(r.get_center().x,r.get_center().y+sz*.36,msg,sz,text_color,true,true,3)
func meter(x,y,w,h,p,c):
	box(Rect2(x,y,w,h),Color("140e17"),Color("876146"),1,5)
	if w*p>5:
		var l=(w-4)*clampf(p,0,1)
		box(Rect2(x+2,y+2,l,h-4),c,c,0,3)
		draw_line(Vector2(x+4,y+4),Vector2(x+l,y+4),Color(1,1,1,.35),2)
func icon(i,x,y,n,mod=Color.WHITE):
	draw_texture_rect_region(ICONS,Rect2(x,y,n,n),Rect2((i%3)*418+3,floori(i/3.)*418+3,412,412),mod)

func face(i,x,y,w,h):
	if i>=4:
		var image=Units.NEW_ART[i-4]
		var tint=[Color("9c543e"),Color("325784"),Color("286355"),Color("483363"),Color("408a86"),Color("774f40")][i-4]
		draw_rect(Rect2(x,y,w,h),tint)
		var crop_data=[Vector3(.53,.375,.71),Vector3(.356,.328,.64),Vector3(.445,.37,.67),Vector3(.655,.37,.64),Vector3(.435,.36,.67),Vector3(.58,.42,.70)][i-4]
		var side=image.get_height()*crop_data.z
		var src=Rect2(image.get_width()*crop_data.x-side*.5,image.get_height()*crop_data.y-side*h/w*.5,side,side*h/w)
		draw_texture_rect_region(image,Rect2(x,y,w,h),src)
		return
	var size=617.
	var sh=size*h/w
	var offset=(size-sh)*.48
	draw_texture_rect_region(FACES,Rect2(x,y,w,h),Rect2((i%2)*627+5,floori(i/2.)*627+5+offset,size,sh))

func primary(key,r,msg):
	boxes[key]=r
	action_face(r,r.has_point(mouse))
	var size=28 if r.size.y>=68 else 23
	label(r.get_center().x,r.get_center().y+size*.35,msg,size,Color("fff6d6"),true,true,6)
	for d in [-1,1]:
		var a=r.get_center()+Vector2(d*(r.size.x*.5-30),0)
		draw_polyline([a+Vector2(-6*d,-8),a,a+Vector2(-6*d,8)],Color("94511b"),3.5,true)

func nav(key,x,y,w,msg):
	button(key,Rect2(x,y,w,46),msg,STEEL,DIM,LIGHT,19)

func front_page():
	draw_texture_rect(ART,Rect2(0,0,1600,900),false)
	draw_texture_rect(TITLE,Rect2(439,110,722,241),false)
	label(800,395,"雪 岭 之 巅",25,LIGHT,true,true,6)
	primary("play",Rect2(634,600,332,80),"开始游戏")
	control_icon("settings",Rect2(1516,27,48,46))
	control_icon("exit",Rect2(1516,91,48,46))

func stages():
	var t=game.tower
	draw_texture_rect(CLIFF,Rect2(0,0,1600,900),false)
	nav("modes",42,33,150,"返回模式选择")
	var start=t.page*6+1
	var way=[Vector2(172,790),Vector2(489,596),Vector2(324,492),Vector2(596,416),Vector2(759,317),Vector2(844,166)]
	board(Rect2(1024,36,536,828))
	control_icon("settings",Rect2(208,33,48,46))
	label(1067,100,"爬塔选关",36)
	label(1068,143,"第 %d 段     已通关 %d 层"%[t.page+1,t.unlocked-1],21,CYAN)
	for i in 6:
		var level=start+i
		var data=Tower.stage(level)
		var open=level<=t.unlocked
		var p=way[i]
		var r=Rect2(1054,179+i*97,474,84)
		var key="level_%d"%level
		var selected=level==clampi(t.level,start,mini(start+5,t.unlocked))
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
	if Tower.chapter(t.unlocked)>t.page:nav("page_%d"%(t.page+1),1366,785,145,"下一段")

func prepare():
	var t=game.tower
	var data=Tower.stage(t.level)
	draw_texture_rect(CLIFF,Rect2(0,0,1600,900),false)
	draw_rect(Rect2(0,0,1600,900),Color("08172b5d"))
	nav("stages",47,34,132,"返回选关")
	label(209,69,"出战准备",32,LIGHT,false,true,5)
	nav("title",1420,34,132,"主界面")
	control_icon("settings",Rect2(1356,34,48,46))
	board(Rect2(46,113,977,741))
	label(85,172,"兵种库",28)
	label(215,170,"点选加入或移除，悬停查看能力",18,DIM,false,false)
	nav("empty",741,136,112,"清空")
	nav("all",864,136,118,"全选")
	for i in 10:
		var x=86+(i%5)*183
		var y=206+int(i/5.)*198
		var key="unit_%d"%i
		var r=Rect2(x,y,166,181)
		boxes[key]=r
		var pos=t.roster.find(i)
		var active=pos>=0
		var hot=r.has_point(mouse)
		plate(r,SLATE if active else Color("54363a"),6.,3.,hot)
		face(i,x+3,y+3,160,111)
		if not active:draw_rect(Rect2(x+3,y+3,160,111),Color("11203b78"))
		if active:
			round_key(Vector2(x+146,y+21),16,STEEL)
			label(x+146,y+27,str(pos+1),16,PEARL,true)
		label(x+10,y+139,Rules.UNITS[i].name,19,LIGHT)
		label(x+10,y+165,Rules.ROLES[i],16,DIM,false,false)
		icon(0,x+100,y+147,21)
		label(x+141,y+164,str(Rules.UNITS[i].cost),16,GOLD,true)
	label(85,646,"出战顺序   %d / 10"%t.roster.size(),24)
	label(378,645,"再点一个位置交换" if t.slot>=0 else "依次点两个头像交换位置",18,CYAN if t.slot>=0 else DIM,false,false)
	for j in 10:
		var x=87+j*91
		var r=Rect2(x,687,79,79)
		box(r,Color("28181c"),CYAN if j==t.slot else INK,0,6)
		if j<t.roster.size():
			boxes["slot_%d"%j]=r
			face(t.roster[j],x,687,79,79)
			if t.slot==j or r.has_point(mouse):draw_rect(r.grow(2),CYAN,false,3.)
	label(87,826,game.toast if game.ttl>0 else "进入战斗后，点按出一名，长按连续招募。",18,CYAN if game.ttl>0 else DIM,false,false)
	board(Rect2(1044,113,510,741))
	label(1078,165,"第 %d 关    %s"%[t.level,data.title],28)
	label(1078,207,"敌军  ·  "+data.style,20,RED)
	var n=0
	var shown=[]
	for k in data.plan:
		if k in shown:continue
		shown.append(k)
		var x=1079+n*54
		face(k,x,224,49,49)
		boxes["intel_%d"%k]=Rect2(x,224,49,49)
		n+=1
	label(1079,307,data.intel,18,LIGHT,false,false)
	label(1079,340,data.advice,18,DIM,false,false)
	button("suggest",Rect2(1079,367,440,48),"采用本关推荐阵容",SLATE,INK,CYAN,19)
	draw_line(Vector2(1079,439),Vector2(1519,439),Color("845542"),1)
	label(1079,482,"我的阵容",23)
	for j in 3:
		var y=506+j*69
		var saved=t.saves[j]
		label(1079,y+25,"阵容 %d"%(j+1),18)
		label(1079,y+49,"空位" if saved.is_empty() else "%d 个兵种"%saved.size(),15,DIM,false,false)
		for p in mini(saved.size(),4):face(saved[p],1169+p*32,y+10,31,31)
		button("load_%d"%j,Rect2(1311,y+4,90,42),"载入",SLATE if not saved.is_empty() else Color("382627"),INK,LIGHT if not saved.is_empty() else DIM.darkened(.37),17)
		button("save_%d"%j,Rect2(1413,y+4,106,42),"确认覆盖" if j==game.pending_save else "保存",SLATE,INK,CYAN,17)
	primary("challenge",Rect2(1078,738,442,76),"开始挑战")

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

func control_icon(key,r):
	boxes[key]=r
	var p=r.get_center()
	var active=(key=="settings" and game.settings_open) or (key=="speed" and game.rate>1)
	var hot=r.has_point(mouse) and (not game.settings_open or key=="settings")
	var bg=OCEAN if active else STEEL
	if key=="speed":plate(r,bg,12.,3.,hot)
	else:round_key(p,23.,bg,hot)
	var ink=CYAN if active else LIGHT
	match key:
		"speed":
			for dx in [-34,-23]:
				var a=p+Vector2(dx,0)
				draw_colored_polygon([a+Vector2(0,-9),a+Vector2(11,0),a+Vector2(0,9)],ink)
			label(p.x+14,p.y+7,str(game.rate)+"×",19,ink,true)
		"pause":
			if game.pause and (not game.settings_open or game.was_paused):
				draw_colored_polygon([p+Vector2(-7,-11),p+Vector2(11,0),p+Vector2(-7,11)],CYAN)
			else:
				for dx in [-8,3]:box(Rect2(p+Vector2(dx,-10),Vector2(5,20)),ink,ink,0,1)
		"settings":
			for i in 8:
				var axis=Vector2.from_angle(i*TAU/8.)
				draw_line(p+axis*8,p+axis*12,ink,4.5,true)
			draw_arc(p,7.5,0,TAU,40,ink,4.5,true)
		"exit":
			draw_polyline([p+Vector2(1,-6),p+Vector2(1,-10),p+Vector2(-10,-10),
				p+Vector2(-10,10),p+Vector2(1,10),p+Vector2(1,6)],ink,3.,true)
			draw_line(p+Vector2(-4,0),p+Vector2(11,0),ink,3.,true)
			draw_polyline([p+Vector2(6,-6),p+Vector2(12,0),p+Vector2(6,6)],ink,3.,true)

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

func header():
	# One continuous top rail, ending in the two castle crests.
	var bg=STEEL
	plate(Rect2(365,-26,870,94),Color("3f3031"),13.,4.)
	for t in 2:
		var x=446+469*t
		var c=RED if t else BLUE
		label(x,28,"敌方水晶" if t else "我方水晶",18,c)
		label(x+206,29,str(b.towers[t]),21,LIGHT,true)
		meter(x,38,239,16,float(b.towers[t])/Rules.BASE,Color("ed5340" if t else "219de4"))
		icon(5 if t else 3,1162 if t else 356,3,82)
	plate(Rect2(703,-15,194,104),Color("25383c"),19.,4.)
	label(800,29,"下次军饷",17,DIM,true)
	label(800,65,"%02d 秒"%ceili(b.remaining),32,GOLD,true)
	meter(724,73,152,8,b.remaining/Rules.PERIOD,GOLD)
	label(24,49,"%02d:%02d"%[int(b.elapsed/60),int(b.elapsed)%60],23,LIGHT,false,true,5)
	label(24,80,"第 %d 关   %s"%[game.tower.level,Tower.stage(game.tower.level).title],17,LIGHT,false,true,5)
	if game.pause and not game.settings_open:
		button("prepare",Rect2(1320,18,66,46),"备战",bg,LIGHT,DIM,16)
		button("reset",Rect2(1396,18,66,46),"重开",bg,LIGHT,DIM,16)
	else:
		control_icon("speed",Rect2(1368,18,94,46))
	control_icon("pause",Rect2(1472,18,48,46))
	control_icon("settings",Rect2(1530,18,48,46))
	if game.alert_time>0:label(511,104,"我方水晶正在受击",21,Color("ffbfa1"),true,true,7)
	if b.shout[1]>40.:label(1085,104,"敌军发动战吼",21,RED,true,true,6)
	if b.elapsed>=540:label(800,123,"距终局 %d 秒"%ceili(600.-b.elapsed),20,GOLD,true,true,6)

func card(slot):
	var i=game.tower.roster[slot] if slot<game.tower.roster.size() else -1
	var x=239+slot*88
	var r=Rect2(x,760,79,124)
	if i<0:
		box(r,Color("28161c"),Color("613d35"),2,4)
		var center=r.get_center()
		draw_line(center-Vector2(9,0),center+Vector2(9,0),Color("785449"),3)
		draw_line(center-Vector2(0,9),center+Vector2(0,9),Color("465775"),3)
		return
	var d=Rules.UNITS[i]
	var down=b.pressed and b.selected[0]==i
	boxes[slot]=r.grow(4)
	plate(r.grow(1),OCEAN if down else Color("354b50"),6.,3.,r.has_point(mouse) and not game.settings_open)
	face(i,x+1,761,77,70)
	if b.history[0][i]:
		label(x+59,826,"×%d"%b.history[0][i],15,LIGHT,true,true,5)
	if down:draw_rect(Rect2(x+1,831,77,2),CYAN)
	if down and b.affordable(0,i):
		draw_rect(Rect2(x,827,79*(1.-b.cooldown[0]/Rules.TRAIN),5),GOLD)
	label(x+39,852,d.name,14 if i==5 else 16,GOLD if down else LIGHT,true)
	icon(0,x+10,855,25)
	label(x+52,875,str(d.cost),18,GOLD if b.gold[0]>=d.cost else RED,true)

func minimap():
	var r=MAP
	boxes["map"]=r
	box(r,Color("203139"),Color("93674d"),2,3)
	var k=r.size.x/Rules.WORLD
	draw_line(Vector2(r.get_center().x,r.position.y+2),Vector2(r.get_center().x,r.end.y-2),Color("8698b2"),1)
	for t in 2:
		var col=Color("ff7969" if t else "50dfff")
		var start=r.position.x+Rules.GATE*k if t==0 else r.end.x-Rules.GATE*k
		draw_rect(Rect2(start-3,r.position.y+10,6,r.size.y-20),Color(col,.63))
		for s in b.team[t]:
			var point=Vector2(r.position.x+s.x*k,r.position.y+12+(s.y-444)*.24)
			if s.evo:draw_circle(point,5.,GOLD)
			draw_circle(point,3.1,col)
	var view=Rect2(r.position.x+game.scroll*k,r.position.y+1,Rules.VIEW*k,r.size.y-2)
	draw_rect(view,Color(1,1,1,.095))
	draw_rect(view,LIGHT,false,2.)
	label(1270,778,"战场",18,DIM)
	button("front",Rect2(1434,752,148,33),"跟随中   F" if game.follow else "回前线   F",STEEL,Color("607898"),BLUE if game.follow else GOLD,16)

func footer():
	draw_rect(Rect2(0,BOTTOM,1600,158),COAL)
	modes.gradient(self,Rect2(0,BOTTOM+4,1600,154),Color("493034"),Color("28171c"))
	draw_rect(Rect2(0,BOTTOM+2,1600,3),Color("945e42"))
	draw_rect(Rect2(0,BOTTOM+5,1600,2),Color("28171d"))
	cut(Rect2(6,757,217,130),11,Color("2f1c21"),Color("20151a"))
	for x in [229,1120,1261]:jewel(Vector2(x,BOTTOM+4),6.,BRONZE)
	for i in 3:
		var y=757+43*i
		icon(i,17,y,39)
		label(63,y+27,["金币","下次收入","本轮人口"][i],18,DIM)
		label(187,y+28,[str(b.gold[0]),"+"+str(b.income[0]),"%d/%d"%[b.left[0],Rules.FOOD]][i],22,[GOLD,Color("b6ec91"),LIGHT][i],true)
	for i in Rules.SLOTS:card(i)
	var x=1130
	var ready=b.wave>0 and b.shout[0]<=.00001
	var r=Rect2(x,758,122,128)
	boxes["act"]=r
	plate(r,Color("8e4523") if ready else Color("58373a"),13.,3.,r.has_point(mouse))
	round_key(Vector2(x+61,791),31,Color("c07e24") if ready else STEEL)
	icon(4,x+35,765,52,Color.WHITE if ready else Color("e5d4c6"))
	label(x+61,836,"全军战吼",18,GOLD if ready else LIGHT,true)
	label(x+61,858,"空格" if ready else "%d 秒"%ceili(b.shout[0]),16,LIGHT if ready else DIM,true)
	meter(x+10,867,102,9,1.-b.shout[0]/Rules.SHOUT_CD,GOLD)
	minimap()
	if b.pressed and not b.affordable(0,b.selected[0]):
		label(800,726,"本轮人口不足" if b.left[0]<Rules.UNITS[b.selected[0]].food else "金币不足",19,LIGHT,true,true,6)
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
		if delta.y>4 or delta.y< -o.h*o.grow-12 or absf(delta.x)>o.h*.44:continue
		if not selected or o.s.y>selected.y:selected=o.s
	return selected

func tip():
	var h=at(mouse)
	var k=-1
	var unit=null
	var menu=game.screen=="prepare"
	if h is int and h<game.tower.roster.size():k=game.tower.roster[h]
	elif h is String:
		if h.begins_with("unit_") or h.begins_with("intel_"):k=int(h.get_slice("_",1))
		elif h.begins_with("slot_"):k=game.tower.roster[int(h.get_slice("_",1))]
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
		var d=Rules.UNITS[k]
		var x=clampf(mouse.x-201.,12.,1160.)
		var y=445.
		if unit or menu:
			x=mouse.x+24 if mouse.x<1122 else mouse.x-453
			y=clampf(mouse.y-142,14.,594.)
		board(Rect2(x,y,430,287),Color("392327"))
		face(k,x+18,y+17,67,67)
		var evolved=unit and unit.evo
		var name_text="狂暴雪怪" if evolved else d.name
		var allegiance=("   敌方" if unit.team else "   我方") if unit else ""
		label(x+100,y+45,name_text+allegiance,22,RED if unit and unit.team else LIGHT)
		label(x+100,y+74,Rules.ROLES[k]+"    "+("重甲" if d.armor else "轻甲"),17,CYAN)
		icon(0,x+17,y+95,26)
		label(x+48,y+115,"%d 金     人口 %d     每轮收入 +%d"%[d.cost,d.food,d.gain],17,GOLD)
		draw_line(Vector2(x+18,y+130),Vector2(x+410,y+130),SLATE,1)
		var hp_text="%d / %d"%[ceili(unit.hp),unit.cap] if unit else str(d.hp)
		var power=(unit.strength if unit else 1.)*(1.22 if evolved else 1.)
		var speed=(1.35 if unit and unit.buff>0 else 1.)*(1.15 if evolved else 1.)
		label(x+20,y+156,"生命  "+hp_text,17)
		label(x+205,y+156,"对轻 / 重甲   %d / %d"%[roundi(d.power[0]*power),roundi(d.power[1]*power)],17,LIGHT)
		label(x+20,y+185,"射程  %d    移速  %d    攻击间隔  %.2f 秒"%[d.reach,roundi(d.speed*speed),d.rate/(speed*(1.+.05*(unit.surround if unit else 0)))],16,DIM)
		label(x+20,y+214,Rules.SKILLS[k],18,CYAN)
		var desc=d.desc
		if k==3 and unit:
			desc="已进化，重拳范围和伤害提升。" if evolved else "已存活 %d / 12 秒，参与击杀 %d / 2。"%[mini(int(unit.age),12),mini(unit.credit,2)]
		var split=desc.length()
		if font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>390.:
			split=desc.rfind("，",22)+1
			if split<5:split=21
		label(x+20,y+241,desc.left(split),16,LIGHT,false,false)
		if split<desc.length():label(x+20,y+265,desc.substr(split),16,LIGHT,false,false)
	elif not game.pause and (h=="act" or h=="map"):
		var msg="战吼使在场友军加速 35%，减伤 25%，持续 5 秒" if h=="act" else "点按或拖动小地图，按 F 回到前线"
		box(Rect2(1090,671,486,48),PANEL,INK,0,8)
		label(1333,702,msg,18,LIGHT,true)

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
	boxes.clear()
	match game.screen:
		"title":front_page()
		"modes":modes.draw(self)
		"stages":stages()
		"prepare":
			prepare()
			tip()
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
