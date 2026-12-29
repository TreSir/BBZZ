extends RefCounted
# Shader-driven 2.5D acoustic lotus VFX for 12_青鼓蛙师.
# Splits concentric floor ripples, vertical back/front drum rings, relay tether,
# and 3-lobed lotus crest cleanly across ground/back/front layers.
const JADE=Color("00bf9f")
const ICE=Color("7affe0")
const GOLD=Color("ffcb53")

static func paint(brush,c,kind:String,p:Vector2,q:Vector2,d:int,u:float,ground:bool,compact:bool):
	if u<0. or u>=1.:return
	var vfx=brush.vfx
	var sparse=compact or brush.crowded
	if ground:
		match kind:
			"resonate":
				var gi=vfx.item_for(c,false,"quake",3,0.0,-2)
				vfx.quad(gi,p+Vector2(0.,24.),76.,22.,JADE,u,0.0)
				if u>.32:vfx.quad(gi,q+Vector2(0.,24.),84.,24.,ICE,(u-.32)/.68,0.0)
			"beat_hit","echo_hit":
				var echo=kind=="echo_hit"
				var gi=vfx.item_for(c,false,"quake",3,0.0,-2)
				vfx.quad(gi,q+Vector2(0.,28.),72. if echo else 48.,20. if echo else 14.,ICE if echo else JADE,u,0.0)
				if not sparse:
					var bi=vfx.item_for(c,false,"burst",2,-1.0,-1)
					vfx.quad(bi,q,58. if echo else 40.,50. if echo else 34.,JADE,u,0.0,float(d))
		return
	match kind:
		"beat","echo":
			var echo=kind=="echo"
			var start=p+Vector2(d*(6. if echo else 25.),-42. if echo else -37.)
			var t=pow(u,1.33) if echo else u
			var tip=start.lerp(q,t)-Vector2(0.,sin(PI*t)*(21. if echo else 9.))
			var axis=(q-start).normalized()
			if axis==Vector2.ZERO:axis=Vector2(d,0.)
			var size=1.35 if echo else 1.0
			if echo and not sparse:
				var ri=vfx.item_for(c,true,"beam",1,1.0,0)
				vfx.beam(ri,tip-axis*56.,tip,11.*size,ICE,u)
			var wi=vfx.item_for(c,true,"lance",1,1.0,2)
			vfx.quad(wi,tip,28.*size,26.*size,ICE if echo else JADE,u,axis.angle())
			if not sparse:brush.shine(tip,ICE,.26)
		"resonate":
			var start=p+Vector2(d*24.,-38.)
			var end=q-Vector2(0.,2.)
			var height=clampf(start.distance_to(end)*.29,24.,62.)
			var t=smoothstep(.04,.72,u)
			var spine=PackedVector2Array()
			for i in 11:
				var st=maxf(0.,t-.56*(1.-float(i)/10.))
				spine.append(start.lerp(end,st)-Vector2(0.,sin(PI*st)*height))
			var ri=vfx.item_for(c,true,"beam",1,1.0,1)
			vfx.ribbon(ri,spine,9.5,JADE,u,0.55)
			brush.fx_glint(c,true,spine[-1],16.,GOLD,u,t*1.7)
			if not sparse:brush.shine(spine[-1],ICE,.57*(1.-smoothstep(.61,1.,u)))
			if u>.44 and not sparse:
				var li=vfx.item_for(c,true,"spire",3,1.0,3)
				vfx.quad(li,end,26.,26.,JADE,clampf((u-.44)/.56,0.,1.),0.0)
		"beat_hit","echo_hit":
			var echo=kind=="echo_hit"
			var size=1.42 if echo else 1.0
			var center=q+Vector2(d*8.*u,-5.*u)
			var fi=vfx.item_for(c,true,"burst",2,1.0,2)
			vfx.quad(fi,center,46.*size,42.*size,ICE if echo else JADE,u,0.0,float(d))
			if echo and not sparse:
				var li=vfx.item_for(c,true,"spire",3,1.0,3)
				vfx.quad(li,center+Vector2(0.,6.-14.*u),30.,30.,JADE,u,0.0)
			if not sparse:
				brush.shine(center,JADE,.57*(1.-smoothstep(.13,.92,u)))
				for i in 3:
					var angle=i*TAU/3.+d*(u*1.45-.62)
					var v=Vector2.from_angle(angle)
					brush.fx_shard(c,true,center+v*(16.+24.*u),v*8.,3.6,GOLD,u)
