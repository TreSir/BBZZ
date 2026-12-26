extends "res://fx/skills/brush.gd"
const BURST=1.46
const ICE=Color("75edff")
const BLUE=Color("326bf9")
const RED=Color("ed3124")
const FIRE=Color("ff8323")
const GOLD=Color("ffd04d")
const PEAK=Color("fff9c3")
const WHITE=Color.WHITE
var foot=Vector2(800,592)
var coat=ShaderMaterial.new()
var flame=ColorRect.new()
var heat=0.
var burst=0.
var surge=0.
var charge=0.
var settled=false

func _ready():
	super()
	coat.shader=preload("res://fx/skills/ignition.gdshader")
	flame.material=ShaderMaterial.new()
	flame.material.shader=preload("res://fx/skills/blaze.gdshader")
	flame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flame.z_index=-12
	add_child(flame)

func sample(t:float):
	var dt=t-BURST
	var idle_fire=foot==Vector2.ZERO and dt>1.15
	if idle_fire and settled:
		flame.material.set_shader_parameter("clock",t)
		coat.set_shader_parameter("clock",t)
		return
	settled=idle_fire
	super(t)
	heat=smoothstep(-.105,.135,dt)
	burst=exp(-maxf(dt,0.)*3.2)*smoothstep(-.09,.012,dt)
	surge=sin(PI*smoothstep(-.064,.34,dt))
	charge=smoothstep(.27,1.17,t)*(1.-smoothstep(-.04,.21,dt))
	flame.visible=heat>.001
	flame.size=Vector2(615+burst*221.,538+burst*124.)
	flame.position=foot-Vector2(flame.size.x*.5,flame.size.y-40)
	flame.material.set_shader_parameter("clock",t)
	flame.material.set_shader_parameter("energy",heat)
	flame.material.set_shader_parameter("burst",burst)
	coat.set_shader_parameter("ground",to_global(foot).y)
	coat.set_shader_parameter("height",365.*scale.y)
	coat.set_shader_parameter("progress",smoothstep(-.18,.16,dt))
	coat.set_shader_parameter("flash",burst*.92)
	coat.set_shader_parameter("clock",t)

func shard(c,p:Vector2,d:Vector2,r:float,a:float,hot:bool):
	if r<1.:return
	var tip=p+d*r
	var b=p-d*r*.62
	var side=d.orthogonal()*r*.37
	c.draw_colored_polygon([tip,p+side,b,p-side],Color(RED if hot else BLUE,a))
	c.draw_colored_polygon([tip,p+side,b,p],Color(GOLD if hot else ICE,a))
	c.draw_colored_polygon([tip,p,p-side*.75],Color(PEAK if hot else WHITE,a))
	c.draw_polyline([p+side,tip,p-side],Color(WHITE,a),1.4,true)

func paint(c,over):
	if settled:return
	var t=clock
	var p=foot
	var dt=t-BURST
	var center=p-Vector2(0,150)
	if not over:
		shadow(c,p,191.)
		halo(c,center,Vector2(386,369),Color(BLUE,charge))
		halo(c,p,Vector2(356,108),Color(ICE,charge))
		halo(c,center,Vector2(414,395),Color(RED,heat*.85))
		halo(c,p,Vector2(384,96),Color(FIRE,heat*.9))
		halo(c,p,Vector2(282,73),Color(GOLD,heat))
		halo(c,p,Vector2(164,33),Color("4b111e",.9*heat+.53*charge))
		if heat>.01:
			for i in 11:
				var theta=i*TAU/11.+sin(t*2.+i)*.023
				var dir=Vector2.from_angle(theta)*Vector2(1.,.25)
				var dist=133.+86.*noise(i)
				var crack=PackedVector2Array([p+dir*57.,p+dir*dist*.65+Vector2(12,-3),p+dir*dist*.77-Vector2(11,4),p+dir*dist])
				c.draw_polyline(crack,Color(RED,.52*heat),5.,true)
				c.draw_polyline(crack,Color(GOLD,.75*heat),2.,true)
		if charge>.01:
			var r=232.*(.65+.35*charge)
			for i in 6:
				var phase=t*1.6+i*TAU/6.
				sweep(c,p,Vector2(r,66),phase,.98,5.,Color(ICE,charge))
				sweep(c,p,Vector2(r-16,60),phase,.98,1.5,Color(WHITE,charge))
				for j in 3:
					var d=Vector2.from_angle(phase+.34*j)
					shard(c,p+d*Vector2(r,66),d,12.,charge,false)
			for i in 30:
				var a=t*3.1+i*2.4
				var f=fposmod(i*.42+t*.93,1.)
				var q=center+Vector2(cos(a)*330.,sin(a)*244.)*(1.-f)
				var col=Color(ICE if i%2 else WHITE,charge*sin(f*PI))
				trail(c,q,q+Vector2.from_angle(a-.7)*109.,4.,col)
				star(c,q,11.*sin(f*PI),col,t)
		if dt>=0. and dt<.95:
			var a=1.-smoothstep(.14,.94,dt)
			var radius=140.+392.*(1.-exp(-dt*4.))
			for i in 5:
				var angle=i*TAU/5.+dt*2.7
				sweep(c,p,Vector2(radius,radius*.29),angle,1.21,10.*a,Color(FIRE,a))
				sweep(c,p,Vector2(radius,radius*.29),angle,1.12,5.*a,Color(PEAK,a))
			for i in 20:
				var dir=Vector2.from_angle(i*2.4)
				var tip=p+dir*Vector2(radius,radius*.29)*(.5+.48*noise(i))
				trail(c,p.lerp(tip,.23),tip,10.*a,Color(RED,a))
				trail(c,p.lerp(tip,.16),tip,5.*a,Color(GOLD,a))
			for i in 30:
				var d=Vector2.from_angle(i*2.4)
				var q=center+d*Vector2(440,354)*(.62+.38*noise(i+5.))
				trail(c,center.lerp(q,.1+dt*.86),q,27.*a*a,Color(PEAK,a*a))
	if charge>.001:
		for i in 24:
			var angle=i*2.4+t*2.9+noise(i+3)*.9
			if (sin(angle)>0.)!=over:continue
			var f=fposmod(i*.618+t*.68+noise(i)*.25,1.)
			var rad=222.-67.*f
			var q=p+Vector2(cos(angle)*rad,sin(angle)*48.-f*338.)
			var fade=charge*sin(f*PI)
			shard(c,q,Vector2.from_angle(angle+t*6.),(11.+13.*noise(i))*fade,fade,false)
	if not over:return
	if dt>=0. and dt<1.12:
		for i in 36:
			var life=.54+noise(i)*.55
			var u=dt/life
			if u>=1.:continue
			var d=Vector2.from_angle(i*2.4)
			var q=center+d*Vector2(1.,.68)*(75.+(240.+noise(i+5)*280.)*(1.-pow(1.-u,3.)))
			q.y+=370.*dt*dt-210.*dt
			var a=1.-smoothstep(.41,1.,u)
			trail(c,q,q-d*84.*a,4.*a,Color(ICE if i%3 else FIRE,a))
			shard(c,q,Vector2.from_angle(i*2.4+dt*7.),(9.+noise(i)*17.)*a,a,i%3==0)
	if heat>.01:
		for i in 4:
			var f=fposmod(dt*1.65+i*.25,1.)
			var a=(.37+.66*surge)*sin(f*PI)*heat
			var q=p-Vector2(0,f*(71.+surge*204.))
			var r=195.+surge*77.-f*36.
			var angle=.05+i*.34+f*.64
			sweep(c,q,Vector2(r,51),angle,2.62,9.*a,Color(RED,a),-.19)
			sweep(c,q,Vector2(r,51),angle,2.28,5.*a,Color(PEAK,a),-.19)
		for i in 62:
			var u=fposmod(dt*(.57+noise(i)*.45)+i*.618,1.)
			var x=(1. if i%2 else -1.)*(100.+155.*noise(i+4.))
			var q=p+Vector2(x+sin(t*5.+i)*u*58.,30.-u*(280.+249.*noise(i+7.)))
			var a=sin(u*PI)*heat
			trail(c,q,q+Vector2(14.*cos(i+t),36.*a),4.*a,Color(RED,a))
			halo(c,q,Vector2.ONE*19.,Color(FIRE,.55*a))
			shard(c,q,Vector2.from_angle(-1.6+.46*sin(i+t*5.)),(3.+6.*noise(i))*a,a,true)
	halo(c,center,Vector2(337,258),Color(GOLD,burst*.76))
	if burst>.01:
		star(c,center,169.*burst,Color(WHITE,burst),.2,.11)
		halo(c,center,Vector2(528,28),Color(PEAK,burst))