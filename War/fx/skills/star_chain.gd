extends "res://fx/skills/brush.gd"
const ShaderFX=preload("res://fx/skills/shared/shader_fx.gd")
const VIOLET=Color("7b42ff")
const PINK=Color("f280ff")
const ICE=Color("80faff")
const SUN=Color("ffe998")
const FIRE=.96
const HIT=1.34
const DELAYS=[0.,.072,.148]
var vfx=ShaderFX.new()
var source=Vector2.ZERO
var gem=Vector2.ZERO
var marks=PackedVector2Array()
var feet=PackedVector2Array()

func _ready():
	if not glow_map:prepare_glow()
	rear.name="Ground"
	front.name="Flashes"
	rear.z_index=-40
	front.z_index=40
	add_child(rear)
	add_child(front)
	rear.draw.connect(_draw_pass.bind(rear,false))
	front.draw.connect(_draw_pass.bind(front,true))

func _exit_tree():
	vfx.release()

func _draw_pass(layer,over):
	if over:vfx.clear_front()
	else:vfx.clear_back()
	paint(layer,over)

func lightning(c,a:Vector2,b:Vector2,t:float,key:int,weight=1.):
	if t<0. or t>.57 or a.distance_to(b)<4.:return
	var u=clampf(t/.57,0.,1.)
	var bi=vfx.item_for(c,true,"beam",0,1.0,1)
	vfx.beam(bi,a,b,34.*weight,VIOLET if key%2 else PINK,u)
	var mid=a.lerp(b,0.5)+((b-a).normalized().orthogonal()*(18. if key%2 else -18.))
	vfx.beam(bi,a.lerp(b,0.28),mid,18.*weight,ICE,u)

func flight(f:float):
	return source.lerp(marks[0],f)-Vector2(0,56*sin(f*PI))

func impact(c,p:Vector2,t:float,k:int):
	if t<0. or t>.83:return
	var u=clampf(t/.83,0.,1.)
	var bi=vfx.item_for(c,true,"burst",2,1.0,2)
	vfx.quad(bi,p,92.,92.,PINK if k%2 else VIOLET,u,float(k)*0.8)
	vfx.spark(c,true,p,108.,ICE,u,-.19+u*.6)
	for i in 8:
		var d=Vector2.from_angle(i*2.4+k*.62)
		var q=p+d*(44.+noise(i)*98.)*(1.-exp(-t*5.5))+Vector2(0.,t*t*98.)
		vfx.shard(c,true,q,22.,6.5,[SUN,PINK,ICE][i%3],u,d.angle())

func paint(c,over):
	if marks.size()!=3:return
	var t=clock
	var charge=smoothstep(.22,.9,t)*(1.-smoothstep(FIRE,FIRE+.22,t))
	if not over:
		shadow(c,feet[0],123.)
		var gi=vfx.item_for(c,false,"quake",4,0.0,-2)
		for i in 3:
			shadow(c,feet[i+1],95.)
			var dt=t-HIT-DELAYS[i]
			if dt>=0. and dt<.65:
				vfx.quad(gi,feet[i+1],145.,46.,VIOLET,dt/.65,0.0)
		if charge>.01:
			vfx.quad(gi,feet[0],175.,52.,ICE,clampf((t-.22)/.9,0.,1.),0.0)
		return
	cast(c,t,charge)
	if t>=FIRE and t<HIT+.32:comet_path(c,t,(t-FIRE)/(HIT-FIRE))
	var origin=source.lerp(gem,smoothstep(1.1,HIT,t))
	lightning(c,origin,marks[0],t-HIT,3,.79)
	for i in [1,2]:lightning(c,marks[0],marks[i],t-HIT-DELAYS[i],i)
	for i in 3:impact(c,marks[i],t-HIT-DELAYS[i],i)

func cast(c,t,charge):
	if charge>.001:
		var core=gem if t<FIRE else source
		var u=clampf(1.-charge,0.,1.)
		var oi=vfx.item_for(c,true,"lance",3,1.0,2)
		vfx.quad(oi,core,104.*charge,104.*charge,PINK,clampf(charge,0.,1.),t*2.6)
		vfx.spark(c,true,core,82.*charge,ICE,u,t)

func comet_path(c,t,f):
	if f<0. or f>=1.8:return
	var u=clampf(f/1.8,0.,1.)
	var spine=PackedVector2Array()
	for j in 13:spine.append(flight(clampf(f-(12-j)*.052,0.,1.)))
	var bi=vfx.item_for(c,true,"beam",2,1.0,0)
	vfx.ribbon(bi,spine,28.,VIOLET,u,0.72)
	vfx.ribbon(bi,spine,14.,PINK,u,0.72)
	var oi=vfx.item_for(c,true,"lance",2,1.0,2)
	vfx.quad(oi,spine[-1],68.,68.,ICE,u,t*6.)
