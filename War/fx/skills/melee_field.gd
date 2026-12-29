extends RefCounted
# Shader-driven 2.5D melee & close-skill VFX for 00, 01, 03, 10 (replaces pre-baked melee.png).
# Uses the shared ShaderFX batcher from game.warband.vfx so back/ground/front passes
# clear cleanly and wrap around characters with crisp resolution at any zoom.
const Yeti=preload("res://fx/skills/yeti/yeti_fx.gd")
const Rules=preload("res://scripts/battle.gd")
const TINT={
	"frost":Color("48ccff"),"fury":Color("ff6a22"),"bash":Color("ffb83e"),
	"rend":Color("52d9ff"),"parry":Color("63ffd9"),"drain":Color("49f6b2"),
	"saber":Color("f01c3a"),"bite":Color("70c8ff"),"strike":Color("ffaa42"),
}
const GOLD=Color("ffdc69")
const CYAN=Color("58ecff")
const BLUE=Color("1870f5")
const RED=Color("f01c3a")
const AMBER=Color("ff6d24")
const JADE=Color("00d8ae")
const SOIL=Color("c89460")
const SNOW=Color("d6eeff")

static func windup(brush,c,actor,s:Rules.Soldier,u:float):
	var vfx=brush.vfx
	var col:Color
	var offset:Vector2
	var size:float
	match s.type:
		0:
			if not s.shield_bash:return
			col=GOLD
			size=32.
			offset=Vector2(26.+16.*smoothstep(.6,1.,u),-36.)
		3:
			Yeti.windup(brush,c,actor,u)
			return
		10:
			var prey=s.target.get_ref() if s.target else null
			if not prey or prey.hp>prey.cap*.4:return
			col=CYAN
			size=28.
			offset=Vector2(32.+22.*u,-42.+11.*u)
		_:return
	var ci=vfx.item_for(c,true,"lance",3,1.0,2)
	vfx.quad(ci,actor.position+offset*Vector2(s.dir,1.),size,size,col,u,u*2.8)

static func size_for(kind:String,point:Vector2,effects:Array,crowded:bool)->float:
	var base:=.90 if kind=="saber" else 1.
	if not crowded and effects.size()<14:return base
	var heavy=kind=="frost" or kind=="fury"
	if not heavy:base*=.82
	for e in effects:
		if e[0]!=kind or e[3]<.35*e[4]:continue
		if point.distance_squared_to(e[1])<(12000. if heavy else 4800.):
			return base*(.72 if heavy else .68)
	return base

static func ground(game,c,effects,alpha:float,camera:float):
	var vfx=game.warband.vfx
	for e in effects:
		var kind=e[0]
		if kind not in ["frost","fury","bash","parry","rend","saber"]:continue
		var p:Vector2=e[1]
		if absf(p.x-camera-800.)>1040.:continue
		var u=clampf(1.-(e[3]-alpha)/e[4],0.,1.)
		if u<0. or u>=1.:continue
		var d:int=e[6]
		var s:float=e[7]
		match kind:
			"frost":
				Yeti.Frost.impact(vfx,c,p,e[2],Yeti.FIST,d,s,u,false,game.warband.crowded or s<.8)
			"fury":
				Yeti.impact(vfx,c,p,p,d,s,u,true,false,game.warband.crowded or s<.8)
			"bash","parry":
				var col=GOLD if kind=="bash" else JADE
				var gi=vfx.item_for(c,false,"quake",5,0.0,-2)
				vfx.quad(gi,p+Vector2(0.,42.*s),52.*s,15.*s,col,u,0.0,float(d))
				var bi=vfx.item_for(c,false,"slash",2,-1.0,-1)
				vfx.quad(bi,p,46.*s,50.*s,col,u,0.0,float(d))
			"rend":
				var bi=vfx.item_for(c,false,"slash",1,-1.0,-1)
				vfx.quad(bi,p,62.*s,50.*s,BLUE,u,0.0,float(d))
			"saber":
				var bi=vfx.item_for(c,false,"slash",0,-1.0,-1)
				vfx.quad(bi,p,62.*s,48.*s,RED,u,-0.32*d,float(d))

static func front(game,k:String,p:Vector2,u:float,side:int,value,subject,size:float):
	if u<0. or u>=1.:return
	var vfx=game.warband.vfx
	var c=game.fx
	var center=p
	match k:
		"frost":
			if subject is Vector3:
				center=Vector2(subject.x,subject.y).lerp(p-Vector2(0.,12.),smoothstep(.015,.18,u))
			Yeti.Frost.impact(vfx,c,p,subject,Yeti.FIST,side,size,u,true,game.warband.crowded or size<.8)
		"fury":
			var contact=subject if subject is Vector2 else p-Vector2(0.,40.)
			center=contact.lerp(p-Vector2(0.,32.),smoothstep(0.,.32,u))
			Yeti.impact(vfx,c,p,contact,side,size,u,true,true,game.warband.crowded or size<.8)
		"bash","parry":
			var col=GOLD if k=="bash" else JADE
			var fi=vfx.item_for(c,true,"slash",2,1.0,2)
			vfx.quad(fi,p,52.*size,54.*size,col,u,0.0,float(side))
			vfx.spark(c,true,p+Vector2(side*16.,0.),26.*size,col,u,-0.25)
		"rend":
			var fi=vfx.item_for(c,true,"slash",1,1.0,2)
			vfx.quad(fi,p,66.*size,54.*size,CYAN,u,0.0,float(side))
			vfx.spark(c,true,p,28.*size,CYAN,u,0.4)
		"bite":
			var fi=vfx.item_for(c,true,"slash",1,1.0,2)
			vfx.quad(fi,p,44.*size,38.*size,CYAN,u,0.22*side,float(side))
			vfx.spark(c,true,p,22.*size,CYAN,u,u+0.35)
		"saber":
			var fi=vfx.item_for(c,true,"slash",0,1.0,2)
			vfx.quad(fi,p,66.*size,52.*size,RED,u,-0.32*side,float(side))
			vfx.spark(c,true,p+Vector2(side*14.,-8.),24.*size,GOLD,u,0.5)
		"strike","guard":
			var dir=-side if k=="guard" else side
			var at=p-Vector2(0.,48.) if k=="guard" else p
			var s=1.24 if k=="guard" else size
			var fi=vfx.item_for(c,true,"slash",0,1.0,2)
			vfx.quad(fi,at,42.*s,36.*s,GOLD,u,0.0,float(dir))
			vfx.spark(c,true,at,28.*s,GOLD,u,u*0.8)
		"snow","soil":
			var ci=vfx.item_for(c,true,"burst",3,1.0,1)
			var col=SOIL if k=="soil" else SNOW
			for i in 5:
				var sx=(i-2)*16.*size
				var sy=-10.-absf(sx)*0.22-18.*u
				vfx.quad(ci,p+Vector2(sx*(1.+u*0.6),sy),18.*size,14.*size,col,u,i)
		"drain":
			if not subject or subject.dead:return
			p=Vector2(subject.x,subject.y-38.)
			center=p
			var ri=vfx.item_for(c,true,"beam",1,1.0,1)
			for i in 3:
				var start=p+Vector2(74.*side,-12.+14.*i)
				var mid=p+Vector2(38.*side,-52.+24.*i)
				var t=clampf((u-i*.08)*1.5,0.,1.)
				if t<=0.:continue
				var spine=PackedVector2Array()
				for j in 7:
					var f=maxf(0.,t-(6-j)*.06)
					spine.append(start.lerp(mid,f).lerp(mid.lerp(p,f),f))
				vfx.ribbon(ri,spine,7.5,JADE,t,0.6)
			var hi=vfx.item_for(c,true,"spire",2,1.0,2)
			vfx.quad(hi,p,38.,44.,JADE,u,0.0)
	if TINT.has(k):
		var pulse=sin(PI*u)*.53 if k=="drain" else .8*(1.-smoothstep(.04,.52,u))
		if k=="frost":
			# Short reflection on the guard followed by a cooler pulse at ground level.
			pulse=.58*(1.-smoothstep(.025,.19,u))+.28*smoothstep(.08,.21,u)*(1.-smoothstep(.24,.63,u))
		game.spell_lights.cast(center,TINT[k],pulse*size)
	if value>=56 and size>.7 and k!="rend" and u<.86:
		game.ui.number(c,center-Vector2(22.,36.+32.*u),str(value),1.-u/.86)
