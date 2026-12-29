extends RefCounted
# Ice punch only. Event time is normalized, from the first damage tick.
const Rules=preload("res://scripts/battle.gd")
const DURATION=.76
const LIGHT=Color("53deff")
const ART="ice_rush"
const RIBBON=0
const HIT=1
const FAN=2
const VORTEX=3
const VAPOUR=4
const FROST=5

static func tint(alpha:float,seed:=0.)->Color:
	return Color(0.,clampf(alpha,0.,1.),seed)

static func charge(brush,c,actor,fist:Vector2,frame:int,anchors:Array,u:float):
	var vfx=brush.vfx
	var d=actor.s.dir
	var size=actor.grow*actor.scale.x
	var seed=fposmod(actor.s.id*.618+actor.s.strike*.43,1.)
	var strength=smoothstep(.035,.55,u)
	var snap=smoothstep(.55,.8,u)
	var spin=vfx.item_for(c,true,ART,VORTEX,0.,2)
	var r=(54.-snap*19.)*size
	vfx.quad(spin,fist,r,r*.83,tint(strength,seed),u,-.39*d,d)
	if not brush.crowded:
		var halo=vfx.item_for(c,true,ART,VAPOUR,0.,1)
		vfx.quad(halo,fist-Vector2(4.*d,0.),r*1.08,r*.89,tint(.68*strength,seed),u*.51,0.,d)
		chips(vfx,c,fist,d,51.*size,u,INTAKE)
	if frame>=8:
		# Stick to the rendered pose, including stagger and the direction flip.
		var tail=actor.position+actor.body.transform*anchors[7]*actor.scale.x
		var path=PackedVector2Array()
		for i in 7:
			var k=i/6.
			var point=tail.lerp(fist,k)
			point.y+=sin(PI*k)*3.*size
			path.append(point)
		var jet=vfx.item_for(c,true,ART,RIBBON,0.,3)
		vfx.ribbon(jet,path,(13.+11.*(frame-8))*size,tint(.95),.02,.14)
		recoil(vfx,c,actor.position,d,size,.13*(frame-7),brush.crowded)
	brush.shine(fist,LIGHT,strength*(.11+.15*snap))

# Reverse burst starts before contact and remains at the original footprint.
static func recoil(vfx,c,origin:Vector2,d:float,size:float,t:float,compact:bool):
	if t>=1. or compact:return
	var mist=vfx.item_for(c,true,ART,VAPOUR,0.,0)
	var reach=1.-pow(1.-t,3.)
	for i in 2:
		var p=origin+Vector2(-d*(27.+reach*(65.-34.*i)), -reach*(19.-15.*i))*size
		vfx.quad(mist,p,(31.+37.*reach)*size,(7.+reach*(24.-9.*i))*size,tint(.96,.38*i),t,.27*d*(1.-i),-d)

# Reconstruct the path from actual baked knuckle samples, even if frames were
# skipped at 2x. The lower wake drains towards the victim's feet after contact.
static func swing(vfx,c,origin:Vector2,anchors:Array,d:float,size:float,t:float,compact:bool):
	var jet=vfx.item_for(c,true,ART,RIBBON,0.,3)
	for i in (1 if compact else 2):
		var path=PackedVector2Array()
		# Tangents come from the two intermediate samples. Subdivide the
		# curve uniformly so the texture never pinches on the sharp release.
		var a=anchors[7]+Vector2(-21.+t*36.,-2.-t*37.+i*12.)
		var b=anchors[8]+Vector2(0.,13.+8.*t-i*19.)
		var mid=anchors[9]+Vector2(2.,11.+i*7.-t*25.)
		var end=anchors[10]+Vector2(14.*t,-10.*t)
		for j in 13:
			var offset=a.bezier_interpolate(b,mid,end,j/12.)
			path.append(origin+offset*Vector2(d,1.)*size)
		vfx.ribbon(jet,path,(32.-i*16.)*size,tint((1.-i*.50)*(1.-smoothstep(.15,.96,t)),.37*i),t,.13)

# Batch each depth layer into a single draw. UV is a local corner. The GPU
# spins, scales, and projects each flake from the impact origin.
const INTAKE=2.
const EJECT=0.
const NEAR=1.
const FAR=-1.
const CORNERS=[Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]

static func chips(vfx,c,p:Vector2,d:float,r:float,t:float,layer:float,depth:=1.):
	var inward=layer==INTAKE
	var contact=layer==EJECT
	var front=layer!=FAR
	var ci=vfx.item_for(c,front,"ice_chips",0,layer,4 if contact else (2 if front else -1))
	var positions=PackedVector2Array()
	var uv=PackedVector2Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	for i in 10:
		var seed=fposmod(.23+i*.619+(.33 if front else 0.)+(.0 if inward else p.x*.0073),1.)
		var base=positions.size()
		var col=Color(.5+d*.4*depth,r/160.,seed,t)
		for corner in CORNERS:
			positions.append(p+corner*.1)
			colors.append(col)
			uv.append(corner)
		for index in vfx.quad_idx:indices.append(base+index)
	RenderingServer.canvas_item_add_triangle_array(ci,indices,positions,colors,uv)

static func eruption(vfx,item,p:Vector2,d:float,w:float,h:float,t:float,angle:float,opacity:float,seed:float):
	if t<=0. or t>=1.:return
	var lift=1.-pow(1.-clampf(t*3.05,0.,1.),3.)
	var half_h=h*lift*.57
	var center=p+Vector2(0.,-half_h*.74).rotated(d*angle)
	vfx.quad(item,center,w*(.81+.19*lift),half_h,tint(opacity,seed),t,d*angle,d)

static func impact(vfx,c,floor_pos:Vector2,snapshot,anchors:Array,d:float,s:float,u:float,front:bool,compact:bool):
	var scale=1.
	var fist=floor_pos-Vector2(0,43)
	if snapshot is Vector3:
		fist=Vector2(snapshot.x,snapshot.y)
		scale=snapshot.z
	elif snapshot is Vector2:fist=snapshot
	var origin=fist-anchors[10]*Vector2(d,1.)*scale
	var depth=lerpf(.79,1.18,smoothstep(Rules.TOP,Rules.BOTTOM,floor_pos.y))
	var radius=94.*s
	var seed=fposmod(floor_pos.x*.017+floor_pos.y*.041,1.)
	if front:
		recoil(vfx,c,origin,d,scale,.26+u*2.,compact)
		if u<.29:swing(vfx,c,origin,anchors,d,scale,u/.29,compact)
		if u<.36 and not compact:
			chips(vfx,c,fist,d,82.*s,u/.36,EJECT,depth)
		if u<.165:
			var beat=u/.165
			if not compact and not OS.has_feature("mobile"):
				var lens=vfx.item_for(c,true,"ice_lens",0,0.,-4)
				vfx.quad(lens,fist,98.*s,80.*s,tint(.82),beat)
			var hit=vfx.item_for(c,true,ART,HIT,0.,5)
			vfx.quad(hit,fist,73.*s,57.*s,tint(.94,seed),beat,-.31*d,d)
		if u<.23:
			var t=u/.23
			var stream=vfx.item_for(c,true,ART,RIBBON,0.,2)
			var foot=floor_pos+Vector2(0.,4.)
			var bend=Vector2(foot.x+21.*d*s,fist.y+14.*s)
			var path=PackedVector2Array()
			for i in 7:
				var k=i/6.*minf(1.,t*2.7)
				path.append(fist.lerp(bend,k).lerp(bend.lerp(foot,k),k))
			if t>.005:vfx.ribbon(stream,path,21.*s,tint(.92*(1.-smoothstep(.47,.97,t))),t,.52)
	var time=(u-.073)/.927
	if time<=0. or time>=1.:return
	if not compact:chips(vfx,c,floor_pos,d,radius*.87,time,NEAR if front else FAR,depth)
	var opacity=.73 if compact else 1.
	if not front:
		var floor_fx=vfx.item_for(c,false,ART,FROST,0.,-3)
		vfx.quad(floor_fx,floor_pos,radius*1.15,radius*.40*depth,tint(.55*opacity,seed),time,0.,d)
	if time<.62:
		var t=time/.62
		var ring=vfx.item_for(c,front,ART,VORTEX,1. if front else -1.,1 if front else -2)
		var r=radius*(.14+1.12*(1.-pow(1.-t,3.)))
		vfx.quad(ring,floor_pos,r,r*.34*depth,tint(opacity*(1.-smoothstep(.29,1.,t)),seed),t,0.,d)
	if not front:
		var rear=vfx.item_for(c,false,ART,FAN,-1.,-1)
		eruption(vfx,rear,floor_pos+Vector2(.34*d,-.07*depth)*radius,d,radius*.68,radius*1.38,(time-.022)*1.19,.27,opacity,seed)
		if not compact:
			var secondary=vfx.item_for(c,false,ART,FAN,0.,-1)
			eruption(vfx,secondary,floor_pos+Vector2(.71*d,-.02*depth)*radius,-d,radius*.39,radius*.70,(time-.121)*1.21,-.48,.94,fposmod(seed+.39,1.))
			eruption(vfx,secondary,floor_pos+Vector2(-.29*d,-.12*depth)*radius,-d,radius*.34,radius*.56,(time-.069)*1.32,.44,.84,fposmod(seed+.63,1.))
		return
	var spray=vfx.item_for(c,true,ART,FAN,1.,0)
	eruption(vfx,spray,floor_pos+Vector2(.13*d,.10*depth)*radius,d,radius*.49,radius*.49,time*1.48,.26,.91*opacity,seed)
	var mist=vfx.item_for(c,true,ART,VAPOUR,0.,1)
	var expand=1.-pow(1.-time,4.)
	for sign_x in [1.,-1.]:
		var r=radius*(1. if sign_x>0. else .68)
		var p=floor_pos+Vector2(d*sign_x*(.11+.64*expand),.07-.17*expand)*r
		vfx.quad(mist,p,r*(.23+.44*expand),r*(.11+.34*expand),tint(.92*opacity,.38*sign_x+.5),time,-.09*d*sign_x,-d*sign_x)
