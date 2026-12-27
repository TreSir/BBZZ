extends "res://fx/skills/brush.gd"
# Offline art for the live melee contacts. The origin is the target's feet
# for the two slams, and the contact point for weapons and armour.
const CLIPS={
	"frost_floor":32,"fury_floor":34,"frost":32,"fury":34,
	"bash":23,"parry":16,"rend":24,"bite":13,"strike":14,"saber":16,
	"snow":21,"soil":21,"focus":18,"kindle":18,"brace":12,"hunt":10,"drain":26
}
const WHITE=Color("fffeea")
const SUN=Color("ffcb47")
const FIRE=Color("ff5215")
const MAGMA=Color("a61920")
const NAVY=Color("122059")
const IRIS=Color("5156ee")
const AZURE=Color("0875f2")
const CYAN=Color("41eaff")
const ICE=Color("d5ffff")
const JADE=Color("00cbb0")
const SOUL=Color("7dffe6")

func frame(c,k,u):
	match k:
		"frost_floor","fury_floor":fault(c,u,k=="fury_floor")
		"frost","fury":rupture(c,u,k=="fury")
		"rend":fangs(c,u)
		"saber":saber(c,u)
		"bash","parry":shield(c,u,k=="bash")
		"snow","soil":cloud(c,u,k=="soil")
		"focus","kindle","brace","hunt":charge(c,k,u)
		"strike","bite":contact(c,u,k=="bite")
		"drain":drain(c,u)

# Curved ink stroke with a full belly, sharp tip and optional rolling edge.
func brush(c,p:Vector2,b:Vector2,q:Vector2,r:float,tint:Color,bias:=0.):
	if r<.1 or tint.a<.004:return
	var pts=PackedVector2Array()
	var back=PackedVector2Array()
	for j in 21:
		var t=j*.05
		var m=p.lerp(b,t)
		var n=b.lerp(q,t)
		var v=m.lerp(n,t)
		var w=(n-m).normalized().orthogonal()*r*pow(maxf(0.,sin(PI*t)),.68)*(1.+bias*(t-.5))
		pts.append(v+w)
		back.append(v-w)
		if j>0:c.draw_primitive([pts[j-1],pts[j],back[j],back[j-1]],[tint],[])

func flash(c,p,s,edge,lit,a,turn):
	halo(c,p,Vector2(1.35,.86)*s,Color(edge,.91*a))
	halo(c,p,Vector2(1.7,.14)*s,Color(lit,.87*a))
	star(c,p,s,Color(edge,a),turn,.29)
	star(c,p,.83*s,Color(lit,a),turn,.19)
	star(c,p,.6*s,Color(WHITE,a),turn,.16)

func chip(c,p,v,w,edge,lit,a):
	if w<.3 or a<.01:return
	var n=v.normalized().orthogonal()*w
	c.draw_polygon([p-v,p+n,p+v,p-n],[Color(edge,a),Color(edge,a),Color(lit,a),Color(lit,a)])
	c.draw_colored_polygon([p-v*.32,p-n,p+v],Color(WHITE,.9*a))

func fault(c,u,hot):
	var fade=1.-smoothstep(.39,.99,u)
	var radius=117. if hot else 88.
	var spread=1.-pow(1.-minf(1.,u*2.15),3.)
	var rim=MAGMA if hot else AZURE
	var lit=SUN if hot else CYAN
	var ink=Color("502032") if hot else NAVY
	var size=radius*(.43+.57*spread)
	halo(c,Vector2.ZERO,Vector2(size*1.25,size*.53),Color(ink,.99*fade))
	halo(c,Vector2.ZERO,Vector2(size,size*.36),Color(rim,.96*fade))
	for i in 9:
		var d=Vector2.from_angle(TAU*i/9.+noise(i)*.26)*Vector2(1.,.44)
		var step=d*radius*spread*(.77+noise(i+3)*.27)
		var j=step.orthogonal()*Vector2(.14,.079)*(1. if i%2 else -1.)
		var pts=PackedVector2Array([Vector2.ZERO,step*.28+j,step*.52-j*.33,step*.62+j,step])
		if step.length()<3.:continue
		c.draw_polyline(pts,Color(ink,.94*fade),5.2,true)
		c.draw_polyline(pts,Color(lit,.94*fade),2.8,true)
		c.draw_polyline(pts,Color(WHITE,fade),1.12,true)
		trail(c,pts[2],pts[2]+step*.26-j*3.,1.76,Color(ink,fade))
	for k in 2:
		var t=clampf((u-k*.12)*1.9,0.,1.)
		if t==0. or t>=1.:continue
		var r=radius*(.19+1.02*(1.-pow(1.-t,3.)))
		for i in 4:
			var start=i*PI*.5+.63*t+k*.3
			sweep(c,Vector2.ZERO,Vector2(r,r*.44),start,1.53,9.*(1.-t),Color(rim,.95*(1.-t)))
			sweep(c,Vector2.ZERO,Vector2(r+2.,r*.44+2.),start,1.48,5.3*(1.-t),Color(lit,1.-t))
			sweep(c,Vector2.ZERO,Vector2(r+3.,r*.44+3.),start,1.4,2.7*(1.-t),Color(WHITE,1.-t))
	# Taller shapes live behind the victim, short splinters in front.
	for i in 7:
		var x=float(i-3)
		var start=Vector2(20.*x+6.*(noise(i+3)-.5),-10.+x*x*.9)
		var t=(u-.026*absf(x)-.033*noise(i+2))*1.25
		if t<=0. or t>=1.:continue
		var h=(58.+noise(i*3+1)*54.-absf(x)*5.+12.*(i%2))*(1. if hot else .9)
		var tip=Vector2(12.*x+6.+noise(i*4.)*16.,-h)
		if hot:plume(c,start,tip,t,18.-absf(x)*1.6,i)
		else:spire(c,start,tip,t,14.-absf(x)*1.5)

func spire(c,p,axis,t,r):
	var a=1.-smoothstep(.46+noise(p.x)*.28,.99,t)
	var h=(1.-pow(1.-minf(t*4.7,1.),3.))*(.28+.72*a)
	if a<.01 or h<.07:return
	var w=Vector2(r*a,0)
	var top=p+axis*h
	var left=p+axis*h*.56-w
	var right=p+axis*h*.69+w*.77
	var spine=p+axis*h*.59-w*.22
	var base=p+Vector2(0,1.5*a)
	c.draw_colored_polygon([p-w, left, top, right, p+w,base],Color(NAVY,a))
	c.draw_primitive([p-w,left,spine,base],[Color(NAVY,a),Color(AZURE,a),Color(CYAN,a),Color(AZURE,a)],[])
	c.draw_primitive([base,spine,right,p+w],[Color(IRIS,a),Color(AZURE,a),Color(AZURE,a),Color(NAVY,a)],[])
	c.draw_primitive([spine,top,right],[Color(AZURE,a),Color(CYAN,a),Color(AZURE,a)],[])
	c.draw_colored_polygon([left,top,spine],Color(ICE,a))
	c.draw_colored_polygon([p+w,spine,right],Color(CYAN,.59*a))
	c.draw_polyline([p-w,left,top,right,p+w],Color(ICE,a),1.65,true)
	c.draw_polyline([base,spine,top],Color(WHITE,.86*a),1.3,true)
	halo(c,top,Vector2.ONE*21.,Color(CYAN,a*.89))
	var glint=a*(.5+.5*cos(12.*t+noise(p.x)*6.))
	star(c,top,13.*glint,Color(WHITE,a),t*2.)

func plume(c,p,axis,t,r,i):
	var a=1.-smoothstep(.38,1.,t)
	var h=(1.-pow(1.-minf(t*3.7,1.),3.))*(.59+.41*a)
	if a<.01 or h<.035:return
	var base=p+axis*(1.-a)*.52
	var tip=p+axis*h+Vector2(sin(i+t*9.)*9.,0.)
	var turn=Vector2(15.*cos(i+t*8.),0.)
	var bend=base.lerp(tip,.46)+turn
	halo(c,bend,Vector2(32.,48.),Color(FIRE,a*.8))
	for j in 3:
		var q=tip.lerp(base,j*.15)+Vector2(j*2.,0.)
		brush(c,base+Vector2(0,7),bend,q,r*(1.-.29*j)*a,Color([MAGMA,FIRE,SUN][j],a),-1.25)
	brush(c,base,base.lerp(bend,.5)-turn*.3,base.lerp(tip,.54),r*.23*a,Color(WHITE,a))
	var fork=base.lerp(tip,.46)+turn*.7
	var curl=tip+axis*.14-turn*.48
	brush(c,fork,tip.lerp(fork,.3)-turn,curl,r*.34*a,Color(FIRE,a))
	brush(c,fork,tip.lerp(fork,.3)-turn,curl,r*.13*a,Color(SUN,a))
	var ember=base.lerp(tip,.76)-turn*.9+axis*t*.48
	brush(c,ember,ember+turn*.42+axis*.14,ember+axis*.26,r*.21*a,Color(SUN,a))

func rupture(c,u,hot):
	var pop=1.-smoothstep(.02,.33,u)
	var a=1.-smoothstep(.34,.97,u)
	var edge=FIRE if hot else AZURE
	var lit=SUN if hot else CYAN
	var p=Vector2(-8,-15)
	# The contact stays low. A short radial spray carries the force outwards.
	flash(c,p,38.*pop,edge,lit,pop,.19+u)
	for i in 11:
		var ray=Vector2.from_angle(i*2.4)*Vector2(1.,.54)
		var tip=p+ray*(37.+noise(i+3.)*39.)*(1.-pop*.56)
		trail(c,tip,p,5.6*pop,Color(edge,pop))
		trail(c,tip,p,2.1*pop,Color(WHITE,pop))
	if not hot:
		for i in 17:
			var t=clampf((u-.42-.17*noise(i+1.))*2.44,0.,1.)
			if t<=0. or t>=1.:continue
			var x=(noise(i+5.)-.5)*129.
			var y=-12.-noise(i+17.)*55.
			var at=Vector2(x*(1.+.76*t)+10.,y*(1.-t*t)-sin(t*PI)*22.)
			var f=pow(sin(t*PI),.7)
			chip(c,at,Vector2.from_angle(i+5.*t)*7.*f,3.*f,AZURE,ICE,f)
			halo(c,at,Vector2.ONE*13.*f,Color(CYAN,.56*f))
	for i in 6:
		var x=float(i-3) if i<3 else float(i-2)
		var t=(u-absf(x)*.032)*1.24
		if t<=0. or t>=1.:continue
		var start=Vector2(x*(23. if hot else 18.)+5.*cos(i*4.),9.+sin(i*4.)*4.)
		var axis=Vector2(x*(13. if hot else 9.),-8.-absf(x)*9.-noise(i+4.)*13.)
		if hot:plume(c,start,axis,t,11.,i)
		else:spire(c,start,axis,t,8.)
	for i in 28:
		var f=clampf((u-noise(i+1.)*.14)*1.19,0.,1.)
		if f<=0. or f>=1.:continue
		var side=1. if i%2 else -1.
		var dist=side*(28.+noise(i+3.)*(112. if hot else 78.))
		var speed=44.+noise(i+6.)*103.
		var v=Vector2(dist*1.36*(1.4-f),-speed*2.+speed*4.*f).normalized()
		var at=Vector2(dist*(1.-pow(1.-f,2.)),speed*2.*f*(f-1.)-12.+noise(i)*22.)
		var r=(3.6+noise(i+2.)*5.)*a
		if hot:at.y-=f*(40.+noise(i+9.)*70.)
		if i%3==0:
			halo(c,at,Vector2.ONE*14.,Color(edge,a))
			star(c,at,r,Color(lit,a),u*5.)
			star(c,at,r*.74,Color(WHITE,a),u*5.)
		elif hot:
			trail(c,at,at-v*23.*a,3.2*a,Color(FIRE,a))
			trail(c,at,at-v*12.*a,1.6*a,Color(WHITE,a))
		else:chip(c,at,v*r,r*.46,IRIS,CYAN,a)
	for j in [-1.,1.]:
		var f=clampf(u*1.72,0.,1.)
		var at=Vector2(j*34.,5.)
		var end=Vector2(j*(40.+76.*f),-f*53.)
		var ctrl=Vector2(end.x-j*21.,end.y*.04+16.)
		brush(c,at.lerp(ctrl,f),ctrl,end,7.*(1.-f),Color(edge,1.-f))
		brush(c,at.lerp(ctrl,f),ctrl,end,3.*(1.-f),Color(WHITE,1.-f))

func shield(c,u,bash):
	var pop=1.-smoothstep(.015,.38,u)
	var a=1.-smoothstep(.3,.95,u)
	var open=1.-pow(1.-minf(1.,u*2.7),3.)
	var lit=SUN if bash else SOUL
	var rim=Color("db590d") if bash else AZURE
	var p=Vector2(-9.+open*9.,0.)
	halo(c,p,Vector2(37,64),Color(rim,a*.87))
	# Perspective: the outer and inner shield rims share a curved, foreshortened plane.
	for i in 2:
		var rad=Vector2(16.+open*7.,32.+open*22.)*(1.-.16*i)
		var center=p-Vector2(8.*i,0)
		sweep(c,center,rad,-1.83,3.66,8.-i*4.,Color(NAVY,a*.82),-.09)
		sweep(c,center+Vector2(1,0),rad,-1.83,3.66,5.8-i*3.,Color(lit,a),-.09)
		sweep(c,center+Vector2(3,0),rad,-1.76,3.52,2.3-i,Color(WHITE,a),-.09)
	for i in 5:
		var axis=Vector2.from_angle((i-2)*.58)
		var at=p+axis*Vector2(20.,45.)
		chip(c,at,axis*(6.+pop*4.),3.3*a,NAVY,lit,a)
	if bash:
		for k in 2:
			var t=clampf((u-k*.09)*1.45,0.,1.)
			var at=p+Vector2(t*66.-7.,0.)
			var h=34.+22.*t
			for sign_y in [-1,1]:
				var end=at+Vector2(-27.,sign_y*h)
				brush(c,end,at+Vector2(6,sign_y*h*.43),at+Vector2(7,0),6.*(1.-t),Color(rim,1.-t))
				brush(c,end,at+Vector2(6,sign_y*h*.43),at+Vector2(7,0),3.4*(1.-t),Color(WHITE,1.-t))
	flash(c,p+Vector2(20,0),33.*pop,rim,lit,pop,-.26)
	for i in 14:
		var v=Vector2.from_angle((noise(i+4.)-.5)*2.9)
		var at=p+Vector2(19,0)+v*(7.+(32.+noise(i+3.)*37.)*open)+Vector2(0,u*u*26.)
		trail(c,at,at-v*28.*a,2.8*a,Color(rim,a))
		trail(c,at,at-v*22.*a,1.3*a,Color(WHITE,a))
		if i%3==0:chip(c,at,v*6.*a,3.*a,rim,lit,a)

func fangs(c,u):
	var a=1.-smoothstep(.42,1.,u)
	var pop=1.-smoothstep(.03,.4,u)
	halo(c,Vector2.ZERO,Vector2(69,56),Color(IRIS,a*.77))
	# Three staggered, hooked cuts converge on the bite point.
	for i in 3:
		var t=clampf((u-i*.061)*1.19,0.,1.)
		if t<=0. or t>=1.:continue
		var reach=1.-pow(1.-minf(t*3.,1.),3.)
		var f=smoothstep(.32,1.,t)
		var start=Vector2(27.+i*14.,-58.+i*9.)
		var mid=Vector2(-5.+i*10.,-21.+i*8.)
		var end=Vector2(-59.+i*13.,26.+i*11.)
		var from=start.bezier_interpolate(mid,mid,end,f)
		var to=start.bezier_interpolate(mid,mid,end,reach)
		var bend=from.lerp(to,.48)+Vector2(13.,9.)*(reach-f)
		var w=(1.-f)*(1. if i==1 else .8)
		brush(c,from,bend,to,10.*w,Color(NAVY,a))
		brush(c,from,bend,to,7.*w,Color(IRIS,a))
		brush(c,from,bend,to,4.9*w,Color(CYAN,a))
		brush(c,from,bend,to,2.3*w,Color(WHITE,a))
		star(c,to,14.*w,Color(ICE,a),u*5.)
	for side in [-1,1]:
		var v=Vector2(side*.91,-side*.42)
		var t=1.-pow(1.-u,3.)
		for i in 6:
			var at=v.rotated((noise(i+5)-.5)*1.46)*(23.+t*(24.+noise(i+6)*31.))
			chip(c,at,v.rotated(u*3.+i)*8.*a,3.6*a,IRIS,CYAN,a)
	flash(c,Vector2.ZERO,38.*pop,IRIS,CYAN,pop,.4)

func contact(c,u,bite):
	var a=1.-smoothstep(.18,1.,u)
	var k=1.-pow(1.-u,3.)
	var edge=IRIS if bite else Color("da5312")
	var lit=CYAN if bite else SUN
	if bite:
		for sy in [-1,1]:
			var at=Vector2(0,sy*(9.+13.*k))
			brush(c,at+Vector2(-32,sy*17.),at+Vector2(12,-sy*17.),at+Vector2(27,-sy*8.),4.*a,Color(NAVY,a))
			brush(c,at+Vector2(-32,sy*17.),at+Vector2(12,-sy*17.),at+Vector2(27,-sy*8.),2.1*a,Color(CYAN,a))
	for i in 9:
		var v=Vector2.from_angle(i*2.4)
		var p=v*(6.+k*(19.+noise(i+3)*26.))
		trail(c,p,p-v*23.*a,2.2*a,Color(edge,a))
		trail(c,p,p-v*17.*a,1.22*a,Color(WHITE,a))
	flash(c,Vector2.ZERO,34.*(1.-k),edge,lit,a,u*.85+.35)

func cloud(c,u,soil):
	var a=1.-smoothstep(.11,.98,u)
	var col=Color("ebbc7f") if soil else Color("d2edff")
	var ink=Color("a46e46") if soil else Color("729ddd")
	for i in 12:
		var s=1 if i%2 else -1
		var t=clampf((u-noise(i+8)*.18)*1.26,0.,1.)
		if t<=0. or t>=1.:continue
		var p=Vector2(s*(13.+noise(i+6)*45.)*(1.-pow(1.-t,3.)),-6.-14.*t-9.*sin(t*PI)*noise(i+5))
		var r=(8.+noise(i+3)*8.)*pow(sin(PI*t),.6)
		c.draw_circle(p,r,Color(ink,.39*a),true,-1.,true)
		c.draw_circle(p-Vector2(1,r*.26),r*.92,Color(col,.82*a),true,-1.,true)
		c.draw_circle(p-Vector2(1,r*.56),r*.62,Color(WHITE,.51*a),true,-1.,true)
		var dir=Vector2(s*2.,-sin(PI*t)*3.).normalized()
		chip(c,p+Vector2(0,-sin(PI*t)*28.),dir*5.,2.1,ink,col,a)

func charge(c,k,u):
	var a=smoothstep(.02,.69,u)
	var color=FIRE if k=="kindle" else (SUN if k=="brace" else (IRIS if k=="hunt" else AZURE))
	var lit=SUN if k=="kindle" else (WHITE if k=="brace" else CYAN)
	var r=9.+(1.-u)*33.
	halo(c,Vector2.ZERO,Vector2.ONE*34.*a,Color(color,a))
	for i in 3:
		var start=i*TAU/3.+u*3.8
		sweep(c,Vector2.ZERO,Vector2(r,r*.83),start,1.47,a*3.,Color(color,a),.28)
		sweep(c,Vector2.ZERO,Vector2(r-1.,r*.83-1.),start,1.27,a*1.6,Color(lit,a),.28)
	for i in 9:
		var t=fposmod(u+i*.618,1.)
		var axis=Vector2.from_angle(i*2.4+u*.5)
		var at=axis*(9.+37.*(1.-t))
		trail(c,at,at+axis*17.,1.8,Color(lit,a*sin(t*PI)))
	flash(c,Vector2.ZERO,21.*a,color,lit,a,u*2.)

func drain(c,u):
	var a=1.-smoothstep(.59,1.,u)
	for i in 3:
		var t=clampf((u-i*.094)*1.62,0.,1.)
		if t<=0. or t>=1.:continue
		var start=Vector2(77.,12.-13.*i)
		var mid=Vector2(45.,-80.+i*44.)
		var end=Vector2.ZERO
		var p=start.bezier_interpolate(mid,mid,end,t)
		var tail=start.bezier_interpolate(mid,mid,end,maxf(0.,t-.32))
		brush(c,tail,tail.lerp(p,.5)-Vector2(0,4.),p,3.,Color(JADE,a))
		halo(c,p,Vector2.ONE*18.,Color(JADE,a))
		star(c,p,9.,Color(SOUL,a),u*6.)
		star(c,p,6.,Color(WHITE,a),u*6.)
	var f=sin(PI*smoothstep(.4,1.,u))
	halo(c,Vector2.ZERO,Vector2(34,51),Color(JADE,f*.88))
	for i in 2:
		sweep(c,Vector2.ZERO,Vector2(35,13),u*6.+i*PI,2.8,3.*f,Color(SOUL,f),-.36)

# Short follow-up strokes inherit the fox's red lacquer and ink colours.
func saber(c,u):
	var a=1.-smoothstep(.28,.93,u)
	var ink=Color("260f27")
	var red=Color("f01c3a")
	var f=1.-pow(1.-minf(1.,u*2.6),3.)
	var start=Vector2(-50,26)
	var end=Vector2(51,-46)
	var ctrl=Vector2(29,33)
	var p=start.bezier_interpolate(ctrl,ctrl,end,smoothstep(.29,.99,u))
	var q=start.bezier_interpolate(ctrl,ctrl,end,f)
	var bend=p.lerp(q,.5)+Vector2(36,34)*sin((1.-smoothstep(.29,.99,u))*f*1.52)
	brush(c,p,bend,q,10.*a,Color(ink,a))
	brush(c,p,bend+Vector2(2,2),q,7.2*a,Color(red,a))
	brush(c,p,bend+Vector2(4,5),q,2.6*a,Color(WHITE,a))
	brush(c,p,bend+Vector2(15,14),q,1.6*a,Color(red,a))
	flash(c,q,18.*a,red,FIRE,a,.5)
	flash(c,Vector2.ZERO,26.*a*(1.-f),red,SUN,a,.72)
	for i in 8:
		var v=Vector2.from_angle(-.83+(noise(i+6)-.5)*1.9)*(1. if i%2 else -1.)
		var at=v*(12.+noise(i+1)*45.)*(1.-pow(1.-u,3.))
		var axis=v.rotated(u*4.+i)
		brush(c,at-axis*8.,at+axis.orthogonal()*5.,at+axis*6.,2.4*a,Color(red if i%2 else ink,a))
