extends "res://fx/skills/brush.gd"

# Six field skills. Geometry is sampled in local battle pixels so that cinematic
# previews, paused frames, mirrored teams and live effects share a single clock.
const Impact=preload("res://scripts/impact_fx.gd")
const Poses=preload("res://scripts/poses.gd")
const Catalog=preload("res://scripts/character_catalog.gd")
const WindFeather=preload("res://fx/skills/wind_feather.gd")
var feathers=WindFeather.new()
const ICE=Color("63faff")
const BLUE=Color("1365df")
const PEARL=Color("fffced")
const GOLD=Color("ffdc69")
const AMBER=Color("ff7626")
const HONEY=Color("af3313")
const MINT=Color("7cffc7")
const JADE=Color("02826e")
const VIOLET=Color("8632ed")
const PINK=Color("ff90ff")
const INK=Color("221139")
var spring=false
var crowded=false
var lights

func _exit_tree():
	feathers.release()

func shine(p:Vector2,tint:Color,strength:float):
	if lights:lights.cast(p,tint,strength)

func shard(c,p:Vector2,v:Vector2,w:float,tint:Color,core:Color,alpha:float):
	if alpha<.01 or w<.24 or v.length_squared()<1.:return
	var n=v.normalized().orthogonal()*w
	c.draw_set_transform(p)
	c.draw_polygon([-v*.46,-n,v,n],[Color(tint,alpha),Color(tint,alpha),Color(core,alpha),Color(core,alpha)])
	c.draw_colored_polygon([-v*.4,n,v],Color(PEARL,alpha*.77))
	c.draw_set_transform(Vector2.ZERO)

func glint(c,p:Vector2,r:float,col:Color,a:float,angle:float=0.):
	if a<.006:return
	halo(c,p,Vector2.ONE*r*2.1,Color(col,a*.86))
	star(c,p,r,Color(col,a),angle,.28)
	star(c,p,r*.79,Color(PEARL,a),angle,.16)

func spark_fan(c,p:Vector2,r:float,d:int,u:float):
	var a=1.-smoothstep(.04,.48,u)
	if a<.02:return
	halo(c,p,Vector2(1.93,.16)*r,Color(PEARL,a))
	for i in 6:
		var v=Vector2.from_angle(i*1.01+.26+noise(i)*.38)*Vector2(d,1.)
		var reach=(.8+noise(i+7)*.88)*r*(.5+u*2.28)
		trail(c,p,p+v*reach,3.25*a,Color(AMBER,a))
		trail(c,p,p+v*reach,1.77*a,Color(PEARL,a))

func windup(c,id:int,p:Vector2,d:int,u:float,empowered:bool):
	if u<=0. or u>1. or (crowded and not empowered):return
	var radius=smoothstep(0.,.88,u)
	match id:
		4:
			if not empowered:return
			for i in 2:
				var q=p+Vector2(-d*(16.+i*9.+7.*radius),-14.-i*6.)
				trail(c,q,q+Vector2(d*15,2),2.*radius,Color(AMBER,radius))
		5:
			# Measured spearhead positions at rest, full draw and extension.
			var draw_back=smoothstep(.02,.60,u)*(1.-smoothstep(.64,1.,u))
			var thrust=smoothstep(.64,1.,u)
			var tip=Vector2(60.,-53.)
			tip+=Vector2(-12.,11.)*draw_back+Vector2(31.,8.)*thrust if empowered else Vector2(-19.,-10.)*draw_back+Vector2(26.,17.)*thrust
			var q=p+Vector2(d*tip.x,tip.y)
			glint(c,q,(19. if empowered else 12.)*radius,ICE,radius,u*1.4)
			if empowered:
				for i in 3:
					var v=Vector2.from_angle(i*TAU/3.+u*2.)
					shard(c,q+v*(6.+26.*(1.-u)),v*6.,2.,BLUE,ICE,radius)
		6:
			WindFeather.draw_bow(self,c,p,d,u,empowered)
		7:
			if empowered:
				var q=p+Vector2(d*15.,-46.)
				glint(c,q,16.*radius,PINK,radius,u)
				trail(c,q,q-Vector2(d*56.,1),3.*radius,Color(VIOLET,radius))
		8:
			glint(c,p+Vector2(d*30.,-58.),14.*radius,MINT,radius,u*2.)
		9:
			if not empowered:return
			var q=p+Vector2(d*36.,-7.)
			halo(c,q,Vector2(78,13),Color(AMBER,.79*radius))
			for i in 4:
				sweep(c,q,Vector2(67.-22.*u,18.-4.*u),i*PI*.5+u*2.,1.18,2.*radius,Color(GOLD,radius))

func paint_skill(c,kind:String,p:Vector2,q:Vector2,age:float,duration:float,d:int,tier:int,height:float,ground=false):
	if age<0. or age>=duration:return
	var u=age/duration
	var mid=q-Vector2(0.,height*.47)
	if kind=="stomp":
		if ground:Impact.stomp(c,q,clampf(age/.57,0.,1.),spring)
		else:
			if age<.54 and not crowded:
				# Keep subpixel fragments near the origin while triangulating.
				c.draw_set_transform(q)
				Impact.debris(c,Vector2.ZERO,age/.57,spring)
				c.draw_set_transform(Vector2.ZERO)
		glacier(c,q,u,ground)
	elif kind=="bloom":blossom(c,p,q,d,u,height,ground)
	elif kind=="blink":veil(c,p,q,d,u,ground)
	elif not ground:
		match kind:
			"club":club(c,p,mid,d,u,tier)
			"lance":lance(c,p,mid,d,u,tier>0)
			"arrow","seed":missile(c,p,mid,d,u,tier,kind=="seed")
			"feather","bud":leaves(c,mid,d,u,kind=="bud")
			"pinions":WindFeather.burst(self,c,mid,d,u)
			"knife":knife(c,mid,d,u,tier>0)
			"tusk":tusk(c,mid,d,u,tier>0)

# Snowball mouse. Amber notches are the actual number of nearby packmates.
func club(c,p,q,d,u,tier):
	var a=1.-smoothstep(.1,.83,u)
	var pop=1.-smoothstep(.04,.54,u)
	var angle=.52*PI if d>0 else .48*PI
	var s=1.+tier*.054
	var pivot=q-Vector2(d*16,16)
	sweep(c,pivot,Vector2(23,22)*s,angle-d*(1.7+u*2.1),d*1.94,6.*a,Color(HONEY,a*.86))
	sweep(c,pivot,Vector2(24,23)*s,angle-d*(1.7+u*2.1),d*1.94,4.*a,Color(AMBER,a))
	sweep(c,pivot,Vector2(26,25)*s,angle-d*(1.7+u*2.1),d*1.94,1.7*a,Color(GOLD,a))
	if tier>0 and not crowded:spark_fan(c,q,19.*s,d,u)
	glint(c,q,(13.+8.*pop)*s,GOLD,pop,.56+u)
	if tier>0:shine(q,AMBER,pop*.36)
	if crowded:return
	for i in 5:
		var v=Vector2.from_angle(i*1.257)*Vector2(d,1)
		var tip=q+v*(9.+23.*(1.-pow(1.-u,3.)))+Vector2(0,17.*u*u)
		trail(c,tip,tip-v*13.*a,2.1*a,Color(AMBER,a))
	for i in tier:
		var f=u-i*.036
		if f<=0.:continue
		var up=p+Vector2(d*(-24.+8.*i),-6.-23.*f)
		var col=Color(GOLD if i<3 else AMBER,sin(f*PI))
		c.draw_polyline([up+Vector2(-3,2),up-Vector2(0,2),up+Vector2(3,2)],col,1.8,true)

# A refracting, bifurcated ice lance. Large targets break a second group of crystals.
func lance(c,p,q,d,u,breaker):
	var root=p+Vector2(d*(88. if breaker else 82.),-34.+6.*smoothstep(0.,.25,u))
	var v=(q-root).normalized()
	if v==Vector2.ZERO:v=Vector2(d,0.)
	var n=v.orthogonal()
	var a=1.-smoothstep(.08,.74,u)
	var hop=1.-pow(1.-u,4.)
	var tip=q+v*((43. if breaker else 23.)*hop)
	var h=1.33 if breaker else 1.
	var tail=root.lerp(q,hop*.18)-v*29.
	glint(c,root,16.,ICE,a,.2+u)
	halo(c,q,Vector2(61,46)*h,Color(BLUE,a*.78))
	if not crowded:
		var whorl=tail.lerp(tip,.21+hop*.53)
		for i in 2:
			var angle=i*PI+u*6.
			sweep(c,whorl,Vector2(8.,22.)*h,angle,2.68,2.4*a,Color(BLUE,a),v.angle()+.31*d)
			sweep(c,whorl,Vector2(9.,23.)*h,angle,2.46,1.33*a,Color(ICE,a),v.angle()+.31*d)
	trail(c,tip,tail,h*14.*a,Color(BLUE,a))
	trail(c,tip,tail,h*8.*a,Color(ICE,a))
	trail(c,tip,tail,h*3.*a,Color(PEARL,a))
	shard(c,tip,20.*v*a,7.*h*a,BLUE,ICE,a)
	if breaker and not crowded:
		for signum in [-1.,1.]:
			var offset=n*signum
			var b=q+v*23.*hop+offset*27.*hop
			trail(c,b,tail,5.*a,Color(BLUE,a))
			trail(c,b,tail,2.5*a,Color(ICE,a))
			shard(c,b,(v+offset*.58)*16.,4.*a,BLUE,ICE,a)
	glint(c,q,h*26.,ICE,1.-smoothstep(.08,.47,u),.34)
	shine(q,ICE,.54*a)
	if crowded:return
	for i in (11 if breaker else 6):
		var dir=Vector2.from_angle(i*2.4)
		var r=dir*(24.+noise(i+1)*25.)*h
		var b=q+r*hop+Vector2(0,39.*u*u-15.*u)
		var f=1.-smoothstep(.2,1.-i*.021,u)
		shard(c,b,dir.rotated(u*1.9)*(4.+7.*noise(i)),3.6*f,BLUE,ICE,f)

# The rabbit's three releases use the shot delay supplied by the combat clock.
# Height changes without changing the landing point or flight duration.
func missile(c,p,q,d,u,tier,seed):
	var bow=p+Vector2(d*(46. if seed else 29.),-55. if seed else -38.)
	var peak=[47.,55.,112.,16.][tier] if not seed else 28.
	peak*=clampf(bow.distance_to(q)/142.,.19,1.)
	if not seed and (not crowded or tier>0):
		feathers.ribbon(c,bow,q,peak,u,tier)
	var tip=bow.lerp(q,u)-Vector2(0.,peak*sin(PI*u))
	var flight=q-bow-Vector2(0.,peak*PI*cos(u*PI))
	var v=flight.normalized() if flight.length_squared()>.1 else Vector2(d,0)
	var n=v.orthogonal()
	var outer=JADE if seed or tier!=2 else HONEY
	var inner=GOLD if tier==2 or seed else MINT
	var flash=1.-smoothstep(.03,.39,u)
	glint(c,bow,17.,inner,flash,u*6.)
	if not seed and tier>0 and not crowded and flash>.02:
		var launch=1.-flash
		sweep(c,bow+Vector2(d*16.*launch,0.),Vector2(6.,16.)*(.55+launch),.25,PI*1.89,1.9*flash,Color(inner,flash),v.angle())
	missile_art(c,tip,v,n,tier,seed,u,inner,outer)
	if not crowded and (tier or seed):
		for i in 4:
			var f=maxf(0.,u-.064*i-.045)
			var at=bow.lerp(q,f)-Vector2(0.,peak*sin(PI*f))
			at+=n*(4.+i)*sin(i*1.43+u*7.)
			star(c,at,4.-i*.43,PEARL,u*TAU+i)
		shine(tip,inner,.25)

func missile_art(c,tip,v,n,tier,seed,u,inner,outer):
	halo(c,tip,Vector2.ONE*(26. if seed else 18.),Color(inner,.81))
	var tail=tip-v*(77. if seed else 34.)
	trail(c,tip,tail,6.6,Color(outer,.73))
	trail(c,tip,tail,3.3,inner)
	if seed:
		for i in 3:
			var off=Vector2.from_angle(u*9.+i*TAU/3.)
			shard(c,tip+off*5.,off*6.,2.7,JADE,MINT,1.)
		c.draw_circle(tip,4.6,GOLD,true,-1.,true)
		c.draw_circle(tip-v*1.4,3.2,PEARL,true,-1.,true)
	else:
		c.draw_line(tip,tip-v*32.,Color("613f28"),3.,true)
		c.draw_line(tip,tip-v*31.,GOLD,1.33,true)
		for side in [-1.,1.]:
			var edge=n*side
			trail(c,tip-v*30.+edge*5.,tip-v*15.,2.6,outer)
			trail(c,tip-v*30.+edge*4.,tip-v*18.,1.49,inner)
		shard(c,tip,9.*v,4.3,outer,inner,1.)
		if tier>0:
			trail(c,tip,tail,1.1,PEARL)
			glint(c,tip,9.,inner,.8,u*4.)

func leaves(c,p,d,u,seed):
	var a=1.-smoothstep(.06,.63,u)
	var gold=GOLD if seed else MINT
	glint(c,p,22.,gold,a,.12)
	halo(c,p,Vector2.ONE*33.,Color(JADE,.48*a))
	if crowded:return
	for i in 6:
		var v=Vector2.from_angle(i*2.4)*Vector2(d,1.)
		var q=p+v*(19.+21.*noise(i+4))*(1.-pow(1.-u,3.))
		q.y+=31.*u*u-22.*u
		var life=1.-smoothstep(.18,1.,u)
		var tip=v.rotated(u*3.2)*(6.+4.*noise(i+8))
		shard(c,q,tip,(3.1 if seed else 1.95)*life,JADE,gold,life)

# Violet afterimages sink into an aperture. The second blade crosses the first
# a few frames later; a single eye flickers open on a successful ambush.
func veil(c,p,q,d,u,ground):
	var a=1.-smoothstep(.11,.92,u)
	if ground:
		for center in [p,q]:
			halo(c,center,Vector2(74,21),Color(INK,a))
			halo(c,center,Vector2(49,14),Color(VIOLET,a*.94))
			for i in 3:
				sweep(c,center,Vector2(21.+u*29.,9.+u*3.),u*6.+2.1*i,1.67,1.5*a,Color(PINK,a))
		var coat=Catalog.SETS[7].battle
		var spec=Poses.COMPANY[7]
		var scale_ratio=75./(600.*spec.scale)
		for i in 3:
			var center=p.lerp(q,.09+i*.3+.12*u)
			halo(c,center-Vector2(0.,32.),Vector2(56.,51.),Color(VIOLET,.63*a))
			c.draw_set_transform(center,0.,Vector2(d,1.))
			var index=Poses.SPECIAL+2+i*4
			var src=Rect2(Vector2i(index%Poses.COLS,floori(float(index)/Poses.COLS))*spec.cell,spec.cell)
			var ghost=Rect2(-spec.origin*scale_ratio,Vector2(spec.cell)*scale_ratio)
			c.draw_texture_rect_region(coat,Rect2(ghost.position+Vector2(4.,-2.),ghost.size),src,Color(.92,.27,1.,.71*a))
			c.draw_texture_rect_region(coat,ghost,src,Color(.16,.018,.32,.86*a))
			c.draw_set_transform(Vector2.ZERO)
			var ribbon=center-Vector2(0,21)
			sweep(c,ribbon,Vector2(63.,16.),1.16-u*3.,2.81,5.*a,Color(INK,a),-.22*d)
			sweep(c,ribbon,Vector2(63.,20.),1.16-u*3.,2.6,2.*a,Color(PINK,.83*a),-.22*d)
		return
	var span=q-p
	var v=span.normalized()
	for i in 6:
		var height=12.+noise(i+6.)*48.
		var finish=q-Vector2(v.x*noise(i)*62.,height)
		var from=finish-span*(.47+.5*noise(i+4))
		trail(c,finish,from,5.*a,Color(INK,a*.86))
		trail(c,finish,from,2.3*a,Color(VIOLET,a))
		trail(c,finish,from,1.1*a,Color(PINK,.92*a))
	for i in 13:
		var q0=p.lerp(q,noise(i+1.))
		var dir=Vector2(d*.66,-1.).rotated(.64*(noise(i+8.)-.5))
		var f=fposmod(i*.615+u*.71,1.)
		q0+=dir*(12.+65.*f)
		shard(c,q0,dir*9.*a,3.6*a,INK,VIOLET,a*sin(PI*f))
	var tip=q+Vector2(11.*d,-45.)
	shine(tip,PINK,a*.56)
	glint(c,tip,23.,PINK,1.-smoothstep(.05,.41,u),u)
	trail(c,tip,tip-Vector2(67.*d,0.),2.*a,Color(PINK,a))

func knife(c,q,d,u,first):
	var a=1.-smoothstep(.05,.76,u)
	var gain=1. if first else .77
	halo(c,q,Vector2.ONE*(45.*gain),Color(INK,.6*a))
	shine(q,PINK,a*.42)
	for j in (2 if first else 1):
		var f=(u-.14*j)*1.33
		if f<0. or f>=1.:continue
		var opacity=1.-smoothstep(.31,1.,f)
		var tilt=(.77 if j==0 else -.86)*d
		var center=q-Vector2(0.,30.*gain).rotated(tilt)
		var start=PI*.5-d*(.67+2.06*f)
		for i in 4:
			var col=[INK,VIOLET,PINK,PEARL][i]
			var r=gain*Vector2(68.,29.+i*1.23)
			sweep(c,center,r,start,1.91*d,[10.,7.,4.,1.63][i]*gain*opacity,Color(col,opacity),tilt)
	glint(c,q,21.,PINK,1.-smoothstep(.08,.48,u),u*5.)
	if first and not crowded:
		var open=sin(PI*smoothstep(.14,.93,u))
		if open>.02:
			var eye=q-Vector2(0.,u*28.)
			halo(c,eye,Vector2(34.,19.),Color(VIOLET,.86*open))
			c.draw_set_transform(eye,-.22*d)
			c.draw_colored_polygon([Vector2(-19,0),Vector2(-5,-8.*open),Vector2(5,-8.*open),Vector2(19,0),Vector2(5,8.*open),Vector2(-5,8.*open)],Color(INK,open))
			c.draw_polygon([Vector2(-14,0),Vector2(0,-6.*open),Vector2(14,0),Vector2(0,6.*open)],[Color(VIOLET,open),Color(PINK,open),Color(VIOLET,open),Color(PEARL,open)])
			c.draw_line(Vector2(0,-6.*open),Vector2(0,6.*open),Color(INK,open),3.,true)
			c.draw_circle(Vector2(2.,-1.8*open),1.7,Color(PEARL,open),true,-1.,true)
			c.draw_set_transform(Vector2.ZERO)
			sweep(c,eye,Vector2(21.,9.*open),PI+.14,2.86,1.7*open,Color(PINK,open),-.22*d)
		for i in 8:
			var v=Vector2.from_angle(i*2.4)
			var at=q+v*(36.+20.*noise(i))*(1.-pow(1.-u,3.))
			trail(c,at,at-v*18.,2.*a,Color(PINK,a))

# The staff releases a strand of light that grows into a lily on each ally.
func blossom(c,p,q,d,u,height,ground):
	var a=1.-smoothstep(.41,1.,u)
	var radius=clampf(height*.54,32.,53.)
	var base=q-Vector2(0,3.)
	if ground:
		halo(c,base,Vector2(1.64,.5)*radius,Color(JADE,.84*a))
		halo(c,base,Vector2(1.28,.38)*radius,Color(MINT,.9*a))
		for i in (2 if crowded else 4):
			var turn=u*3.+i*PI*.5
			sweep(c,base,Vector2(radius,14.),turn,1.29,2.*a,Color(GOLD,a))
			sweep(c,base,Vector2(radius*.83,11.),turn,1.25,1.6*a,Color(PEARL,a))
		return
	var tip=p+Vector2(39.*d,-74.)
	var center=q-Vector2(0.,height*.57+u*19.)
	if u<.31 and not crowded:
		var f=u/.31
		var b=tip
		var last=tip
		for i in range(1,13):
			var step=minf(f,i/12.)
			b=tip.lerp(center,step)-Vector2(0,62.*sin(step*PI))
			var fade=(1.-f)*step
			c.draw_line(last,b,Color(JADE,fade),6.,true)
			c.draw_line(last,b,Color(PEARL,fade*2.),2.5,true)
			last=b
			if step>=f:break
		glint(c,b,14.,GOLD,1.-f*.4,u*9.)
	var bud=smoothstep(.0,.31,u)*a
	halo(c,base-Vector2(0.,height*.4),Vector2(53.,height),Color(MINT,.39*a))
	shine(center,MINT,.42*a)
	for i in (1 if crowded else 3):
		var f=fposmod(u*1.3+.31*i,1.)
		var p0=q-Vector2(0.,height*f*.84)
		var turn=i*2.09+u*5.
		sweep(c,p0,Vector2(radius*(.85+f*.22),11.),turn,2.38,2.2*a,Color(JADE,sin(f*PI)*a),-.16*d)
		sweep(c,p0,Vector2(radius*(.85+f*.22),12.),turn,2.18,1.3*a,Color(PEARL,sin(f*PI)*a),-.16*d)
	if bud>.025:
		var lily=center-Vector2(0.,height*.44+9.+u*23.)
		halo(c,lily,Vector2.ONE*37.,Color(JADE,bud*.97))
		for i in 6:
			c.draw_set_transform(lily,i*TAU/6.+u*.84,Vector2.ONE*bud*.82)
			c.draw_polygon([Vector2(0,0),Vector2(-5,-9),Vector2(-4,-15),Vector2(1,-20),Vector2(5,-15),Vector2(5,-9)],
				[Color(MINT,bud),Color(MINT,bud),Color(PEARL,bud),Color(GOLD,bud),Color(PEARL,bud),Color(PEARL,bud)])
			c.draw_line(Vector2(0,0),Vector2(1,-16),Color(PEARL,bud),1.2,true)
		c.draw_set_transform(Vector2.ZERO)
		c.draw_circle(lily,5.6*bud,Color(AMBER,bud),true,-1.,true)
		c.draw_circle(lily,4.6*bud,Color(GOLD,bud),true,-1.,true)
		star(c,lily,6.9*bud,Color(PEARL,bud),u)
	if crowded:return
	for i in 10:
		var f=fposmod(u+i*.617,1.)
		var pos=q+Vector2((.68+.55*noise(i))*(radius if i%2 else -radius)+sin(i*.7+f*4.)*7.,-height*1.4*f)
		var level=sin(PI*f)*a
		if i%3:
			star(c,pos,6.2*level,Color(GOLD if i%2 else PEARL,level),i)
		else:
			c.draw_line(pos-Vector2(4.,0.),pos+Vector2(4.,0.),Color(MINT,level),3.,true)
			c.draw_line(pos-Vector2(0.,4.),pos+Vector2(0.,4.),Color(MINT,level),3.,true)

func tusk(c,p,d,u,siege):
	var a=1.-smoothstep(.13,.86,u)
	var center=p-Vector2(24.*d,11.)
	shine(p,ICE,a*.47)
	for i in 2:
		var turn=PI*.5-d*(u*1.77+.78)
		var r=Vector2(52.,41.)*(1.-i*.31)
		sweep(c,center,r,turn,1.26*d,7.*a,Color(BLUE,a))
		sweep(c,center,r+Vector2.ONE*2.,turn,1.26*d,4.3*a,Color(ICE,a))
		sweep(c,center,r+Vector2.ONE*4.,turn,1.26*d,1.9*a,Color(PEARL,a))
	spark_fan(c,p,36. if siege else 22.,d,u)
	glint(c,p,32. if siege else 22.,GOLD,a,.51)
	for i in (9 if siege else 5):
		var v=Vector2(d*noise(i),-noise(i*3.))
		var q=p+v*67.*(1.-pow(1.-u,3.))+Vector2(0.,61.*u*u)
		shard(c,q,v.rotated(u*2.)*8.,3.7*a,HONEY,GOLD,a)

# Ice teeth grow outwards between the existing earth fractures, then splinter.
func glacier(c,q,u,ground):
	if not ground:
		var flash=1.-smoothstep(.06,.42,u)
		halo(c,q,Vector2(149.,37.),Color(AMBER,.93*flash))
		shine(q,GOLD,flash*.94)
		spark_fan(c,q-Vector2(0.,14.),69.,1,u)
		glint(c,q-Vector2(0.,14.),41.*flash,GOLD,flash,.78)
	for i in 9:
		var v=Vector2.from_angle(i*TAU/9.+.14)
		if (v.y<0.)!=ground:continue
		var f=clampf((u-.047-.13*noise(i))*1.42,0.,1.)
		if f<=0. or f>=1.:continue
		var a=1.-smoothstep(.45,1.,f)
		var rise=smoothstep(0.,.26,f)*a
		var base=q+v*Vector2(114.,64.)*(.82+noise(i+3.)*.3)
		var spike=Vector2(v.x*.48,-1.)*(19.+noise(i+2.)*48.)*rise
		var half=Vector2((10.+noise(i+4)*6.)*rise,0.)
		if half.x<.41:continue
		halo(c,base,Vector2(29.,23.),Color(BLUE,a*.78))
		c.draw_set_transform(base)
		var l=spike*.58-half*.88
		var r=spike*(.39+noise(i+5)*.26)+half*.84
		var ridge=spike*.73-half*.21
		var low=Vector2(half.x*.13,2.*rise)
		var blue=Color(BLUE,a*.9)
		var light=Color(ICE,a*.97)
		var white=Color(PEARL,a)
		var deep=Color("293f9e",a*.84)
		c.draw_polygon([-half,l,ridge,low],[blue,white,light,light])
		c.draw_polygon([low,ridge,r,half],[blue,light,blue,deep])
		c.draw_polygon([l,spike,ridge],[light,white,white])
		c.draw_polygon([ridge,spike,r],[light,white,blue])
		c.draw_polyline([-half,l,spike],white,1.7*rise,true)
		c.draw_polyline([ridge,low,half],Color(ICE,.92*a),1.3*rise,true)
		c.draw_line(r,ridge,light,1.3*rise,true)
		c.draw_set_transform(Vector2.ZERO)
		if not crowded:
			shard(c,base+half*.92+spike*.09,spike*.42+half*.97,6.*rise,BLUE,ICE,a)
			shard(c,base-half+spike*.1,spike*.33-half*.56,4.*rise,BLUE,ICE,a)
			star(c,base+spike,8.*rise,white,f*3.)
		if f>.3:
			var piece=base+spike+Vector2(v.x*41.*f,-22.*sin(f*PI))
			shard(c,piece,Vector2.from_angle(f*6.+i)*11.,4.*a,BLUE,ICE,a)
