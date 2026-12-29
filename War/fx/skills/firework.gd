extends RefCounted
# Shader-driven 2.5D firework VFX for 11_赤焰炮狸.
# Every trajectory, bounce and chrysanthemum bloom samples `u` directly via ShaderFX.
const RED=Color("f42920")
const HOT=Color("ff7922")
const GOLD=Color("ffdb53")
const TEAL=Color("5fffe2")

static func arc(p:Vector2,q:Vector2,u:float,lift:float)->Vector2:
	return p.lerp(q,u)-Vector2(0.,4.*lift*u*(1.-u))

static func paint(brush,c,kind:String,p:Vector2,q:Vector2,d:int,u:float,ground:bool,compact:bool):
	var sparse=compact or brush.crowded
	var vfx=brush.vfx
	if ground:
		if kind=="bounce":
			var gi=vfx.item_for(c,false,"quake",4,0.0,-2)
			vfx.quad(gi,q+Vector2(0.,18.),52.,14.,RED,u,0.0)
		elif kind=="fireworks":
			var gi=vfx.item_for(c,false,"quake",4,0.0,-2)
			vfx.quad(gi,q+Vector2(0.,14.),138.,40.,HOT,u,0.0)
			if not sparse:
				var bi=vfx.item_for(c,false,"burst",1,-1.0,-1)
				vfx.quad(bi,q-Vector2(0.,66.),118.,104.,RED,u,0.0,float(d))
		elif kind=="pop" and not sparse:
			var bi=vfx.item_for(c,false,"burst",1,-1.0,-1)
			vfx.quad(bi,q,52.,48.,HOT,u,0.0,float(d))
		return
	match kind:
		"fuse","lit_fuse":
			var big=kind=="lit_fuse"
			if sparse and not big:return
			var dip=smoothstep(0.,.42,u)*(1.-smoothstep(.42,.86,u))
			var aim=smoothstep(.26,.92,u)
			var muzzle=p+Vector2(d*(46.+(6. if big else 8.)*aim-2.*dip),-39.+(11. if big else 7.)*dip-(15. if big else 11.)*aim)
			var oi=vfx.item_for(c,true,"lance",3 if big else 2,1.0,2)
			var r=34.*u if big else 19.*u
			vfx.quad(oi,muzzle,r,r,GOLD if big else HOT,u,u*4.)
		"shell","festival","bounce":
			var jump=kind=="bounce"
			var big=kind!="shell"
			if not jump:p+=Vector2(52.*d,-54.) if big else Vector2(54.*d,-50.)
			var lift=84. if jump else clampf(absf(q.x-p.x)*(.26 if big else .17),27.,109.)
			var steps=6 if sparse else 12
			var spine=PackedVector2Array()
			for i in steps+1:
				var t=maxf(0.,u-(steps-i)*.032)
				spine.append(arc(p,q,t,lift))
			var tip=spine[-1]
			if u<.32:
				var a=1.-smoothstep(.02,.32,u)
				brush.fx_glint(c,true,p,24.,HOT,u/.32,.6+u)
				if not sparse:brush.shine(p,HOT,a*.83)
			var bi=vfx.item_for(c,true,"beam",2,1.0,0)
			vfx.ribbon(bi,spine,11. if big else 7.5,RED if big else HOT,u,0.62)
			if big and not sparse:
				var alt=PackedVector2Array()
				for i in spine.size():
					var t=float(i)/steps
					alt.append(spine[i]+Vector2(0.,sin(t*12.+u*16.)*5.*(1.-t)))
				vfx.ribbon(bi,alt,4.5,TEAL,u,0.75)
			var oi=vfx.item_for(c,true,"lance",2,1.0,2)
			var rr=22. if big else 15.
			vfx.quad(oi,tip,rr,rr,GOLD if big else HOT,u,u*TAU*d)
		"pop":
			var fi=vfx.item_for(c,true,"burst",1,1.0,2)
			vfx.quad(fi,q,58.,54.,HOT,u,0.0,float(d))
			if not sparse:
				brush.shine(q,HOT,(1.-smoothstep(.10,.94,u))*.62)
				for i in 6:
					var ray=Vector2.from_angle(i*TAU/6.+.32)*Vector2(d,1.)
					brush.fx_shard(c,true,q+ray*(8.+u*30.)+Vector2(0.,18.*u*u),ray*9.,3.2,GOLD if i%2 else RED,u)
		"fireworks":
			var center=q-Vector2(0.,24.+46.*smoothstep(.0,.24,u))
			var flash=1.-smoothstep(.04,.40,u)
			if flash>.005:brush.shine(center,HOT,flash*1.12)
			var fi=vfx.item_for(c,true,"burst",1,1.0,2)
			vfx.quad(fi,center,124.,108.,RED,u,0.0,float(d))
			if sparse:return
			for i in 8:
				var ray=Vector2.from_angle(i*TAU/8.+.24)*Vector2(d,.82)
				var pos=center+ray*(18.+84.*(1.-pow(1.-u,3.)))+Vector2(0.,54.*u*u)
				brush.fx_shard(c,true,pos,ray*10.,3.8,TEAL if i%2 else GOLD,u)
