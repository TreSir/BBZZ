extends RefCounted
const DUEL=preload("res://art/ui/modes/duel/scene.png")
const BADGE=preload("res://art/ui/modes/duel/badge.png")

static func paint(ui):
	var d=ui.game.duel
	var link=d.link
	ui.draw_texture_rect(ui.modes.VALLEY if ui.modes.theme_id else ui.modes.RAMPART,Rect2(0,0,1600,900),false)
	ui.draw_rect(Rect2(0,0,1600,900),Color("19142566"))
	ui.sprite_button("lanback","back",Rect2(30,23,76,76))
	ui.sprite_button("settings","gear",Rect2(1494,23,76,76))
	ui.crest(Vector2(800,89),400,82)
	ui.label(800,104,"局域网对战",41,ui.PEARL,true,true,4)
	ui.board(Rect2(213,170,1174,596))
	ui.recess(Rect2(236,194,400,548),12.)
	ui.draw_texture_rect(DUEL,Rect2(245,203,382,464),false)
	ui.plaque(Rect2(248,650,376,79))
	ui.label(436,700,"双人竞技   ·   1 对 1",28,ui.SEPIA,true)
	ui.round_key(Vector2(436,205),52.,ui.LEATHER)
	ui.draw_texture_rect(BADGE,Rect2(393,162,86,86),false)
	ui.recess(Rect2(655,196,706,544),12.)
	match d.phase:
		"browse":
			ui.label(707,263,"附近的房间",33,ui.PEARL)
			ui.button("lanrefresh",Rect2(1180,221,142,54),"刷新",ui.TIMBER,ui.COAL)
			var ips=link.rooms.keys()
			var pages=maxi(1,ceili(ips.size()/3.))
			d.page=clampi(d.page,0,pages-1)
			if ips.is_empty():
				ui.jewel(Vector2(1008,374),32.+sin(Time.get_ticks_msec()*.004)*3.,ui.AQUA)
				ui.label(1008,460,"正在寻找同一网络里的房间…",27,ui.PEARL,true)
				ui.label(1008,513,"也可以创建房间，邀请好友加入",21,ui.DIM,true)
			for i in mini(3,ips.size()-d.page*3):
				var ip=ips[d.page*3+i]
				var y=294+i*89
				var r=Rect2(692,y,628,78)
				ui.plate(r,ui.TIMBER,11.,2.,r.has_point(ui.mouse))
				ui.jewel(Vector2(731,y+39),16.,ui.BLUE)
				ui.label(768,y+48,"房间 "+link.rooms[ip].room,25,ui.PEARL)
				ui.label(934,y+47,ip,20,ui.DIM)
				ui.button("join_"+ip,Rect2(1175,y+10,130,56),"加入",ui.TIMBER,ui.COAL,ui.SEPIA,23)
				ui.boxes["join_"+ip]=r
			if pages>1:
				ui.button("lanprev",Rect2(703,564,125,45),"上一页",ui.TIMBER,ui.COAL)
				ui.label(1008,596,"%d / %d"%[d.page+1,pages],20,ui.PEARL,true)
				ui.button("lannext",Rect2(1184,564,125,45),"下一页",ui.TIMBER,ui.COAL)
			ui.button("lanip",Rect2(695,625,286,82),"输入 IP 加入",ui.TIMBER,ui.COAL,ui.SEPIA,26)
			ui.primary("lanhost",Rect2(1004,623,314,86),"创建房间")
		"ip":
			ui.label(1008,255,"输入房主 IP",28,ui.PEARL,true)
			ui.sheet(Rect2(738,274,540,66))
			ui.label(1008,319,d.digits if d.digits!="" else "192.168.x.x",29,ui.SEPIA,true)
			for i in 12:
				var ch=["1","2","3","4","5","6","7","8","9",".","0","del"][i]
				ui.button("digit_"+ch,Rect2(741+i%3*182,352+floori(i/3.)*69,170,60),"退格" if i==11 else ch,ui.TIMBER,ui.COAL,ui.PEARL,25)
			ui.primary("lanjoin",Rect2(740,636,536,74),"加入房间")
		"host":
			ui.label(1008,279,"等待好友加入",32,ui.PEARL,true)
			ui.plaque(Rect2(754,314,508,91))
			ui.label(1008,376,"房间  "+link.room,44,ui.SEPIA,true)
			ui.label(1008,459,"在好友的房间列表中选择上面的房间",23,ui.PAPER,true)
			var ips=link.local_ips
			ui.label(1008,515,"直连 IP" if ips.size() else "请检查本机的局域网连接",20,ui.DIM,true)
			for i in mini(4,ips.size()):
				ui.label(1008,549+i*30,ips[i],22,ui.AQUA,true)
			ui.button("lancancel",Rect2(862,655,292,61),"关闭房间",ui.TIMBER,ui.COAL)
		_:
			ui.label(1008,442,"正在连接房间…",33,ui.PEARL,true)
			ui.label(1008,506,link.address,25,ui.AQUA,true)
	if d.message!="":ui.notice(800,813,d.message,23,ui.PEARL)

static func briefing(ui):
	var d=ui.game.duel
	ui.plate(Rect2(981,27,442,132),ui.TIMBER,14.)
	ui.jewel(Vector2(1028,92),24.,ui.RED if d.side else ui.BLUE)
	ui.label(1074,81,"房间 "+d.link.room+"   ·   "+("红方  右侧" if d.side else "蓝方  左侧"),25,ui.PEARL)
	ui.label(1074,126,"对方已准备" if d.ready[1-d.side] else "对方正在备战",23,ui.AQUA if d.ready[1-d.side] else ui.DIM)
