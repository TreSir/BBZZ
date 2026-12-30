extends RefCounted
# Battle-clock samples only. All visible ice, frozen mist, shards and orbs
# come from the penguin's own painted textures, shared across both teams.
const Poses=preload("res://scripts/poses.gd")
const THROW=preload("res://art/characters/13_凝霜企鹅/动画/attack_socket.tres")
const LOB=preload("res://art/characters/13_凝霜企鹅/动画/special_socket.tres")
const FX=preload("res://art/characters/13_凝霜企鹅/霜池.png")
const PARTS=preload("res://art/characters/13_凝霜企鹅/动画/部件.png")
const ICE=preload("res://fx/skills/penguin_ice.gdshader")
const FROST=Color("72ecff")
const SHARD=Rect2(815,56,199,494)
const MIST=Rect2(9,844,615,247)
const ORB=Rect2(865,464,350,350)
const POOL=Rect2(28,12,576,576)

static func make_pool()->Node2D:
	var ice=Sprite2D.new()
	ice.texture=FX
	ice.region_enabled=true
	ice.region_rect=POOL
	ice.scale=Vector2(108./244.,108.*.78/237.)
	ice.material=ShaderMaterial.new()
	ice.material.shader=ICE
	return ice

static func sample_pool(node:Node2D,u:float):
	node.material.set_shader_parameter("phase",clampf(u,0.,1.))

static func stamp(c,atlas,region:Rect2,at:Vector2,extent:Vector2,angle:float,alpha:float):
	if alpha<.01 or extent.x<.5 or extent.y<.5:return
	c.draw_set_transform(at,angle)
	c.draw_texture_rect_region(atlas,Rect2(-extent*.5,extent),region,Color(Color.WHITE,alpha))
	c.draw_set_transform(Vector2.ZERO)

static func paint(b,c,kind:String,p:Vector2,q:Vector2,d:int,u:float,ground:bool,compact:bool,height:=76.):
	if kind=="frost_pool":
		ground_ice(b,c,q,u,ground,compact)
	elif kind=="frost_ring":
		if not ground:return
		var a=.66+.16*sin(TAU*u)
		stamp(c,FX,POOL,q,Vector2(52.,16.),0.,a)
		if not compact:stamp(c,FX,MIST,q-Vector2(0,6),Vector2(50.,17.),0.,a)
	elif not ground:
		match kind:
			"chill_wind","pool_wind":
				var big=kind=="pool_wind"
				var path=LOB if big else THROW
				var pos=p+Poses.socket(path,u*.5,d,height)
				if not compact and u>.65:
					# A short frost wake traces the actual upward stroke.
					for i in range(3,0,-1):
						var past=p+Poses.socket(path,u*.5-.035*i,d,height)
						stamp(c,FX,MIST,past,Vector2(22.,11.),(pos-past).angle(),(.52-.12*i)*smoothstep(.65,.88,u))
				var a=smoothstep(.0,.76,u)
				b.halo(c,pos,Vector2.ONE*(31. if big else 18.),Color(FROST,.64*a))
				if big and not compact:
					for i in 5:
						var phi=TAU*i/5.+d*2.*u
						var ring=Vector2.from_angle(phi)*Vector2(1.,.66)
						stamp(c,FX,SHARD,pos+ring*(37.-22.*a),Vector2(5.,12.),phi+.5*PI,.92*a)
				b.glint(c,pos+Vector2(6*d,-6),11.*a,FROST,a,u*2.)
			"chill","pool_ball":
				var big=kind=="pool_ball"
				var start=p+Poses.socket(LOB if big else THROW,.5,d,height)
				var lift=clampf(start.distance_to(q)*(.37 if big else .185),14.,90.)
				var at=start.lerp(q,u)-Vector2(0.,4.*lift*u*(1.-u))
				var w=30. if big else 19.
				for i in range(2 if compact else 5,0,-1):
					var t=maxf(0.,u-i*.049)
					var tail=start.lerp(q,t)-Vector2(0.,4.*lift*t*(1.-t))
					var a=(1.-i*.145)*smoothstep(.0,.16,u)
					var angle=(q-start-Vector2(0.,4.*lift*(1.-2.*t))).angle()
					stamp(c,FX,MIST,tail,Vector2(w*2.,w*.77)*a,angle,a)
					if big and not compact:stamp(c,FX,SHARD,tail+Vector2(0.,10.*sin(u*19.+i)),Vector2(5.,13.)*a,angle+PI*.5,a)
				b.halo(c,at,Vector2.ONE*w*1.6,Color(FROST,.75))
				stamp(c,PARTS,ORB,at,Vector2.ONE*w,u*TAU*d,1.)
				if not compact:b.shine(at,FROST,.33)
			"chill_hit":
				shatter(b,c,q,u,compact,false)

static func shatter(b,c,p:Vector2,u:float,compact:bool,big:bool):
	var a=1.-smoothstep(.06,.65,u)
	var size=1.65 if big else 1.
	b.glint(c,p,27.*a*size,FROST,a,.64*u)
	if compact:return
	b.shine(p,FROST,a*.7)
	for i in (12 if big else 7):
		var phi=i*2.4
		var radial=Vector2.from_angle(phi)*Vector2(1.,.44)
		var weight=b.noise(i+3.)
		var pos=p+radial*(21.+27.*weight)*size*(1.-pow(1.-u,3.))
		pos.y-=4.*u*(1.-u)*size*(12.+23.*weight)
		var fade=1.-smoothstep(.21,.95,u)
		stamp(c,FX,SHARD,pos,Vector2(6.,14.)*(.68+weight)*size*fade,phi+u*4.,fade)

static func ground_ice(b,c,q:Vector2,u:float,ground:bool,compact:bool):
	var t=u*3.
	if not ground and t<.48:shatter(b,c,q-Vector2(0,9),t/.48,compact,true)
	if compact:return
	for i in 9:
		var angle=TAU*(i+.26)/9.
		var v=Vector2.from_angle(angle)
		if ground!=(v.y<0):continue
		var at=q+v*Vector2(98.,76.)
		var w=b.noise(i+7.)
		var h=(11.+w*18.)*smoothstep(.082+w*.028,.155+w*.033,u)*(1.-smoothstep(.78+w*.13,.98,u))
		stamp(c,FX,SHARD,at-Vector2(0,h*.37),Vector2(h*.45,h),v.x*.6,.91)
		var f=fposmod(u*2.46+i*.64,1.)
		var fog=at+Vector2((f-.5)*29.,-20.*f)
		stamp(c,FX,MIST,fog,Vector2(68.,29.)*(.78+.5*f),.18*v.x,.65*sin(PI*f)*smoothstep(.025,.13,u)*(1.-smoothstep(.83,1.,u)))
