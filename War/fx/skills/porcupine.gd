extends RefCounted
# The quills in the counterattack are the same painted crystal tips as the rig.
const PARTS=preload("res://art/characters/14_棘刺豪猪/动画/部件.png")
const QUILL=Rect2(710.,32.,288.,279.)
const TIP_AXIS=Vector2(-216.,-207.)
const MINT=Color("74ffb4")
const MAUVE=Color("ca73ff")
const PEARL=Color("ffebb7")

static func paint(b,c,kind:String,p:Vector2,q:Vector2,d:int,u:float,ground:bool,compact:bool):
	match kind:
		"thorns_burst":
			counter(b,c,p,d,u,ground,compact)
		"thorn_wind":
			var t=smoothstep(.0,.85,u)
			var grip=p+Vector2(d*(25.-6.*t+37.*smoothstep(.62,1.,u)),-15.-15.*t)
			b.halo(c,grip,Vector2(21.,20.),Color(MINT,t*.54))
			if not compact:b.glint(c,grip,8.*t,MAUVE,t,u*2.)
		"thorn_hit":
			var hand=p+Vector2(d*49.,-28.)
			var v=hand.direction_to(q)
			if v==Vector2.ZERO:v=Vector2(d,0.)
			var quill=b.vfx.item_for(c,true,"porcupine",1,1.)
			var reach=minf(hand.distance_to(q),54.)
			var from=q-v*reach
			b.vfx.beam(quill,from,q+v*lerpf(6.,29.,1.-pow(1.-u,3.)),7.-5.*u,Color.WHITE,u)
			b.vfx.spark(c,true,q,22. if compact else 34.,MINT,u,v.angle(),1.14,.9)
			if not compact:
				for i in [-1.,1.]:
					b.vfx.beam(quill,from.lerp(q,.72),q+v.rotated(i*.84)*(18.+u*22.),4.,Color.WHITE,u,i)
				b.shine(q,MAUVE,.4*(1.-u))
		"toxic":
			# Staggered poison beads climb the target's near shoulder.
			var bubbles=b.vfx.item_for(c,true,"porcupine",2,1.,1)
			for i in (2 if compact else 4):
				var t=fmod(u*3.5+i*.29,1.)
				var side=-1. if i%2 else 1.
				var center=q+Vector2((12.+3.*sin(t*5.+i))*side,-7.-t*22.)
				var radius=3.7+float(i%3)*.97
				b.vfx.quad(bubbles,center,radius,radius,Color.WHITE,t)

static func counter(b,c,p:Vector2,d:int,u:float,ground:bool,compact:bool):
	if ground:
		var ring=b.vfx.item_for(c,false,"porcupine",0,-1.)
		b.vfx.quad(ring,p,121.,53.,Color.WHITE,u)
	elif not compact:
		b.shine(p-Vector2(0.,28.),MAUVE,.87*(1.-smoothstep(.16,.65,u)))
	if u>.95:return
	var launch=1.-pow(1.-minf(1.,u*3.64),3.)
	var fade=1.-smoothstep(.28,.84,u)
	var front=not ground
	var shots=b.vfx.item_for(c,front,"porcupine",1,1. if front else -1.)
	var count=5 if compact else 7
	for i in count:
		# Back and front hemispheres fly on different depth planes. The roots
		# stay outside the fighter's face while the tips open into the ring.
		var a=PI*(i+.56)/count
		var depth=sin(a)*(-1. if ground else 1.)
		var v=Vector2(d*cos(a),depth*.5)
		var force=.92+.18*b.noise(11.+i)
		var length=(20.+launch*77.+u*19.)*force
		var origin=p-Vector2(0.,27.)
		var arc=(8. if front else 18.)+9.*b.noise(19.+i)
		var tip=origin+v*length-Vector2(0.,arc*sin(PI*minf(1.,u*1.35)))
		tip.y+=45.*u*u
		var at=origin.lerp(tip,.22+u*.48)
		var rot=at.angle_to_point(tip)
		var scale=(.93+depth*.22)*(1.-smoothstep(.39,.91,u)*.61)
		b.vfx.beam(shots,at,tip,6.*scale,Color(.72,.85,.9) if ground else Color.WHITE,u)
		if compact:continue
		var zoom=scale*(.024+.074*launch)
		c.draw_set_transform(tip,rot-TIP_AXIS.angle(),Vector2.ONE*zoom)
		c.draw_texture_rect_region(PARTS,Rect2(-Vector2(14.,17.),QUILL.size),QUILL,Color(1.,1.,1.,fade*.75))
		c.draw_set_transform(Vector2.ZERO)
		var mote=tip+v*8.*u
		var hue=MINT if i%2 else MAUVE
		b.glint(c,mote,8.*scale,hue,fade*.9,a+u*2.)
		if i%2==0:
			b.vfx.shard(c,front,tip+Vector2(7.*d,5.)*i*.62,14.*scale,3.2*scale,PEARL,u,rot+u*6.)
