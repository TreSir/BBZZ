extends RefCounted
# All shapes are sampled at the supplied combat phase. No emitters or clocks
# stay behind when a channel is interrupted or returned to the field pool.
const DEEP=Color("07475b")
const JADE=Color("00bf9f")
const ICE=Color("7affe0")
const GOLD=Color("ffcb53")
const PEARL=Color("fffdda")

static func paint(brush,c,kind:String,p:Vector2,q:Vector2,d:int,u:float,ground:bool,compact:bool):
	if u<0. or u>=1.:return
	if ground:
		if kind=="resonate":
			ripples(brush,c,p,u,compact)
			if u>.35:ripples(brush,c,q,(u-.35)/.65,compact)
		return
	match kind:
		"beat","echo":projectile(brush,c,p,q,d,u,compact,kind=="echo")
		"beat_hit","echo_hit":burst(brush,c,q,d,u,compact,kind=="echo_hit")
		"resonate":relay(brush,c,p+Vector2(d*24.,-38.),q-Vector2(0.,40.),u,compact)

static func ripples(brush,c,p,u,compact):
	var alpha=1.-smoothstep(.12,1.,u)
	var radius=22.+47.*(1.-pow(1.-u,3.))
	brush.halo(c,p,Vector2(radius*1.19,radius*.38),Color(JADE,alpha*.82))
	c.draw_set_transform(p,0.,Vector2(1.,.29))
	c.draw_arc(Vector2.ZERO,radius,.0,TAU,27,Color(DEEP,.54*alpha),5.)
	c.draw_arc(Vector2.ZERO,radius,.0,TAU,27,Color(ICE,alpha),3.6,true)
	if not compact:
		for i in 3:
			var theta=i*TAU/3.+u*1.42
			c.draw_arc(Vector2.ZERO,radius*.78,theta,theta+1.56,8,Color(GOLD,alpha),3.)
	c.draw_set_transform(Vector2.ZERO)

# A sound front blooms out of the drum, then circles narrow as they approach
# the target. An ally's borrowed strike leaves a paired, converging wake.
static func projectile(brush,c,p,q,d,u,compact,echo):
	var start=p+Vector2(d*(6. if echo else 25.),-42. if echo else -37.)
	var t=pow(u,1.33) if echo else u
	var curve=sin(PI*t)*(21. if echo else 9.)
	var tip=start.lerp(q,t)-Vector2(0.,curve)
	var axis=(q-start).normalized()
	if axis==Vector2.ZERO:axis=Vector2(d,0.)
	var size=1.32 if echo else 1.
	brush.halo(c,tip,Vector2(27,24)*size,Color(JADE,.78))
	for j in (1 if compact else 3):
		var at=tip-axis*(j*8.)
		var r=(14.-j*2.5)*size
		var a=.96-j*.21
		var color=GOLD if j==1 else ICE
		c.draw_set_transform(at,axis.angle(),Vector2(.55,1.))
		c.draw_arc(Vector2.ZERO,r,-1.41,1.41,10,Color(DEEP,a),5.)
		c.draw_arc(Vector2.ZERO,r,-1.41,1.41,10,Color(color,a),3.1,true)
		c.draw_set_transform(Vector2.ZERO)
		if echo and not compact and j<2:
			var offset=axis.orthogonal()*(1.-u)*(12. if j==0 else -12.)
			brush.trail(c,tip+offset,tip-axis*52.+offset*1.9,3.1,Color(ICE,.85))
	brush.glint(c,tip,9.*size,GOLD,1.,u*TAU)
	if not compact:brush.shine(tip,ICE,.24)

# Match the three-lobed lotus on the painted headband and drum shell.
static func lotus(c,base:Vector2,size:float,spread:float,alpha:float):
	if size<.5 or alpha<.02:return
	var leaf=PackedVector2Array([Vector2(0,0),Vector2(-.23,-.23),Vector2(-.25,-.55),Vector2(0,-1.),Vector2(.25,-.55),Vector2(.23,-.23)])
	var rim=leaf.duplicate()
	rim.append(Vector2.ZERO)
	var colors=PackedColorArray([Color(DEEP,alpha),Color(JADE,alpha),Color(ICE,alpha),Color(PEARL,alpha),Color(ICE,alpha),Color(JADE,alpha)])
	for i in [-1,1,0]:
		var h=size*(.79 if i!=0 else 1.)
		c.draw_set_transform(base,i*spread,Vector2.ONE*h)
		c.draw_polygon(leaf,colors)
		c.draw_polyline(rim,Color(GOLD,alpha),1.6/h,true)
	c.draw_set_transform(Vector2.ZERO)

static func relay(brush,c,p,q,u,compact):
	var t=smoothstep(.04,.68,u)
	var height=clampf(p.distance_to(q)*.29,21.,62.)
	var f=1.-smoothstep(.61,1.,u)
	var tip=p.lerp(q,t)-Vector2(0.,sin(PI*t)*height)
	var steps=4 if compact else 9
	var last=tip
	for j in range(1,steps+1):
		var weight=1.-float(j)/steps
		var a=maxf(0.,t-.62*(1.-weight))
		var next=p.lerp(q,a)-Vector2(0.,sin(PI*a)*height)
		if last.distance_squared_to(next)>.25:
			c.draw_line(last,next,Color(JADE,f*weight),2.5+4.2*weight)
			c.draw_line(last,next,Color(PEARL,f*weight),1.3+1.4*weight)
		last=next
	brush.glint(c,tip,18.*f,GOLD,f,t*1.7)
	if compact:return
	brush.shine(tip,ICE,.57*f)
	if u>.47:lotus(c,q,22.*smoothstep(.47,.79,u),.94*t,f)
	for j in 3:
		var v=Vector2.from_angle(t*TAU+j*TAU/3.)
		brush.shard(c,tip+v*(12.+4.*sin(t*PI)),v*6.,3.,JADE,PEARL,f)

static func burst(brush,c,q,d,u,compact,echo):
	var fade=1.-smoothstep(.13,.92,u)
	var size=1.4 if echo else 1.
	var center=q+Vector2(d*8.*u,-5.*u)
	var r=(10.+17.*(1.-pow(1.-u,4.)))*size
	brush.glint(c,center,22.*fade*size,ICE,fade,.27+u)
	if compact:return
	brush.shine(center,JADE,.57*fade)
	if echo:lotus(c,center+Vector2(0.,12.-17.*u),29.+u*16.,.24+.86*smoothstep(.0,.46,u),.88*fade)
	# Three sweeping crescents recall the drummer's three-beat mark.
	for i in 3:
		var angle=i*TAU/3.+d*(u*1.45-.62)
		brush.sweep(c,center,Vector2.ONE*r,angle,1.72,2.5*fade,Color(JADE,fade))
		brush.sweep(c,center,Vector2.ONE*(r-1.5),angle+.12,1.25,1.42*fade,Color(PEARL,fade))
		var v=Vector2.from_angle(angle)
		brush.shard(c,center+v*(r+13.*u),v*(7.*fade),3.2*fade,GOLD,PEARL,fade)
		if echo:
			var ray=v.rotated(1.)
			brush.trail(c,center+ray*(r*1.67),center+ray*r,2.25*fade,Color(ICE,fade))
