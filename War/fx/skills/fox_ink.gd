extends "res://fx/skills/brush.gd"

const INK=Color("1b1027")
const BLOOD=Color("9f0829")
const FIRE=Color("ff1639")
const GOLD=Color("ffb65d")
const CORE=Color("fffce1")
var grip=Vector2.ZERO
var bloom=Node2D.new()
var impact_point=Vector2.ZERO
var since_hit=-1.

func _ready():
	super()
	add_child(bloom)
	bloom.z_index=41
	bloom.material=CanvasItemMaterial.new()
	bloom.material.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	bloom.draw.connect(light_pass)

func sample_hit(t,point):
	since_hit=t
	impact_point=point
	bloom.queue_redraw()

# Torn, low clouds at the launch and braking points. The rim peels off last.
func dust(c,origin,age,dir,size):
	if age<0. or age>.74:return
	var f=age/.74
	var fade=1.-smoothstep(.17,1.,f)
	var rush=1.-pow(1.-f,5.)
	var base=origin-Vector2(82.*dir,rush*12.)*size*rush
	halo(c,base,Vector2(128,26)*size,Color(INK,fade*.72))
	for i in 9:
		var n=noise(i+7.+size*13.)
		var spread=(i*.127)
		var swirl=noise(i+21.)
		var p=base+Vector2(dir*(164.*spread-108.*n)*rush,-(1.-spread)*rush*(26.+swirl*83.))*size
		var r=(16.+29.*n)*(1.-spread*.65)*size*(.16+rush)*sqrt(fade)
		if r<.5:continue
		var v=Vector2(dir*r,r*(swirl-.5)*.51)
		var h=Vector2(0.,r)
		var col=Color(INK.lerp(Color("614868"),n*.54),.91*fade)
		c.draw_circle(p,r,col,true,-1.,true)
		c.draw_colored_polygon([p-h*.85,p-v*.65+h*.7,p+v*(2.+rush*2.2)+h*.34],col)
		sweep(c,p,Vector2.ONE*r*.95,-2.97+n,1.35+swirl,r*.18,Color("bda1b9",.54*fade))
		if i%2==0:
			c.draw_circle(p-h*1.52-v*.82,r*.32,col,true,-1.,true)
			trail(c,p-h*1.44-v*.8,p-h*1.01+v*1.56,r*.24,col)
		trail(c,p+h*.64,p+v*6.+h*.79,1.5,Color(FIRE,fade*.86))
	for i in 14:
		var p=origin+Vector2(-dir*(noise(i)*310.-80.)*rush,(-sin(f*PI)*noise(i*8.)*127.+17.*f))*size
		star(c,p,fade*(2.+6.*noise(i+1)),Color(INK,fade),i+age*6.,.45)

func streams(c,age,origin,finish):
	if age>.43:return
	var advance=clampf(age/.145,0.,1.)
	var fade=1.-smoothstep(.085,.31,age)
	var head=lerpf(origin.x,finish.x+63.,advance)
	var length=(head-origin.x)
	for i in 21:
		var h=noise(i)*146.+31.
		var p=Vector2(head-length*noise(i+13.)*.45,origin.y-h)
		var tail=p-Vector2(length*(.38+noise(i+5.)*.53),-14.+h*.09)
		var w=(2.+13.*pow(noise(i+13.),3.))*fade
		trail(c,p,tail,w,Color(INK,fade*.84))
		trail(c,p,tail,w*.39,Color(FIRE,fade))
		if i%3==0:trail(c,p,tail,w*.16,Color(GOLD,fade))

# Layer ink, vermilion and an ivory cutting edge on the same advancing crescent.
func cut(c,dt):
	var rise=smoothstep(-.055,.016,dt)
	var a=rise*(1.-smoothstep(.083,.32,dt))
	if a>.004:
		var center=impact_point+Vector2(171.,-23.)
		var turn=2.76+.84*smoothstep(-.055,.235,dt)
		var span=2.53*rise
		halo(c,impact_point,Vector2(235,162),Color(FIRE,.95*a))
		sweep(c,center,Vector2(222,87),turn-span,span,39.*a,Color(INK,.87*a),.28)
		sweep(c,center,Vector2(228,92),turn-span,span,28.*a,Color(BLOOD,a),.28)
		sweep(c,center,Vector2(235,96),turn-span,span,19.*a,Color(FIRE,a),.28)
		sweep(c,center,Vector2(237,100),turn-span,span,9.*a,Color(CORE,a),.28)
		sweep(c,center,Vector2(257,118),turn-span*.86,span*.94,3.2*a,Color(GOLD,a),.28)
		sweep(c,center,Vector2(214,51),turn+.14,span*.45,7.*a,Color(FIRE,a),.28)
		sweep(c,center,Vector2(214,52),turn+.14,span*.45,3.*a,Color(CORE,a),.28)
	if dt<0.:return
	var flash=1.-smoothstep(.041,.182,dt)
	if flash>.001:
		halo(c,impact_point,Vector2(158,150),Color(GOLD,flash))
		star(c,impact_point,168.*flash,Color(FIRE,flash),-.64,.215)
		star(c,impact_point,146.*flash,Color(CORE,flash),-.64,.135)
		star(c,impact_point,101.*flash,Color(CORE,flash),.17,.24)
		halo(c,impact_point,Vector2.ONE*79,Color(CORE,flash))
	# A wide fan from the cut and a finer spray off the moving guard.
	for i in 49:
		var guard=i>=31
		var seed_val=noise(11.+i)
		var life=(.22+.36*seed_val)*(.74 if guard else 1.)
		var f=dt/life
		if f>=1.:continue
		var v=Vector2.from_angle(PI+(noise(i*7.+2.73)-.5)*(5.9 if guard or i%4==0 else 2.45))
		var power=(112.+noise(i+7.)*243.)*(.54 if guard else 1.)
		var p=(grip if guard else impact_point)+v*power*(1.-pow(1.-f,3.))+Vector2(0,77.*f*f)
		var w=(1.-f)*(.38+seed_val)*(.65 if guard else 1.)
		var color=FIRE.lerp(GOLD,noise(i*3.))
		halo(c,p,Vector2.ONE*18.*w,Color(FIRE,.87*w))
		var tail=p-v*(8.+81.*w)*w
		trail(c,p,tail,4.3*w,color)
		trail(c,p,tail,1.84*w,CORE)
		star(c,p,4.6*w,CORE,f*6.+i,.36)

func light_pass():
	var dt=since_hit
	if dt<-.065 or dt>.39:return
	var a=smoothstep(-.065,.01,dt)*(1.-smoothstep(.055,.26,dt))
	halo(bloom,grip,Vector2(87,69),Color("ff612b",a*.8))
	halo(bloom,impact_point,Vector2(285,149),Color("ff1b10",.52*a))
	halo(bloom,impact_point,Vector2(112,105),Color("ffdfbb",a))
	halo(bloom,impact_point,Vector2(262,14),Color("ffb160",a))
	if a<.001:return
	var turn=2.76+.84*smoothstep(-.055,.235,dt)
	for i in 16:
		var angle=turn-i*.15
		var p=impact_point+Vector2(171.,-23.)+(Vector2.from_angle(angle)*Vector2(237,100)).rotated(.28)
		halo(bloom,p,Vector2(77,57),Color("ff462b",a*.37*sin(i*PI/16.)))