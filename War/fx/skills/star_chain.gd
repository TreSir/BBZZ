extends "res://fx/skills/brush.gd"
const VIOLET=Color("6530eb")
const ARCH=Color("39118b")
const PINK=Color("f280ff")
const ICE=Color("80faff")
const SUN=Color("ffe998")
const WHITE=Color("fffaff")
const FIRE=.96
const HIT=1.34
const DELAYS=[0.,.072,.148]
var source=Vector2.ZERO
var gem=Vector2.ZERO
var marks=PackedVector2Array()
var feet=PackedVector2Array()

func arc_path(a:Vector2,b:Vector2,seed_id:float,t:float,bend:float):
	var pts=PackedVector2Array([a])
	var n=(b-a).normalized().orthogonal()
	var strength=minf(1.,a.distance_to(b)/245.)
	var frame=floorf(t*14.)
	var f=smoothstep(.66,1.,fposmod(t*14.,1.))
	for i in range(1,15):
		var k=(i+(noise(i*6.31+seed_id)-.5)*.88)/15.
		var seed_key=seed_id*97.+i*7.+frame
		var h=lerpf(noise(seed_key),noise(seed_key+1.),f)-.5
		var jag=(7. if i%2 else -7.)+h*55.+sin(k*13.+seed_id)*15.
		var d=sin(PI*k)
		pts.append(a.lerp(b,k)+n*strength*(jag*sqrt(d)+bend*d))
	pts.append(b)
	return pts

func lightning(c,a:Vector2,b:Vector2,t:float,key:int,weight=1.):
	if t<0. or t>.57 or a.distance_to(b)<4.:return
	var opacity=1.-smoothstep(.18,.57,t)
	var voltage=(.73+.27*cos(t*46.+key))*opacity
	var width=weight*(.5+.7*voltage)
	var path=arc_path(a,b,key,t,38. if key%2 else -33.)
	for j in range(1,15,2):
		halo(c,path[j],Vector2.ONE*(81.*width),Color(VIOLET,.54*voltage))
	# Split the bright edge into pointed filaments rather than parallel lines.
	for j in range(2,14,3):
		var v=path[j+1]-path[j]
		var w=v.normalized().orthogonal()
		var joint=path[j]+v*.3+w*(10.+noise(j+key)*20.)
		c.draw_polyline([path[j],joint,path[j+2]],Color(PINK,.68*opacity),2.*width,true)
	# Soft corona, dark violet silhouette, coloured sheath and white-hot core.
	c.draw_polyline(path,Color(VIOLET,.17*voltage),31.*width,true)
	c.draw_polyline(path,Color(ARCH,.6*opacity),14.*width,true)
	c.draw_polyline(path,Color(VIOLET,opacity),11.*width,true)
	c.draw_polyline(path,Color(PINK if key%2 else ICE,opacity),7.*width,true)
	c.draw_polyline(path,Color(WHITE,opacity),3.7*width,true)
	for j in range(1,15):
		var length=path[j].distance_to(path[j+1])
		var normal=(path[j+1]-path[j]).normalized().orthogonal()
		var spread=minf(length*.35,7.*width*(.52+noise(j+key)))
		if spread<.18:continue
		c.draw_set_transform(path[j])
		c.draw_colored_polygon([normal*spread,-normal*spread,path[j+1]-path[j]],Color(WHITE,opacity*.93))
		c.draw_set_transform(Vector2.ZERO)
	var side=arc_path(a,b,key+6,t,-37. if key%2 else 38.)
	c.draw_polyline(side,Color(VIOLET,.67*voltage),4.*width,true)
	c.draw_polyline(side,Color(ICE,opacity*.68),1.25*width,true)
	for j in 4:
		var k=3+j*3
		var at=path[k]
		var dir=(b-a).normalized().rotated((.62+noise(k))*signf((path[k]-a.lerp(b,k/15.)).dot((b-a).orthogonal())))
		var size=(35.+noise(k+key)*44.)*width
		var elbow=at+dir*size*.48
		var joint=elbow+dir.rotated(1.42)*size*.23
		var tip=joint+dir.rotated(-.36)*size*.6
		var fork=PackedVector2Array([at,elbow,joint,tip])
		c.draw_polyline(fork,Color(VIOLET,.8*opacity),4.5*width,true)
		c.draw_polyline(fork,Color(WHITE,opacity),1.7*width,true)
		star(c,tip,6.*width,Color(ICE,opacity))
	var pulse=path[clampi(int(t*64),0,15)]
	halo(c,pulse,Vector2.ONE*55,Color(PINK,.8*voltage))
	star(c,pulse,23.*width,Color(WHITE,opacity),.28)

func flight(f:float):
	return source.lerp(marks[0],f)-Vector2(0,56*sin(f*PI))

func impact(c,p:Vector2,t:float,k:int):
	if t<0. or t>.83:return
	var a=1.-smoothstep(.055,.73,t)
	var hit=exp(-t*11.)
	halo(c,p,Vector2.ONE*(97.+70.*hit),Color(VIOLET,a*.9))
	halo(c,p,Vector2.ONE*80,Color(PINK,.86*a))
	for i in 3:
		var r=20.+(1.-exp(-t*7.))*72.
		sweep(c,p,Vector2.ONE*r,i*TAU/3.+t*3.,1.54,3.*a,Color(ICE,a))
	for i in 13:
		var d=Vector2.from_angle(i*2.4+k*.62)
		var reach=(44.+noise(i)*105.)*(1.-exp(-t*5.7))
		var q=p+d*reach+Vector2(0,t*t*111.)
		var col=Color([SUN,PINK,ICE][i%3],a)
		trail(c,q,q-d*39.*a,3.7*a,col)
		star(c,q,(3.+noise(i+4.)*10.)*a,col,t*2.)
	star(c,p,95.*hit+38.*a,Color(VIOLET,a),-.19)
	star(c,p,74.*hit+26.*a,Color(ICE,a),.52,.24)
	star(c,p,81.*hit+29.*a,Color(WHITE,a),-.19,.27)

func paint(c,over):
	if marks.size()!=3:return
	var t=clock
	var charge=smoothstep(.22,.9,t)*(1.-smoothstep(FIRE,FIRE+.22,t))
	if not over:
		shadow(c,feet[0],123.)
		for i in 3:
			shadow(c,feet[i+1],95.)
			var flash=charge*.2+maxf(0.,1.-absf(t-HIT-DELAYS[i])/.56)
			halo(c,feet[i+1],Vector2(165,53),Color(VIOLET,flash*.86))
		halo(c,feet[0],Vector2(202,62),Color(VIOLET,charge))
		for j in 3:
			sweep(c,feet[0],Vector2(151,34),t*3.5+2.094*j,1.8,4.,Color(ICE,charge))
		return
	cast(c,t,charge)
	if t>=FIRE and t<HIT+.32:comet_path(c,t,(t-FIRE)/(HIT-FIRE))
	var origin=source.lerp(gem,smoothstep(1.1,HIT,t))
	lightning(c,origin,marks[0],t-HIT,3,.79)
	for i in [1,2]:lightning(c,marks[0],marks[i],t-HIT-DELAYS[i],i)
	for i in 3:impact(c,marks[i],t-HIT-DELAYS[i],i)

func cast(c,t,charge):
	if charge>.001:
		var core=gem if t<FIRE else source
		halo(c,core,Vector2.ONE*138,Color(VIOLET,.93*charge))
		var radius=30.+50.*charge
		for i in 3:
			var start=t*4.+TAU*i/3.
			sweep(c,core,Vector2.ONE*radius,start,1.86,3.2,Color(PINK,charge))
			sweep(c,core,Vector2.ONE*(radius*.84),-start,1.7,1.8,Color(ICE,charge))
			star(c,core+radius*Vector2.from_angle(start),12.,Color(SUN,charge),start)
		for i in 18:
			var f=fposmod(t*1.36+i*.618,1.)
			var d=Vector2.from_angle(i*2.4+t*1.5)
			var q=core+d*(1.-f)*174.
			var col=Color(ICE if i%2 else SUN,charge*sin(f*PI))
			trail(c,q,q+d*36.,2.8,col)
			star(c,q,9.,col)
		star(c,core,72.*charge,Color(PINK,charge),t)
		star(c,core,53.*charge,Color(WHITE,charge),t)

func comet_path(c,t,f):
	if f<0. or f>=1.8:return
	var tail=1.-smoothstep(1.,1.8,f)
	var comet=PackedVector2Array()
	for j in 25:comet.append(flight(clampf(f-(24-j)*.032,0.,1.)))
	if comet[0].distance_to(comet[-1])>1.:
		for i in 24:
			var k=(i+1)/24.
			if comet[i].distance_squared_to(comet[i+1])<.01:continue
			var pc=comet[i]
			var end=comet[i+1]
			c.draw_line(pc,end,Color(VIOLET,.58*tail*k),36.*k*tail,true)
			c.draw_line(pc,end,Color(PINK,.95*tail*k),14.*k*tail,true)
			c.draw_line(pc,end,Color(WHITE,tail),6.*k*tail,true)
			halo(c,pc,Vector2.ONE*49,Color(VIOLET,.13*tail*k))
		for i in 8:star(c,comet[i*3]+Vector2(0,sin(i*1.7+t*24.)*23.),10.*tail,Color(ICE,tail))
	var tip=flight(minf(1.,f))
	halo(c,tip,Vector2.ONE*88,Color(VIOLET,tail))
	star(c,tip,54.*tail,ICE,t*6.)
	star(c,tip,38.*tail,WHITE,t*6.)