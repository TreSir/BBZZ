extends RefCounted

# Captured centers of nearHand/Art, in the same space as the baked attack
# frames. Frame ten is the first contact, even when haste changes the windup.
const FIST=[Vector2(0,-35),Vector2(6,-34),Vector2(13,-34),Vector2(-2,-21),
	Vector2(-21,-16),Vector2(-36,-14),Vector2(-51,-13),Vector2(-57,-16),
	Vector2(-37,-21),Vector2(27,-23),Vector2(78,-53)]
# Horizontal center of belly/Art across the full attack and recovery.
const TORSO_X=[1,2,3,-1,-4,-8,-11,-11,-5,10,25,25,25,25,24,21,18,14,10,6,2,1,0,-1,-1,0,0,0,0,0]
const Frost=preload("res://fx/skills/yeti/ice_rush.gd")
const Battle=preload("res://scripts/battle.gd")
const Poses=preload("res://scripts/poses.gd")
const ICE=Color("5dedff")
const FIRE=Color("ff8432")
const MATTER="yeti_matter"
const PRESSURE="yeti_pressure"

static func ink(hot:bool,opacity:=1.,offset:=0.)->Color:
	return Color(float(hot),clampf(opacity,0.,1.),offset,1.)

static func windup(brush,c,actor,u:float):
	var s=actor.s
	var hot=bool(s.evo)
	var scale=actor.grow*actor.scale.x
	var d=s.dir
	var frame=actor.art.frame-Poses.ATTACK
	if frame<0 or frame>=10:return
	var p=actor.position+actor.body.transform*FIST[frame]*actor.scale.x
	if not hot:
		Frost.charge(brush,c,actor,p,frame,FIST,u)
		return
	if actor.rage_fx and actor.rage_fx.visible:
		var hand=actor.rage_fx.sockets[0]
		p=actor.position+actor.to_local(hand.global_position)*actor.scale
	var vfx=brush.vfx
	var strength=smoothstep(.0,.6,u)
	var light=vfx.item_for(c,true,PRESSURE,1,1.,1)
	vfx.quad(light,p,41.*scale,39.*scale,ink(hot),u,0.,d)
	if not brush.crowded and u>.12:
		var chips=vfx.item_for(c,true,MATTER,2,1.,2)
		for i in 5:
			var phase=fposmod(u*1.56+i*.618,1.)
			var angle=i*2.4+phase*1.7
			var offset=Vector2(cos(angle)*d,sin(angle)*.74)*(45.-phase*32.)*scale
			vfx.quad(chips,p+offset,5.*scale,8.*scale,ink(hot,strength*sin(PI*phase)),phase*.46,angle*d)
	if frame>=8:
		# The snow displaced by the low backswing follows the previous fist.
		var cloud=vfx.item_for(c,true,MATTER,1,1.,0)
		vfx.quad(cloud,p-Vector2(29.*d,-2.)*scale,53.*scale,23.*scale,ink(hot,.78),.14+(u-.8)*1.6,-.12*d,d)
	if frame==9:
		var gust=vfx.item_for(c,true,MATTER,3,1.,2)
		vfx.quad(gust,p-Vector2(38.*d,-1.)*scale,53.*scale,17.*scale,ink(hot,.85),.01,0.,d)
	brush.shine(p,FIRE if hot else ICE,.37*strength)

static func strike(game,s,floor_point:Vector2,power):
	var hot=bool(s.evo)
	var punch=Vector2(s.x,s.y)
	var size=1.
	if game.sprites.has(s.id):
		var actor=game.sprites[s.id]
		size=actor.grow*actor.scale.x
	punch+=FIST[10]*Vector2(s.dir,1.)*size
	if hot:
		game.melee_at("fury",floor_point,s.dir,.68,power,punch)
	else:
		# A snapshot survives death, camera interpolation and actor reuse.
		game.melee_at("frost",floor_point,s.dir,Frost.DURATION,power,Vector3(punch.x,punch.y,size))

# All sizes are half extents. Pin the painted base at the projected ground
# point as the pillar rises. Distant peaks are taller but lower contrast.
static func column(vfx,item,foot:Vector2,h:float,w:float,tilt:float,dir:float,hot:bool,t:float,strength:float,seed:float):
	if t<=0. or t>=1.:return
	var growth=1.-pow(1.-clampf(t*4.9,0.,1.),3.)
	var exit=smoothstep(.54,1.,t)
	var height=h*growth*(1.-exit*(.16 if hot else .55))
	var turn=tilt*dir
	var center=foot+Vector2((0. if hot else .13*w)*dir,-height*.79).rotated(turn)
	vfx.quad(item,center,w*(.74+.26*growth),height,ink(hot,strength,seed),t,turn,dir)

static func impact(vfx,c,p:Vector2,contact:Vector2,dir:int,s:float,u:float,hot:bool,front:bool,crowd:bool):
	if u<0. or u>=1.:return
	# Track the actual target even on a diagonal approach. Energy travels
	# from the raised fist into the victim's footprint before spreading out.
	var t=clampf((u-.04)*1.042,0.,1.)
	var radius=(145. if hot else 96.)*s
	var d=float(dir)
	# The camera sees more ground in front. Only lane depth is compressed;
	# world-space height and the outer damage radius stay independent.
	var depth=lerpf(.79,1.18,smoothstep(Battle.TOP,Battle.BOTTOM,p.y))
	var opacity=.76 if crowd else 1.
	if t>0.:particles(vfx,c,p,radius,t,hot,d,4 if crowd else 15,front,depth)
	if not front:
		var floor_fx=vfx.item_for(c,false,PRESSURE,0,0.,-2)
		vfx.quad(floor_fx,p,radius*1.14,radius*.37*depth,ink(hot,opacity),t,0.,d)
		if t<=.025:return
		var rear=vfx.item_for(c,false,MATTER,0,-1.,-1)
		for i in (2 if crowd else 4):
			var x=[.32,.54,-.32,.73][i]
			var height=[.72,.47,.36,.29][i]*radius*(.86 if hot else 1.)
			var foot=p+Vector2(d*x,[-.08,-.15,-.09,-.02][i]*depth)*radius
			var sign_x=d if x>0. else -d
			column(vfx,rear,foot,height,height*(.8 if hot else .69),[.01,.30,.18,.58][i],sign_x,hot,(t-.028-i*.039)*1.24,.91*opacity,i*.26)
		return
	if u<.245:
		var gust=vfx.item_for(c,true,MATTER,3,1.,3)
		var reach=(89. if hot else 76.)*s
		vfx.quad(gust,contact+Vector2(d*reach*(-.62+u*1.46),18.*s),reach,reach*.39,ink(hot,.86),u/.245,-.21*d,d)
	if u<.27:
		var hit=vfx.item_for(c,true,PRESSURE,2,1.,4)
		var punch=contact.lerp(p-Vector2(0.,16.*s),smoothstep(.0,.25,u))
		vfx.quad(hit,punch,74.*s,54.*s,ink(hot,.75),u/.27,-.29*d,d)
	if t<=0.:return
	var near=vfx.item_for(c,true,MATTER,0,1.,0)
	column(vfx,near,p+Vector2(.38*d,.105*depth)*radius,radius*.24,radius*.20,.37,d,hot,(t-.06)*1.42,.88*opacity,.81)
	if not crowd:
		column(vfx,near,p+Vector2(-.28*d,.105*depth)*radius,radius*.16,radius*.14,.46,-d,hot,(t-.09)*1.5,.78,.25)
	var mist=vfx.item_for(c,true,MATTER,1,1.,1)
	var expand=1.-pow(1.-t,4.)
	for side in [1.,-1.]:
		var r=radius*(1. if side>0. else .69)
		var center=p+Vector2(d*side*(.10+.56*expand),.065-.13*expand)*r
		vfx.quad(mist,center,r*(.28+.32*expand),r*(.09+.27*expand),ink(hot,opacity*(.62 if hot else .93),side*.3+.5),t,0.,-d*side)

# Fixed seeds and absolute time give identical ballistic arcs on a seek or
# replay. Project depth separately from altitude so fragments land on the lane.
static func particles(vfx,c,p:Vector2,radius:float,t:float,hot:bool,d:float,count:int,front:bool,projection:=1.):
	var chips=vfx.item_for(c,front,MATTER,2,float(front),1 if front else -1)
	for i in count:
		var a=i*2.4+(.62 if hot else .21)
		var z=sin(a)
		if front!=(z>0.):continue
		var seed=fposmod(i*.754877+.23,1.)
		var life=clampf((t-seed*.09)/(.47+seed*.52),0.,1.)
		if life<=0. or life>=1.:continue
		var drift=1.-pow(1.-life,3.)
		var depth=z*drift*.27*projection
		var height=4.*life*(1.-life)*(.24+seed*.89)
		var x=cos(a)*(.25+.91*drift)+.08*drift
		if hot:
			height=(.14+seed*1.33)*drift+.16*life
			x+=.12*sin(life*6.+i)*life
		var shift=Vector2(x*d,depth-height)*radius
		var size=radius*(.011+.036*seed)*(1.+depth*.6)
		if hot:size*=.58
		var spin=a+i*i*1.73+life*(3.+seed*4.)
		if hot:spin=sin(a+life*5.)*.55
		vfx.quad(chips,p+shift,size,size*(2.1 if hot else 1.5),ink(hot,.96,seed),life,spin,d)
