extends RefCounted
const Impact=preload("res://scripts/impact_fx.gd")
const BREAK_LEAD=.24
var age=0.
const CENTER=Vector2(800,217)
const FOIL=Color("ffce6a")
const LIGHT=Color("fff1bb")

func beams(ui,won):
	var tint=FOIL if won else Color("97afc8")
	var power=(.46+.54*exp(-age*3.))*(1. if won else .36)
	for i in 32:
		var a=i*TAU/32+age*.09
		var n=Vector2.from_angle(a)
		var length=(355.+145*sin(13.4*i+age))*(.6+.4*smoothstep(0.,.28,age))
		ui.draw_polygon([CENTER,CENTER+n.rotated(-.09)*length,CENTER+n.rotated(.09)*length],
			[Color(tint,power*(.58 if i%2 else .27)),Color(tint,0),Color(tint,0)])
	for i in 10:
		ui.draw_circle(CENTER,216.-i*15,Color(tint,power*.067),true,-1,true)

func burst(ui):
	# The opening spray follows a ballistic arc. The slower embers keep drifting.
	for i in 94:
		var t=age-(i%8)*.026
		if t<0 or t>2.4:continue
		var side=1 if i%2 else -1
		var p=CENTER+Vector2(side*(44.+(340.+i*163%587)*t),-float(i*73%524)*t+435*t*t)
		if p.x<0 or p.x>1600 or p.y>900:continue
		if absf(p.x-800)<380 and p.y>236:continue
		var axis=Vector2.from_angle(i+age*(i%7+4))
		var edge=axis.orthogonal()*(2.5+1.9*sin(t*11.+i))
		axis*=6.+i%6
		var col=[Color("ffc457"),Color("e95c35"),Color("fff1b9"),Color("68dec0"),FOIL][i%5]
		ui.draw_colored_polygon([p-edge-axis,p+edge-axis,p+axis+edge,p+axis-edge],col)
	for i in 46:
		var a=fmod(age*(.36+(i%4)*.04)+i*.429,1.)
		var p=Vector2(800+(1 if i%2 else -1)*(362+i*47%314)+sin(i+a*7.)*22,790-a*685)
		var radius=(2.+i%5)*sin(a*PI)
		ui.draw_circle(p,radius*2.,Color(FOIL,.16),true,-1,true)
		ui.draw_line(p-Vector2(radius,0),p+Vector2(radius,0),FOIL,1.6,true)
		ui.draw_line(p-Vector2(0,radius*1.6),p+Vector2(0,radius*1.6),LIGHT,1.6,true)

# Banners unfurl from the seal. Loss and draw use folded, weathered blue cloth.
func pennants(ui,won):
	var base=Color("a43727") if won else Color("35475d")
	var trim=Color("f4bf72") if won else Color("90a8b9")
	var out=smoothstep(.015,.38,age)
	if out<=.08:return
	for side in [-1,1]:
		ui.draw_set_transform(CENTER+Vector2(26.*side,0),0.,Vector2(side*out,1.))
		var top=PackedVector2Array()
		var bottom=PackedVector2Array()
		for j in 23:
			var u=j/22.
			var x=300.*u
			var y=(15. if won else 27.)*u+sin(u*TAU-age*2.1)*6.*u
			top.append(Vector2(x,y-24))
			bottom.append(Vector2(x,y+46))
		var contour=top.duplicate()
		contour.append(Vector2(268,bottom[-1].y-34))
		var lower=bottom.duplicate()
		lower.reverse()
		contour.append_array(lower)
		ui.draw_colored_polygon(contour,base.darkened(.12))
		contour.append(top[0])
		ui.draw_polyline(contour,ui.COAL,5,true)
		for j in 19:
			var c=base.lightened(.10+.084*sin(j*.52-age*2.1))
			ui.draw_primitive([top[j],top[j+1],bottom[j+1],bottom[j]],[c,c,base,base],[])
		for j in 21:
			ui.draw_line(top[j]+Vector2(0,6),top[j+1]+Vector2(0,6),trim,2.,true)
			ui.draw_line(bottom[j]-Vector2(0,6),bottom[j+1]-Vector2(0,6),trim,2.,true)
		ui.paw((top[17]+bottom[17])*.5,21.,trim)
	ui.draw_set_transform(Vector2.ZERO)

func cinders(ui):
	for i in 36:
		var t=fposmod(i*.618+age*(.16+.027*(i%4)),1.)
		var p=Vector2(800+(1 if i%2 else -1)*(382+i*47%320)+sin(i+t*6.)*37.,60.+t*797.)
		var a=sin(PI*t)*.64
		var v=Vector2.from_angle(i+age*2.)*(3.+i%4)
		var w=v.orthogonal()*.39
		ui.draw_primitive([p-v,p-w,p+v,p+w],[Color("91afc5",a),Color("6d879b",a),Color("c5deec",a),Color("edf8ff",a)],[])

func emblem(ui,won):
	var metal=FOIL if won else Color("92a9bd")
	var shine=LIGHT if won else Color("dcebf0")
	var t=minf(age/.52,1.)
	var k=maxf(.01,1.+2.4*pow(t-1.,3.)+1.4*pow(t-1.,2.))
	var center=CENTER+Vector2(0,-32.*(1.-t))
	ui.draw_set_transform(center-CENTER*k,0.,Vector2.ONE*k)
	for side in [-1,1]:
		for i in range(4,-1,-1):
			var a=CENTER+Vector2(side*47,-30+i*17)
			var span=(180-i*23)*(.54+.46*smoothstep(.02+.032*i,.36+.03*i,age))
			var tip=a+Vector2(side*span,-45+i*6 if won else 24)
			var edge=tip+Vector2(-side*22,31)
			var wing=[a,tip,edge,a+Vector2(side*37,31),a+Vector2(0,27)]
			ui.draw_polyline(wing+[a],ui.COAL,6,true)
			ui.draw_polygon(wing,[ui.BRONZE if won else Color("4b5a6d"),shine,metal,metal.darkened(.39),ui.TIMBER])
			ui.draw_line(a+Vector2(0,3),tip+Vector2(-side*6,4),shine,3,true)
	ui.round_key(CENTER,81.,ui.LEATHER)
	ui.draw_arc(CENTER,75.,0,TAU,64,metal,4.,true)
	ui.draw_arc(CENTER,67.,0,TAU,64,ui.COAL,6.,true)
	if ui.b.won==2:ui.paw(CENTER,51.,ui.PEARL)
	else:ui.icon(3 if ui.b.won==0 else 5,733,147,134)
	ui.draw_set_transform(Vector2.ZERO)
	if won:
		for i in 8:
			var a=age*2.8+i*1.87
			var p=CENTER+Vector2.from_angle(i*2.34)* (84.+7*sin(a))
			var r=3.+7*pow(maxf(0.,sin(a)),4)
			ui.draw_line(p-Vector2(r,0),p+Vector2(r,0),LIGHT,2,true)
			ui.draw_line(p-Vector2(0,r*1.6),p+Vector2(0,r*1.6),LIGHT,2,true)

func draw(ui):
	var b=ui.b
	var won=b.won==b.local_side
	if b.towers.has(0) and age+BREAK_LEAD<.58:
		for side in 2:
			if b.towers[side]==0:Impact.shatter(ui,ui.game.land.towers[side],age+BREAK_LEAD)
	if age<0.:return
	ui.draw_rect(Rect2(0,0,1600,900),Color("160d0a" if won else "10182b",.77*smoothstep(0.,.16,age)))
	beams(ui,won)
	if not won:cinders(ui)
	var reveal=smoothstep(.06,.36,age)
	if reveal>0.:
		var scale_y=.5+.5*reveal
		ui.draw_set_transform(Vector2(0,222*(1.-scale_y)),0.,Vector2(1.,scale_y))
		ui.board(Rect2(432,222,736,524 if ui.game.save_error else 486))
		ui.draw_set_transform(Vector2.ZERO)
	pennants(ui,won)
	emblem(ui,won)
	if age<.14:return
	var title=["攻破敌方水晶","我方水晶失守","势均力敌"][b.won]
	if b.elapsed>=ui.Rules.TIME_LIMIT:title=["守城获胜","惜败","势均力敌"][b.won]
	if b.duel:
		title="平局" if b.won==2 else ("对战胜利" if won else "对战失利")
		if ui.game.duel.surrender>=0:title="对方已认输" if won else "已认输"
	ui.plaque(Rect2(571,300,458,75))
	ui.label(800,352,title,39,ui.SEPIA,true)
	ui.label(800,415,"战斗用时    %02d:%02d"%[int(b.elapsed/60),int(b.elapsed)%60],23,ui.PAPER,true)
	if age<.22:return
	for i in 2:
		var x=637+i*326
		ui.plate(Rect2(x-152,440,304,78),ui.TIMBER,14.,3.)
		var fill=clampf(float(b.towers[i])/ui.Rules.BASE,0.,1.)*smoothstep(.22,.81,age)
		ui.draw_line(Vector2(x-91,501),Vector2(x+123,501),ui.COAL,6,true)
		if fill>0.:ui.draw_line(Vector2(x-91,501),Vector2(x-91+214.*fill,501),ui.RED if i else ui.BLUE,4,true)
		ui.jewel(Vector2(x-117,479),17.,ui.RED if i else ui.BLUE)
		ui.label(x-84,487,"敌方水晶" if i!=b.local_side else "我方水晶",22,ui.PEARL)
		ui.draw_string(ui.bold,Vector2(x+23,488),str(b.towers[i]),HORIZONTAL_ALIGNMENT_RIGHT,99,27,ui.LIGHT)
	if age<.30:return
	var recap="击败 %d 名敌军  ·  进化 %d 只雪怪"%[b.kills[b.local_side],b.evolved[b.local_side]]
	if not b.loot.is_empty():recap+="  ·  截获 %d 金"%b.loot_gold
	ui.label(800,566,recap,22,ui.PAPER,true)
	if b.duel:
		var d=ui.game.duel
		ui.button("lanback",Rect2(485,588,304,74),"离开房间",ui.TIMBER,ui.INK,ui.PEARL,28)
		if d.offline:ui.label(963,634,d.message,22,ui.PEARL,true)
		elif d.again[d.side]:ui.label(963,634,"等待对方同意",24,ui.PEARL,true)
		else:ui.primary("lanagain",Rect2(811,588,304,74),"接受再战" if d.again[1-d.side] else "再来一局")
		if won:burst(ui)
		return
	ui.button("stages" if won else "prepare",Rect2(485,588,304,74),"返回地图" if won else "调整阵容",ui.TIMBER,ui.INK,ui.PEARL,28)
	var advance=won and ui.game.tower.can_play(b.level+1)
	ui.primary("next" if advance else "reset",Rect2(811,588,304,74),"下一关" if advance else "重新挑战")
	if ui.game.save_error:ui.label(800,709,"本地存档写入失败",19,ui.PEARL,true)
	if won:burst(ui)
