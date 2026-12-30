extends RefCounted

# World-space offsets in the 148px battle pose, measured from the baked feet.
const Rules=preload("res://scripts/battle.gd")
const Chips=preload("res://fx/skills/yeti/ice_rush.gd")
const LIGHT=Color("75deff")
const STOMP_TIME=.88
const CONTACT=0
const POWDER=1
const SLAB=2
const GLINT=3
const TUSK=[Vector2(76,-34),Vector2(58,-17),Vector2(54,-13),Vector2(64,-18),
	Vector2(81,-23),Vector2(88,-26),Vector2(104,-35),Vector2(103,-39),Vector2(76,-36)]
const KEY=[0,8,14,17,20,23,24,27,32]
# Fractures travel from the nearest forefoot to the enemy. x is relative
# to the victim, y is lane depth, z is exposed height, w is the delay.
const FAULTS=[Vector4(-52,-9,32,.01),Vector4(-1,-25,91,.07),Vector4(33,-11,63,.14),
	Vector4(69,-17,48,.22),Vector4(-35,14,24,.09),Vector4(6,19,38,.17),Vector4(56,11,22,.24)]

static func tusk_at(frame:int)->Vector2:
	for i in range(1,KEY.size()):
		if frame<=KEY[i]:
			return TUSK[i-1].lerp(TUSK[i],inverse_lerp(KEY[i-1],KEY[i],frame))
	return TUSK[-1]

static func stamp(fx,c,front,style,z,at:Vector2,size:Vector2,d,u,weight,variant=0.,seed=.5,angle=0.):
	if weight<.01 or u<0. or u>=1.:return
	var item=fx.vfx.item_for(c,front,"mammoth",style,0.,z)
	fx.vfx.quad(item,at,size.x,size.y,Color(variant,weight,seed),u,angle*d,d)

static func plume(fx,c,front,p:Vector2,d:float,t:float,size:float,cold:float,seed:float):
	if t<0. or t>=1.:return
	var push=1.-pow(1.-t,3.)
	var at=p+Vector2(d*(.12+.48*push),-.05-.23*push-.12*t)*size
	stamp(fx,c,front,POWDER,1 if front else -1,at,Vector2(.37+.48*push,.21+.35*push)*size,-d,t,.72 if front else .84,cold,seed,.074)

static func rush(fx,c,origin:Vector2,d:int,frame:int,time:float,ground:bool,size:float):
	var drive=smoothstep(.29,Rules.RUSH_WIND+.12,time)
	var strength=smoothstep(.02,.39,time)*(1.-smoothstep(.58,.76,time))
	if not ground:
		var tooth=origin+tusk_at(frame)*Vector2(d,1.)*size
		stamp(fx,c,true,GLINT,2,tooth,Vector2(42.+27.*drive,16.)*size,d,time,.64*strength,0.,.42,-.22)
		fx.shine(tooth,LIGHT,.43*strength)
	var t=(time-.26)/.64
	if t<=0.:return
	# The rear foot digs in before the dash. Leave the wake on the road.
	var foot=origin+Vector2(-d*(66.+minf(.2,maxf(0.,time-.4))*212.),-3.)*size
	if ground:
		stamp(fx,c,false,CONTACT,-3,foot,Vector2(67.,14.)*size,-d,t,.57)
		plume(fx,c,false,foot,-d,t,80.*size,.1,.38)
	elif not fx.crowded:
		plume(fx,c,true,foot+Vector2(6.*d,7.)*size,-d,(t-.14)*1.17,56.*size,.14,.79)

static func stomp_wind(fx,c,origin:Vector2,d:int,u:float):
	var t=smoothstep(.04,.72,u)
	var foot=origin+Vector2(d*24.,-4.-35.*t*(1.-smoothstep(.72,1.,u)))
	stamp(fx,c,true,GLINT,0,foot,Vector2(30.,16.),d,u,.37*t,0.,.23,-.1)
	fx.shine(foot,LIGHT,.29*t)

static func stomp(fx,c,p:Vector2,q:Vector2,d:int,u:float,ground:bool,compact=false):
	var foot=p+Vector2(25.*d,1.)
	var sparse=compact or fx.crowded
	var seed=fposmod(q.x*.0037+q.y*.067,1.)
	var travel=1.-pow(1.-minf(1.,u*4.4),2.)
	var core=foot.lerp(q,travel)
	if ground:
		stamp(fx,c,false,CONTACT,-3,foot,Vector2(84.,24.),d,u,.84,.68,seed)
		stamp(fx,c,false,CONTACT,-3,q,Vector2(157.,49.),d,u,1.,1.,seed)
		if not sparse:plume(fx,c,false,foot,-d,u*1.42,69.,.04,seed)
	else:
		fx.shine(core-Vector2(0.,15.),LIGHT,.94*(1.-smoothstep(.05,.46,u)))
		stamp(fx,c,true,GLINT,2,core,Vector2(59.,26.),d,u,1.-smoothstep(.04,.22,u))
		plume(fx,c,true,foot,d,u*1.5,68.,.04,seed)
	for i in FAULTS.size():
		var f=FAULTS[i]
		if (f.y<0.)!=ground or (sparse and i not in [1,2,4]):continue
		var t=(u-f.w)/(.68+.07*(i%2))
		if t<=0. or t>=1.:continue
		var k=fposmod(seed+i*.618,1.)
		var lift=1.-pow(1.-minf(t*4.,1.),3.)
		var h=f.z*(.93+.18*k)*lift*(1.-.51*smoothstep(.38,1.,t))
		var root=q+Vector2((f.x+5.*(k-.5))*d,f.y)
		var angle=-.16+.29*k+.1*smoothstep(.45,.93,t)
		var at=root+Vector2(sin(angle)*d,-cos(angle))*h*.45
		stamp(fx,c,not ground,SLAB,-2 if ground else 0,at,Vector2(f.z*(.58+.13*k),h*.63),d,t,1.,float(not ground),k,angle)
		if ground:
			stamp(fx,c,false,CONTACT,-3,root,Vector2(36.,8.)*lift,d,t,.74,.12,k)
		if not sparse and t<.66:
			plume(fx,c,not ground,root,d,t*1.5,.68*f.z,.52,k)
	if not sparse and u>.08:
		Chips.chips(fx.vfx,c,q,d,91. if ground else 68.,(u-.08)/.92,Chips.FAR if ground else Chips.NEAR)
	plume(fx,c,not ground,q+Vector2(34.*d,-7. if ground else 14.),d,(u-.13)*1.15,100. if ground else 71.,.84,seed)

static func impact(fx,c,at:Vector2,feet:Vector2,d:int,u:float,ground:bool,charge:bool,broken:bool,siege:bool):
	var force=.93 if broken else (1.36 if charge else (1.13 if siege else .82))
	var seed=fposmod(at.x*.007+at.y*.053,1.)
	var side=-d if broken else d
	if ground:
		if siege:return # The crystal hit point is above ground.
		stamp(fx,c,false,CONTACT,-3,feet,Vector2(72.,19.)*force,side,u,.66,.5 if charge else .1,seed)
		if charge:plume(fx,c,false,feet,side,u,84.*force,.27,seed)
		return
	var flash=1.-smoothstep(.02,.32,u)
	var gold=broken or siege
	stamp(fx,c,true,GLINT,3,at,Vector2(52.,29.)*force,side,u,.74*flash,float(gold),seed,-.43)
	fx.shine(at,Color("ffbc67") if gold else LIGHT,flash*.72*force)
	if charge and not siege:plume(fx,c,true,feet,side,u,56.*force,.41,seed)
	if fx.crowded:return
	Chips.chips(fx.vfx,c,at,side,44.*force,u,Chips.EJECT)
	if broken:
		Chips.chips(fx.vfx,c,at,side,63.,u,Chips.NEAR)
	if charge and not broken:Chips.chips(fx.vfx,c,feet,d,65.,u,Chips.NEAR)
