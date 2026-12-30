extends RefCounted
# The lantern, its summons and the blast use a single painted atlas. The
# underlying terrain, sparks and streamers use shared pooled shader layers.
const Poses=preload("res://scripts/poses.gd")
const SWING=preload("res://art/characters/15_萤灯灵猫/动画/attack_socket.tres")
const CALL=preload("res://art/characters/15_萤灯灵猫/动画/special_socket.tres")
const ATLAS=preload("res://art/characters/15_萤灯灵猫/幽晶.png")
const SEAL=Rect2(3,0,618,613)
const FIRE=Rect2(623,142,631,398)
const SHATTER=Rect2(0,621,607,633)
const CYAN=Color("38ebff")
const DEEP=Color("3963da")
const GOLD=Color("ffcc58")
const PEARL=Color("dffff7")

static func stamp(c,area:Rect2,at:Vector2,size:Vector2,angle:float,opacity:float):
	if opacity<.01 or size.x<.5:return
	c.draw_set_transform(at,angle)
	c.draw_texture_rect_region(ATLAS,Rect2(-size*.5,size),area,Color(Color.WHITE,opacity))
	c.draw_set_transform(Vector2.ZERO)

static func paint(b,c,kind:String,p:Vector2,q:Vector2,d:int,u:float,ground:bool,compact:bool,height:=80.,caster=null):
	if u<0. or u>=1.:return
	var simple=compact or b.crowded
	var vfx=b.vfx
	if ground:
		match kind:
			"summon_cast":
				# The ears on the circular gate stay upright on the foreshortened floor.
				var a=smoothstep(0.,.16,u)*(1.-smoothstep(.61,1.,u))
				var size=.36+.64*smoothstep(0.,.36,u)-.22*smoothstep(.63,1.,u)
				b.halo(c,q,Vector2(77.,28.)*size,Color(DEEP,a*.9))
				stamp(c,SEAL,q,Vector2(104.,34.)*size,0.,a)
				if not simple:
					vfx.quad(vfx.item_for(c,false,"quake",4,0.,-1),q,78.,27.,CYAN,u)
			"summon_pop":
				vfx.quad(vfx.item_for(c,false,"quake",3,0.,-1),q,96.,33.,CYAN,u)
				if not simple:
					vfx.quad(vfx.item_for(c,false,"burst",3,-1.,-2),q-Vector2(0.,12.),80.,42.,DEEP,u)
		return
	match kind:
		"ember_wind":
			var a=smoothstep(0.,.8,u)
			var tip=p+Poses.socket(SWING,u*.5,d,height)
			if not simple and u>.6:
				var trail=PackedVector2Array()
				for i in range(5,-1,-1):
					trail.append(p+Poses.socket(SWING,u*.5-i/30.,d,height))
				vfx.ribbon(vfx.item_for(c,true,"beam",1,1.,-1),trail,4.,CYAN,u*.7)
			b.halo(c,tip,Vector2.ONE*(8.+17.*a),Color(CYAN,a))
			b.fx_glint(c,true,tip,14.,GOLD,1.-a*.76,u*1.9)
		"ember":
			# The orb starts in the forward-moving lantern and reaches the recorded contact.
			var start=p+Poses.socket(SWING,.5,d,height)
			var rise=clampf(start.distance_to(q)*.19,9.,54.)
			var point=start.lerp(q,u)-Vector2(0.,rise*sin(PI*u))
			var axis=(q-start-Vector2(0.,rise*PI*cos(PI*u))).normalized()
			if axis.is_zero_approx():axis=Vector2(d,0.)
			if not simple:
				var curve=PackedVector2Array()
				for i in 9:
					var t=maxf(0.,u-(8-i)*.038)
					curve.append(start.lerp(q,t)-Vector2(0.,rise*sin(PI*t)))
				vfx.ribbon(vfx.item_for(c,true,"beam",2,1.,-1),curve,7.,CYAN,u)
				b.shine(point,CYAN,.36)
			var sz=.48+.52*smoothstep(0.,.22,u)
			b.halo(c,point,Vector2.ONE*21.,Color(CYAN,.76))
			stamp(c,FIRE,point-axis*17.*sz,Vector2(49.,28.)*sz,axis.angle(),1.)
		"ember_hit","wisp_hit":
			var claw=kind=="wisp_hit"
			var a=1.-smoothstep(.18,.84,u)
			if claw:
				vfx.quad(vfx.item_for(c,true,"slash",1,1.,1),q,35.,29.,CYAN,u,0.,d)
			else:
				stamp(c,SHATTER,q,Vector2.ONE*(18.+33.*smoothstep(0.,.64,u)),.37*d,a)
			b.fx_glint(c,true,q,17.,GOLD,u,.73)
			if not simple:b.shine(q,CYAN,.51*a)
		"summon_cast":
			var lamp=p+Poses.socket(CALL,u,d,height)
			if caster:
				var frame=caster.last_pose
				if frame>=Poses.ATTACK and frame<Poses.HURT:
					lamp=caster.position+Poses.socket(SWING,(frame-Poses.ATTACK+.5)/SWING.point_count,d,height)
				else:
					lamp=caster.position+Poses.socket(CALL,u,d,height)
			var t=smoothstep(.0,.51,u)
			var gate=q-Vector2(0.,19.)
			if not simple and u<.66:
				var arc=PackedVector2Array()
				for i in 11:
					var f=maxf(0.,t-(10-i)*.065)
					arc.append(lamp.lerp(gate,f)-Vector2(0.,sin(PI*f)*36.))
				vfx.ribbon(vfx.item_for(c,true,"beam",1,1.,1),arc,8.,CYAN,u/.66)
				b.fx_glint(c,true,arc[-1],11.,GOLD,u/.66,-u*PI)
			if u>.12:
				var phase=(u-.12)/.88
				vfx.quad(vfx.item_for(c,true,"spire",2,1.,2),gate,46.,45.,CYAN,phase,0.,d)
				if not simple:
					b.shine(gate,CYAN,.72*sin(phase*PI))
					for i in 6:
						var theta=u*5.*d+i*TAU/6.
						var s=Vector2(cos(theta)*35.,sin(theta)*12.-phase*42.)
						b.fx_glint(c,true,q+s,5.,GOLD if i%2 else CYAN,phase,u*3.)
		"summon_pop":
			var at=q-Vector2(0.,24.)
			var a=1.-smoothstep(.28,.85,u)
			var r=1.-pow(1.-minf(u*2.3,1.),3.)
			stamp(c,SHATTER,at,Vector2(100.,89.)*(.24+.76*r),u*.29*d,a)
			b.fx_glint(c,true,at,29.,PEARL,u,.54+d*u)
			if not simple:
				b.shine(at,CYAN,.9*a)
				for i in 10:
					var v=Vector2.from_angle(i*2.4+.52)*Vector2(d,.64)
					var pos=at+v*(.2+.8*r)*(52.+b.noise(i)*27.)+Vector2(0.,32.*u*u-22.*u)
					b.fx_shard(c,true,pos,v.rotated(3.*u)*(6.+i%4),3.5,GOLD if i%3==1 else CYAN,u)
		"wisp_mist":
			var at=q-Vector2(0.,20.+u*18.)
			vfx.quad(vfx.item_for(c,true,"burst",3,1.,1),at,32.,24.,DEEP,u,0.,d)
			if not simple:
				for i in 3:
					b.fx_glint(c,true,at+Vector2(13.*sin(2.*i+u*6.),-8.*i*u),6.,CYAN,u,i+2.*u)
