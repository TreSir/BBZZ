extends RefCounted

const SKY=preload("res://art/summits.png")
const PINES=preload("res://art/pines.png")
const RIM=preload("res://art/rim.png")
const RABBIT=preload("res://art/rabbit.png")
const SHEEP=preload("res://art/sheep.png")
const CENTER=Rect2(574,174,452,594)
const SHADE=Color("231519")
const FROST=Color("dbfff5")

func lock_icon(ui,p:Vector2,color:Color,k=1.):
	ui.draw_arc(p-Vector2(0,3)*k,8*k,PI,TAU,20,color,3*k,true)
	ui.box(Rect2(p+Vector2(-11,-4)*k,Vector2(22,17)*k),color,color,0,3)
	ui.draw_circle(p+Vector2(0,3)*k,2.6*k,SHADE,true,-1,true)
	ui.draw_line(p+Vector2(0,3)*k,p+Vector2(0,8)*k,SHADE,2.4*k,true)

# Draw inside a rounded upper edge. A diagonal seam divides the two duel portraits.
func painting(ui,tex,r:Rect2,src:Rect2,side=0):
	var points=PackedVector2Array()
	var radius=21.
	if side!=1:
		var center=r.position+Vector2(radius,radius)
		for j in 9:points.append(center+Vector2.from_angle(PI+j*PI/16.)*radius)
	else:points.append(Vector2(r.get_center().x+47,r.position.y))
	if side!= -1:
		var center=Vector2(r.end.x-radius,r.position.y+radius)
		for j in 9:points.append(center+Vector2.from_angle(-PI*.5+j*PI/16.)*radius)
		points.append(r.end)
	else:
		points.append(Vector2(r.get_center().x+47,r.position.y))
		points.append(Vector2(r.get_center().x-47,r.end.y))
	points.append(Vector2(r.get_center().x-47 if side==1 else r.position.x,r.end.y))
	var uv=PackedVector2Array()
	for p in points:
		uv.append((src.position+(p-r.position)/r.size*src.size)/tex.get_size())
	ui.draw_colored_polygon(points,Color.WHITE,uv,tex)

func gradient(ui,r:Rect2,top:Color,bottom:Color):
	ui.draw_polygon([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)],[top,top,bottom,bottom])

func illustration(ui,i:int,r:Rect2):
	match i:
		0:
			painting(ui,ui.ART,r,Rect2(108,28,843,912),-1)
			painting(ui,ui.ART,r,Rect2(629,0,896,939),1)
			ui.draw_line(Vector2(r.get_center().x+47,r.position.y),Vector2(r.get_center().x-47,r.end.y),Color("ffefd3"),4.,true)
			ui.icon(7,r.get_center().x-56,r.get_center().y-48,112)
		1:
			painting(ui,ui.CLIFF,r,Rect2(373,0,838,932))
		2:
			painting(ui,SKY,r,Rect2(253,0,685,720))
			ui.draw_texture_rect_region(PINES,Rect2(r.position+Vector2(0,48),r.size-Vector2(0,48)),Rect2(0,0,731,724))
			var a=r.position
			ui.draw_texture_rect(SHEEP,Rect2(a+Vector2(148,39),Vector2(269,269)),false)
			ui.draw_texture_rect(RABBIT,Rect2(a+Vector2(5,105),Vector2(326,326)),false)
			ui.draw_texture_rect_region(RIM,Rect2(a+Vector2(0,328),Vector2(r.size.x,r.size.y-328)),Rect2(0,180,880,340))

func card(ui,index:int,r:Rect2,hot=false):
	var open=index==1
	var p=r.position
	var tone=Color("0b474d") if open else Color("392226")
	ui.cut(Rect2(p+Vector2(0,11),r.size).grow(5),23,Color("160e1a81"),Color("110b14b7"))
	ui.cut(r.grow(5),23,SHADE,SHADE)
	ui.cut(r.grow(2),20,Color("8bdece") if open else Color("99654b"),Color("275654") if open else Color("533832"))
	ui.cut(r.grow(-2),18,tone,tone.darkened(.35))
	var frame=Rect2(p+Vector2(3,3),r.size-Vector2(6,85))
	illustration(ui,index,frame)
	if not open:
		ui.box(frame,Color("11234266"),SHADE,0,21)
	gradient(ui,Rect2(frame.position.x,frame.end.y-159,frame.size.x,160),Color(tone,0),tone)
	ui.draw_rect(Rect2(p.x+2,r.end.y-82,r.size.x-4,16),tone)
	ui.cut(Rect2(p.x+2,r.end.y-82,r.size.x-4,80),16,tone,tone.darkened(.37))
	for d in [-1,1]:
		var q=Vector2(r.get_center().x+d*(r.size.x/2.-18),p.y+19)
		var vertices=PackedVector2Array([q+Vector2(-d*39,-17),q+Vector2(0,-17),q+Vector2(d*16,0),q+Vector2(d*16,39),q+Vector2(d*3,30),q+Vector2(-d*5,7),q+Vector2(-d*30,-3)])
		ui.draw_colored_polygon(vertices,ui.STEEL if open else ui.TIMBER)
		ui.draw_polyline(vertices,Color("32202b"),2,true)
		ui.jewel(q,9,ui.AQUA if open else ui.BRONZE)
	if open:
		for x in [p.x,r.end.x]:
			ui.jewel(Vector2(x,r.position.y+r.size.y*.48),12,ui.AQUA)
	var y=r.end.y
	var title=["PVP","爬塔","剧情"][index]
	var sub=["联网对战 · 同屏对战","第 %d 关   %s"%[ui.game.tower.unlocked,ui.Tower.stage(ui.game.tower.unlocked).title],"雪岭的故事"][index]
	ui.label(p.x+31,y-78,title,40,ui.PEARL,false,true,5)
	ui.label(p.x+32,y-36,sub,20,FROST if open else ui.DIM,false,false)
	if open:
		var button=Rect2(r.end.x-160,y-99,128,61)
		ui.action_face(button,hot)
		ui.label(button.position.x+52,button.position.y+39,"选关",23,ui.PEARL,true,true,5)
		var tip=button.get_center()+Vector2(35,0)
		ui.draw_polyline([tip-Vector2(7,8),tip,tip+Vector2(-7,8)],Color("8c501f"),3,true)
	else:
		var at=Vector2(r.end.x-74,y-82)
		ui.round_key(at,24.,Color("654143"))
		lock_icon(ui,at,ui.DIM)
		ui.label(at.x,y-36,"暂未开放",17,ui.DIM,true)

func draw(ui):
	var area=Rect2(0,0,1600,900)
	ui.draw_texture_rect_region(SKY,area,Rect2(439,0,1287,724))
	ui.draw_texture_rect_region(PINES,area,Rect2(398,0,1287,724))
	ui.draw_texture_rect(RIM,Rect2(0,300,1600,600),false)
	gradient(ui,area,Color("1d162684"),Color("150f1ad9"))
	ui.nav("title",44,37,134,"返回首页")
	ui.control_icon("settings",Rect2(1505,37,48,46))
	ui.crest(Vector2(800,85),354,78)
	ui.label(800,98,"选择模式",36,ui.PEARL,true,true,5)
	card(ui,0,Rect2(116,207,424,528))
	card(ui,2,Rect2(1060,207,424,528))
	ui.boxes["climb"]=CENTER
	var hot=CENTER.has_point(ui.mouse) and not ui.game.settings_open
	card(ui,1,CENTER,hot)