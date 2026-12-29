extends "res://fx/skills/brush.gd"

# Shader-driven 2.5D field skills. Progress `u` rides in vertex COLOR.a so
# pause, slow-mo, 2x speed, timeline scrubbing, mirroring and pooling stay exact.
const Poses=preload("res://scripts/poses.gd")
const Catalog=preload("res://scripts/character_catalog.gd")
const WindFeather=preload("res://fx/skills/wind_feather.gd")
const ShaderFX=preload("res://fx/skills/shared/shader_fx.gd")
var feathers=WindFeather.new()
var vfx=ShaderFX.new()

const ICE=Color("63faff")
const BLUE=Color("1870f5")
const DEEP_BLUE=Color("122a6d")
const PEARL=Color("fffced")
const GOLD=Color("ffdc69")
const AMBER=Color("ff7626")
const HONEY=Color("c84314")
const MINT=Color("64ffc0")
const JADE=Color("02987d")
const VIOLET=Color("8c38f5")
const PINK=Color("ff88ff")
const INK=Color("221139")
const RED=Color("f42920")
const HOT=Color("ff7922")
var spring=false
var crowded=false
var lights

func _exit_tree():
	feathers.release()
	vfx.release()

func shine(p:Vector2,tint:Color,strength:float):
	if lights:lights.cast(p,tint,strength)

func fx_glint(c,front:bool,p:Vector2,r:float,col:Color,u:float,angle:float=0.):
	vfx.spark(c,front,p,r*1.9,col,u,angle,1.0,1.0,3)

func glint(c,p:Vector2,r:float,col:Color,a:float,angle:float=0.):
	if a<.006:return
	vfx.spark(c,true,p,r*1.9,col,clampf(1.-a,0.02,0.95),angle,1.0,1.0,3)

func fx_shard(c,front:bool,p:Vector2,v:Vector2,half_w:float,col:Color,u:float):
	if v.length_squared()<1. or half_w<.25:return
	vfx.shard(c,front,p,v.length()*1.75,half_w,col,u,v.angle(),1)

func windup(c,id:int,p:Vector2,d:int,u:float,empowered:bool):
	if u<=0. or u>1. or (crowded and not empowered):return
	var r=smoothstep(0.,.88,u)
	match id:
		4:
			if not empowered:return
			var ci=vfx.item_for(c,true,"lance",3,1.0,1)
			vfx.quad(ci,p+Vector2(-d*14.,-22.),32.*r,22.*r,AMBER,u,0.0,float(d))
		5:
			var draw_back=smoothstep(.02,.60,u)*(1.-smoothstep(.64,1.,u))
			var thrust=smoothstep(.64,1.,u)
			var tip=Vector2(60.,-53.)
			tip+=Vector2(-12.,11.)*draw_back+Vector2(31.,8.)*thrust if empowered else Vector2(-19.,-10.)*draw_back+Vector2(26.,17.)*thrust
			var q=p+Vector2(d*tip.x,tip.y)
			var ci=vfx.item_for(c,true,"lance",3,1.0,2)
			vfx.quad(ci,q,(34. if empowered else 22.)*r,(34. if empowered else 22.)*r,ICE,u,u*1.8)
			if empowered:
				for i in 3:
					var v=Vector2.from_angle(i*TAU/3.+u*2.8)
					fx_shard(c,true,q+v*(8.+20.*(1.-u)),v*7.,3.4,BLUE,1.-u*0.65)
		6:
			WindFeather.draw_bow(self,c,p,d,u,empowered,false)
		7:
			if empowered:
				var q=p+Vector2(d*15.,-46.)
				var ci=vfx.item_for(c,true,"lance",3,1.0,2)
				vfx.quad(ci,q,28.*r,28.*r,PINK,u,u*2.2)
				var bi=vfx.item_for(c,true,"beam",3,1.0,1)
				vfx.beam(bi,q-Vector2(d*56.,0.),q,6.5*r,VIOLET,1.-u*0.5)
		8:
			var ci=vfx.item_for(c,true,"lance",3,1.0,2)
			vfx.quad(ci,p+Vector2(d*30.,-58.),26.*r,26.*r,MINT,u,u*2.0)
		9:
			if not empowered:return
			var q=p+Vector2(d*36.,-7.)
			var ci=vfx.item_for(c,true,"lance",3,1.0,2)
			vfx.quad(ci,q,68.*r,22.*r,GOLD,u,0.0)

func paint_skill(c,kind:String,p:Vector2,q:Vector2,age:float,duration:float,d:int,tier:int,height:float,ground=false):
	if age<0. or age>=duration:return
	var u=age/duration
	var mid=q-Vector2(0.,height*.47)
	match kind:
		"stomp":glacier(c,q,u,ground)
		"bloom":blossom(c,p,q,d,u,height,ground)
		"blink":veil(c,p,q,d,u,ground)
		"pinions":WindFeather.burst(self,c,mid,d,u,ground,q.y)
		"club":club(c,p,mid,q.y,d,u,tier,ground)
		"lance":lance(c,p,mid,q.y,d,u,tier>0,ground)
		"knife":knife(c,mid,q.y,d,u,tier>0,ground)
		"tusk":tusk(c,mid,q.y,d,u,tier>0,ground)
		"arrow","seed":
			if not ground:missile(c,p,mid,d,u,tier,kind=="seed")
		"feather","bud":
			if not ground:leaves(c,mid,d,u,kind=="bud")

# 04 雪球鼠: amber pack-smash broad crescent + ground dust wake + flying ember chips.
func club(c,p,q,feet_y,d,u,tier,ground):
	var s=1.+tier*.055
	var col=GOLD if tier>=2 else AMBER
	if ground:
		var gi=vfx.item_for(c,false,"quake",5,0.0,-2)
		vfx.quad(gi,Vector2(q.x,feet_y),56.*s,16.*s,col,u,0.0,float(d))
		if not crowded:
			var bi=vfx.item_for(c,false,"slash",0,-1.0,-1)
			vfx.quad(bi,q-Vector2(d*8.,4.),54.*s,44.*s,HONEY,u,-0.12*d,float(d))
		return
	var fi=vfx.item_for(c,true,"slash",0,1.0,2)
	vfx.quad(fi,q-Vector2(d*6.,4.),58.*s,46.*s,col,u,-0.12*d,float(d))
	if tier>0:
		var pop=1.-smoothstep(.04,.54,u)
		fx_glint(c,true,q,22.*s,GOLD,u,.56+u)
		shine(q,AMBER,pop*.42)
	if crowded:return
	for i in 5:
		var v=Vector2.from_angle(i*1.257+0.3)*Vector2(d,1.)
		var tip=q+v*(12.+32.*(1.-pow(1.-u,3.)))+Vector2(0.,19.*u*u)
		fx_shard(c,i%2==0,tip,v*8.,3.2,AMBER if i%2 else GOLD,u)
	for i in tier:
		var f=u-i*.036
		if f<=0.:continue
		var up=p+Vector2(d*(-22.+9.*i),-14.-24.*f)
		fx_glint(c,true,up,7.,GOLD if i<3 else AMBER,clampf(f*1.4,0.,1.),u*2.)

# 05 冰角鹿枪兵: directional sapphire piercing lance with 2.5D wrapped helix & floor frost wake!
func lance(c,p,q,feet_y,d,u,breaker,ground):
	var root=p+Vector2(d*(86. if breaker else 78.),-34.+6.*smoothstep(0.,.25,u))
	var v=(q-root).normalized()
	if v==Vector2.ZERO:v=Vector2(d,0.)
	var h=1.34 if breaker else 1.0
	var tilt=v.angle()
	var center=root.lerp(q,0.68)+v*(14.*h)
	var a=1.-smoothstep(.08,.74,u)
	if ground:
		var gi=vfx.item_for(c,false,"quake",5,0.0,-2)
		vfx.quad(gi,Vector2(q.x+d*18.,feet_y),98.*h,24.*h,ICE,u,0.0,float(d))
		if not crowded:
			var bi=vfx.item_for(c,false,"lance",0,-1.0,-1)
			vfx.quad(bi,center,96.*h,56.*h,BLUE,u,tilt,1.0)
			for i in 4:
				var dir=Vector2.from_angle(i*1.9+0.8)*Vector2(d,1.)
				var pos=q+dir*(18.+38.*(1.-pow(1.-u,3.)))+Vector2(0.,-16.*u)
				fx_shard(c,false,pos,dir*10.,4.2*h,BLUE,u)
		return
	var fi=vfx.item_for(c,true,"lance",0,1.0,2)
	vfx.quad(fi,center,102.*h,58.*h,ICE,u,tilt,1.0)
	fx_glint(c,true,root,12.,ICE,u,.2+u)
	fx_glint(c,true,q,26.*h,ICE,u,.34)
	shine(q,ICE,.58*a)
	if crowded:return
	var count=10 if breaker else 6
	for i in count:
		var dir=Vector2.from_angle(i*2.4+0.3)
		var pos=q+dir*(22.+34.*noise(i+1))*h*(1.-pow(1.-u,3.))+Vector2(0.,34.*u*u-12.*u)
		fx_shard(c,true,pos,dir.rotated(u*2.1)*(7.+6.*noise(i))*h,4.2*h,ICE if i%2 else BLUE,u)

# 06 雪兔弓手 / 08 铃兰灵羊 projectiles (ribbon already uses wind_feather.gdshader!)
func missile(c,p,q,d,u,tier,seed):
	var bow=p+Vector2(d*(46. if seed else 29.),-55. if seed else -38.)
	var peak=[47.,55.,112.,16.][tier] if not seed else 28.
	peak*=clampf(bow.distance_to(q)/142.,.19,1.)
	if not seed and (not crowded or tier>0):
		feathers.ribbon(c,bow,q,peak,u,tier)
	var tip=bow.lerp(q,u)-Vector2(0.,peak*sin(PI*u))
	var flight=q-bow-Vector2(0.,peak*PI*cos(u*PI))
	var v=flight.normalized() if flight.length_squared()>.1 else Vector2(d,0)
	var outer=JADE if seed or tier!=2 else HONEY
	var inner=GOLD if tier==2 or seed else MINT
	if u<0.42:
		fx_glint(c,true,bow,13.,inner,u/0.42,u*5.)
	missile_art(c,tip,v,tier,seed,u,inner,outer)
	if not crowded and (tier or seed):
		for i in 3:
			var f=maxf(0.,u-.065*i-.045)
			var at=bow.lerp(q,f)-Vector2(0.,peak*sin(PI*f))
			at+=v.orthogonal()*(4.+i)*sin(i*1.43+u*7.)
			fx_glint(c,true,at,5.-i*.6,PEARL,0.2+i*0.18,u*TAU+i)
		shine(tip,inner,.26)

func missile_art(c,tip,v,tier,seed,u,inner,outer):
	if seed:
		var bi=vfx.item_for(c,true,"beam",2,1.0,0)
		vfx.beam(bi,tip-v*64.,tip,7.5,MINT,0.25)
		var oi=vfx.item_for(c,true,"lance",2,1.0,2)
		vfx.quad(oi,tip,16.,16.,GOLD,u,v.angle())
		return
	var bi=vfx.item_for(c,true,"beam",2,1.0,0)
	vfx.beam(bi,tip-v*42.,tip+v*4.,6.2 if tier>0 else 4.5,outer,0.22)
	var oi=vfx.item_for(c,true,"lance",2,1.0,2)
	vfx.quad(oi,tip,12.,9.,inner,u,v.angle())
	fx_shard(c,true,tip+v*5.,v*10.,3.8,inner,0.28)

func leaves(c,p,d,u,seed):
	var col=GOLD if seed else MINT
	fx_glint(c,true,p,18.,col,u,.12)
	if crowded:return
	for i in 6:
		var v=Vector2.from_angle(i*2.4)*Vector2(d,1.)
		var q=p+v*(19.+22.*noise(i+4))*(1.-pow(1.-u,3.))+Vector2(0.,28.*u*u-20.*u)
		fx_shard(c,true,q,v.rotated(u*3.0)*9.,(3.8 if seed else 2.6),col if i%2 else JADE,u)

# 07 暗影鼬: swirling violet phase-rift portals + void speed streams + crossed dagger eye!
func veil(c,p,q,d,u,ground):
	var a=1.-smoothstep(.11,.92,u)
	if ground:
		var gi=vfx.item_for(c,false,"quake",1,0.0,-2)
		vfx.quad(gi,p,66.,19.,VIOLET,u,0.0)
		vfx.quad(gi,q,68.,20.,PINK,u,0.0)
		var coat=Catalog.SETS[7].battle
		var spec=Poses.COMPANY[7]
		var scale_ratio=75./(600.*spec.scale)
		for i in 3:
			var center=p.lerp(q,.10+i*.29+.10*u)
			c.draw_set_transform(center,0.,Vector2(d,1.))
			var index=Poses.SPECIAL+2+i*4
			var src=Rect2(Vector2i(index%Poses.COLS,floori(float(index)/Poses.COLS))*spec.cell,spec.cell)
			var ghost=Rect2(-spec.origin*scale_ratio,Vector2(spec.cell)*scale_ratio)
			c.draw_texture_rect_region(coat,Rect2(ghost.position+Vector2(4.,-2.),ghost.size),src,Color(.92,.27,1.,.65*a))
			c.draw_texture_rect_region(coat,ghost,src,Color(.16,.018,.32,.80*a))
			c.draw_set_transform(Vector2.ZERO)
		return
	var span=q-p
	var bi=vfx.item_for(c,true,"beam",3,1.0,1)
	for i in 4:
		var hy=14.+noise(i+6.)*44.
		var finish=q-Vector2(span.normalized().x*noise(i)*48.,hy)
		var from=finish-span*(.52+.42*noise(i+4))
		vfx.beam(bi,from,finish,8.5-i*1.1,VIOLET if i%2 else PINK,u)
	for i in 8:
		var q0=p.lerp(q,noise(i+1.))
		var dir=Vector2(d*.65,-1.).rotated(.55*(noise(i+8.)-.5))
		var f=fposmod(i*.615+u*.71,1.)
		fx_shard(c,true,q0+dir*(12.+56.*f),dir*9.,3.8,VIOLET if i%2 else PINK,f)
	var tip=q+Vector2(11.*d,-45.)
	shine(tip,PINK,a*.56)
	fx_glint(c,true,tip,18.,PINK,u,u)

func knife(c,q,feet_y,d,u,first,ground):
	var s=1.18 if first else .86
	if ground:
		var gi=vfx.item_for(c,false,"slash",3,0.0,-2)
		vfx.quad(gi,Vector2(q.x,feet_y),72.*s,19.*s,VIOLET,u,0.0,float(d))
		if first and not crowded:
			var bi=vfx.item_for(c,false,"slash",3,-1.0,-1)
			vfx.quad(bi,q,76.*s,60.*s,VIOLET,u,0.0,float(d))
		return
	var fi=vfx.item_for(c,true,"slash",3 if first else 0,1.0,2)
	vfx.quad(fi,q,82.*s,66.*s,VIOLET,u,0.0,float(d))
	shine(q,PINK,(1.-smoothstep(.05,.76,u))*.46)
	if first and not crowded:
		for i in 6:
			var v=Vector2.from_angle(i*2.4+0.4)
			var at=q+v*(30.+26.*noise(i))*(1.-pow(1.-u,3.))
			fx_shard(c,true,at,v*8.,3.2,PINK if i%2 else VIOLET,u)

# 08 铃兰灵羊: botanical rune floor ring + 2.5D ascending helix wrapping body + blooming lily crest!
func blossom(c,p,q,d,u,height,ground):
	var a=1.-smoothstep(.41,1.,u)
	var radius=clampf(height*.58,36.,58.)
	if ground:
		var gi=vfx.item_for(c,false,"quake",2,0.0,-2)
		vfx.quad(gi,q-Vector2(0,2.),radius*1.55,radius*.48,MINT,u,0.0)
		if not crowded:
			var hi=vfx.item_for(c,false,"spire",2,-1.0,-1)
			vfx.quad(hi,q-Vector2(0.,height*.48),radius*1.12,height*.58,JADE,u,0.0)
		return
	var tip=p+Vector2(39.*d,-74.)
	var center=q-Vector2(0.,height*.55+u*16.)
	if u<.34 and not crowded:
		var f=u/.34
		var spine=PackedVector2Array()
		for i in 10:
			var st=minf(f,float(i)/9.)
			spine.append(tip.lerp(center,st)-Vector2(0.,58.*sin(st*PI)))
		var bi=vfx.item_for(c,true,"beam",1,1.0,1)
		vfx.ribbon(bi,spine,8.5*(1.-f*0.4),MINT,f,0.6)
	var hi=vfx.item_for(c,true,"spire",2,1.0,1)
	vfx.quad(hi,q-Vector2(0.,height*.48),radius*1.14,height*.58,MINT,u,0.0)
	shine(center,MINT,.46*a)
	if u>0.06:
		var li=vfx.item_for(c,true,"spire",3,1.0,3)
		vfx.quad(li,center-Vector2(0.,height*.44+8.+u*22.),28.,28.,MINT,clampf((u-0.06)/0.94,0.,1.),u*0.8)
	if crowded:return
	for i in 8:
		var f=fposmod(u+i*.617,1.)
		var pos=q+Vector2((.66+.55*noise(i))*(radius if i%2 else -radius)+sin(i*.7+f*4.)*8.,-height*1.32*f)
		fx_glint(c,i%2==0,pos,5.5,GOLD if i%2 else PEARL,f,i+u)

# 09 冰川巨象: heavy twin tusk gore + seismic glacier fissure & 2.5D faceted ice teeth!
func tusk(c,p,feet_y,d,u,siege,ground):
	var s=1.24 if siege else 1.0
	if ground:
		var gi=vfx.item_for(c,false,"quake",5,0.0,-2)
		vfx.quad(gi,Vector2(p.x,feet_y),68.*s,19.*s,ICE,u,0.0,float(d))
		if not crowded:
			var bi=vfx.item_for(c,false,"slash",4,-1.0,-1)
			vfx.quad(bi,p-Vector2(d*14.,6.),68.*s,54.*s,BLUE,u,-0.1*d,float(d))
		return
	var fi=vfx.item_for(c,true,"slash",4,1.0,2)
	vfx.quad(fi,p-Vector2(d*12.,6.),72.*s,58.*s,ICE,u,-0.1*d,float(d))
	fx_glint(c,true,p,24.*s,GOLD,u,.51)
	shine(p,ICE,(1.-smoothstep(.13,.86,u))*.52)
	for i in (8 if siege else 5):
		var v=Vector2(d*(0.3+noise(i)*0.7),-0.35-noise(i*3.)*0.65)
		var q=p+v*64.*(1.-pow(1.-u,3.))+Vector2(0.,58.*u*u)
		fx_shard(c,true,q,v*9.,4.2,GOLD if i%2 else ICE,u)

func glacier(c,q,u,ground):
	if ground:
		var gi=vfx.item_for(c,false,"quake",0,0.0,-2)
		vfx.quad(gi,q,148.,46.,AMBER if spring else ICE,u,0.0)
	else:
		var flash=1.-smoothstep(.06,.42,u)
		shine(q,GOLD,flash*.92)
		fx_glint(c,true,q-Vector2(0.,18.),52.,GOLD,u,.78)
	var si=vfx.item_for(c,not ground,"spire",0,-1.0 if ground else 1.0,-1 if ground else 1)
	var count=9
	for i in count:
		var v=Vector2.from_angle(i*TAU/count+.14)
		if (v.y<0.)!=ground:continue
		var lu=clampf((u-.04-.11*noise(i))*1.38,0.,1.)
		if lu<=0. or lu>=0.99:continue
		var base=q+v*Vector2(106.,34.)*(.78+noise(i+3.)*.32)
		var h=36.+noise(i+2.)*42.
		var w=16.+noise(i+4.)*8.
		vfx.quad(si,base-Vector2(0.,h*0.72),w,h,BLUE if ground else ICE,lu,v.x*0.28)
		if not crowded and not ground and lu>0.25:
			var piece=base+Vector2(v.x*48.*lu,-h*0.85-26.*sin(lu*PI))
			fx_shard(c,true,piece,Vector2.from_angle(lu*6.+i)*10.,4.5,ICE,lu)
