extends RefCounted
# Firecracker trajectories are sampled by the field pool, including the delayed
# second jump. No new particles or timers are created for individual fireworks.
const RED=Color("f42920")
const HOT=Color("ff7922")
const GOLD=Color("ffdb53")
const TEAL=Color("5fffe2")
const WHITE=Color("fff8dc")
const INK=Color("642038")

static func paint(brush,c,kind:String,p:Vector2,q:Vector2,d:int,u:float,ground:bool,compact:bool):
	var sparse=compact or brush.crowded
	if ground:
		if kind=="bounce":
			var fall=smoothstep(.15,.92,u)
			brush.halo(c,q,Vector2(45,11),Color(RED,.68*fall))
			if not sparse:brush.sweep(c,q,Vector2(45.-21.*u,11.-6.*u),u*TAU,TAU-.06,2.,Color(GOLD,fall))
		elif kind=="fireworks":
			var wave=1.-pow(1.-u,5.)
			var a=1.-smoothstep(.21,.8,u)
			brush.halo(c,q,Vector2(142,41)*wave,Color(RED,a*.8))
			if a>.16 and wave>.03:
				# The first few frames have a sub-pixel inner ellipse. Grow the
				# stroke with the wave so its two edges cannot cross the centre.
				var thickness=minf(3.*a+.9,12.*wave)
				brush.sweep(c,q,Vector2(107,29)*wave,.1+u*3.,TAU-.05,thickness,Color(GOLD,a*a))
		return
	match kind:
		"fuse","lit_fuse":
			var big=kind=="lit_fuse"
			if sparse and not big:return
			# Track the barrel through the dip and elevation of the rig.
			var dip=smoothstep(0.,.42,u)*(1.-smoothstep(.42,.86,u))
			var aim=smoothstep(.26,.92,u)
			var muzzle=p+Vector2(d*(46.+(6. if big else 8.)*aim-2.*dip),-39.+(11. if big else 7.)*dip-(15. if big else 11.)*aim)
			var a=smoothstep(.28,.91,u)
			brush.glint(c,muzzle,(19. if big else 10.)*a,GOLD,a,u*4.)
			if big and not sparse:
				for i in 5:
					var ray=Vector2.from_angle(i*TAU*.2-u*2.6)
					brush.trail(c,muzzle+ray*(28.-24.*a),muzzle+ray*(42.-28.*a),1.6,Color(HOT,a))
		"shell","festival","bounce":
			var jump=kind=="bounce"
			var big=kind!="shell"
			if not jump:p+=Vector2(52.*d,-54.) if big else Vector2(54.*d,-50.)
			var lift=84. if jump else clampf(absf(q.x-p.x)*(.26 if big else .17),27.,109.)
			var tip=arc(p,q,u,lift)
			var v=(q-p+Vector2(0.,lift*(8.*u-4.))).normalized()
			var radius=10. if big else 7.
			if u<.32:
				var a=1.-smoothstep(.02,.32,u)
				brush.glint(c,p,28.*a,HOT,a,.6+u)
				if not sparse:brush.shine(p,HOT,a*.83)
			if big and not sparse:
				var last=tip
				for i in 7:
					var trail_t=maxf(0.,u-.042*(i+1))
					var edge=arc(p,q,trail_t,lift)
					var f=1.-i*.13
					c.draw_line(last,edge,Color(RED,f*.8),7.*f,true)
					c.draw_line(last,edge,Color(GOLD,f),3.*f,true)
					last=edge
					if trail_t<=0.:break
			for i in (2 if sparse else 5):
				var t=maxf(0.,u-.044*(i+1))
				var f=1.-.17*i
				var where=arc(p,q,t,lift)
				brush.trail(c,tip,where,radius*.8*f,Color(RED,f*.82))
				brush.trail(c,tip,where,radius*.42*f,Color(GOLD,f))
				if big and not sparse:
					where+=v.orthogonal()*sin(i*2.1+u*14.)*(4.+i*2.)
					brush.star(c,where,5.*f,TEAL if i%2 else GOLD,u*PI+i,.29)
			brush.halo(c,tip,Vector2(34,32) if big else Vector2(21,20),Color(HOT,.94))
			c.draw_circle(tip,radius,INK,true,-1.,true)
			c.draw_circle(tip,radius*.82,RED,true,-1.,true)
			c.draw_circle(tip+v*radius*.22,radius*.63,HOT,true,-1.,true)
			brush.star(c,tip,radius*.93,WHITE,u*TAU*d,.45)
		"pop":
			var a=1.-smoothstep(.10,.94,u)
			brush.glint(c,q,30.*a,GOLD,a,.25+u)
			if not sparse:
				brush.shine(q,HOT,a*.62)
				for i in 7:
					var ray=Vector2.from_angle(i*TAU/7.+.32)*Vector2(d,1.)
					brush.shard(c,q+ray*(6.+u*(22.+13.*brush.noise(i)))+Vector2(0.,19.*u*u),ray*10.*a,2.7*a,RED,GOLD,a)
		"fireworks":
			flower(brush,c,q,d,u,sparse)

static func arc(p:Vector2,q:Vector2,u:float,lift:float)->Vector2:
	return p.lerp(q,u)-Vector2(0.,4.*lift*u*(1.-u))

static func flower(b,c,p:Vector2,d:int,u:float,sparse:bool):
	var a=1.-smoothstep(.19,.97,u)
	var flash=1.-smoothstep(.04,.40,u)
	var center=p-Vector2(0.,27.+49.*smoothstep(.0,.24,u))
	if flash>.005:
		b.shine(center,HOT,flash*1.15)
		b.halo(c,center,Vector2(105,89),Color(RED,.74*flash))
		b.glint(c,center,63.*flash,GOLD,flash,u*3.)
		b.halo(c,center,Vector2(102.,10.),Color(WHITE,flash))
	# A red-and-gold chrysanthemum with a second crown of turquoise sparks.
	var n=8 if sparse else 16
	for i in n:
		var ray=Vector2.from_angle(i*TAU/n+.22)*Vector2(d,.81)
		var t=clampf((u-.08*b.noise(i*5+3))*1.11,0.,1.)
		if t<=0. or t>=1.:continue
		var r=93. if i%2==0 else 67.+11.*b.noise(i+5)
		var head=center+ray*r*(1.-pow(1.-t,3.))+Vector2(0.,62.*t*t)
		var v=maxf(0.,t-.19)
		var tail=center+ray*r*(1.-pow(1.-v,3.))+Vector2(0.,62.*v*v)
		var col=GOLD if i%2==0 else TEAL
		b.trail(c,head,tail,4.7*a,Color(RED if i%2==0 else INK,a*.86))
		b.trail(c,head,tail,2.8*a,Color(col,a))
		b.star(c,head,(7.+3.*sin(i*6.1+u*24.))*a,Color(col,a),i+u*d,.42)
		if not sparse:
			if t<.67:
				var streak=center.lerp(tail,.47)+Vector2(0.,-10.*t)
				b.trail(c,tail,streak,1.8*a,Color(col,.60*(1.-smoothstep(.22,.67,t))))
			b.halo(c,head,Vector2(15.,15.),Color(col,.74*a))
			c.draw_circle(head,1.9*a,Color(WHITE,a))
		else:c.draw_circle(head,2.9*a,Color(col,a),true,-1.,true)
	if sparse or u<=.17:return
	var bloom=smoothstep(.17,.57,u)
	for i in 6:
		var ray=Vector2.from_angle(i*TAU/6.+.2+bloom*.23)
		var head=center+ray*(7.+37.*bloom)+Vector2(0.,34.*u*u)
		b.shard(c,head,ray*15.*a,5.4*a,RED,GOLD,a)
		b.glint(c,head,6.*a,WHITE,a,i+u)
