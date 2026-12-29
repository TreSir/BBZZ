extends "res://fx/skills/brush.gd"
const ShaderFX=preload("res://fx/skills/shared/shader_fx.gd")
const INK=Color("1b1027")
const BLOOD=Color("9f0829")
const FIRE=Color("ff1639")
const GOLD=Color("ffb65d")
const CORE=Color("fffce1")
const DUST=Color("614868")
var vfx=ShaderFX.new()
var grip=Vector2.ZERO
var bloom=Node2D.new()
var impact_point=Vector2.ZERO
var since_hit=-1.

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
	add_child(bloom)
	bloom.z_index=41
	bloom.material=CanvasItemMaterial.new()
	bloom.material.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	bloom.draw.connect(light_pass)

func _exit_tree():
	vfx.release()

func _draw_pass(layer,over):
	if over:vfx.clear_front()
	else:vfx.clear_back()
	paint(layer,over)

func sample_hit(t,point):
	since_hit=t
	impact_point=point
	bloom.queue_redraw()

# Stylized ink-dust clouds rendered with burst_bloom style 3 (zero procedural polygons).
func dust(c,origin,age,dir,size):
	if age<0. or age>.74:return
	var u=clampf(age/.74,0.,1.)
	var ci=vfx.item_for(c,false,"burst",3,-1.0,-1)
	for i in 6:
		var spread=float(i)*0.18
		var swirl=noise(i+21.)
		var p=origin+Vector2(dir*(spread*140.-90.*noise(i+7.))*size*u,-(18.+swirl*58.)*size*u)
		var r=(32.+38.*noise(i+3.))*size
		vfx.quad(ci,p,r*1.15,r*0.88,DUST.lerp(INK,0.35*noise(i)),u,i*0.6)
	var qi=vfx.item_for(c,false,"quake",5,0.0,-2)
	vfx.quad(qi,origin,118.*size,28.*size,FIRE,u,0.0,float(dir))

func streams(c,age,origin,finish):
	if age<0. or age>.43:return
	var u=clampf(age/.43,0.,1.)
	var advance=clampf(age/.145,0.,1.)
	var head=lerpf(origin.x,finish.x+63.,advance)
	var length=maxf(12.,head-origin.x)
	var bi=vfx.item_for(c,false,"beam",3,-1.0,0)
	for i in 9:
		var h=noise(i)*138.+28.
		var p=Vector2(head-length*noise(i+13.)*.45,origin.y-h)
		var tail=p-Vector2(length*(.38+noise(i+5.)*.53),-14.+h*.09)
		vfx.beam(bi,tail,p,9.+14.*pow(noise(i+13.),2.),FIRE if i%3 else GOLD,u)

# 2.5D layered crimson-ink crescent cut (back pass wraps rear arc behind target).
func cut(c,dt,front_pass:bool=true):
	if dt<-.06 or dt>.59:return
	var u=clampf((dt+.06)/.65,0.,1.)
	if not front_pass:
		var bi=vfx.item_for(c,false,"slash",0,-1.0,-1)
		vfx.quad(bi,impact_point,255.,195.,BLOOD,u,0.28,-1.0)
		return
	var fi=vfx.item_for(c,true,"slash",0,1.0,2)
	vfx.quad(fi,impact_point,275.,210.,FIRE,u,0.28,-1.0)
	if dt>=0.:
		var fu=clampf(dt/.34,0.,1.)
		vfx.spark(c,true,impact_point,175.,FIRE,fu,-.64)
		vfx.spark(c,true,impact_point,125.,GOLD,fu,.17)
		for i in 16:
			var seed_v=noise(11.+i)
			var life=.24+.32*seed_v
			var f=dt/life
			if f>=1.:continue
			var v=Vector2.from_angle(PI+(noise(i*7.+2.73)-.5)*(5.2 if i%3==0 else 2.2))
			var p=(grip if i>=11 else impact_point)+v*(120.+noise(i+7.)*210.)*(1.-pow(1.-f,3.))+Vector2(0.,75.*f*f)
			vfx.shard(c,true,p,28.,6.5,FIRE.lerp(GOLD,noise(i*3.)),f,v.angle())

func light_pass():
	var dt=since_hit
	if dt<-.065 or dt>.39:return
	var a=smoothstep(-.065,.01,dt)*(1.-smoothstep(.055,.26,dt))
	halo(bloom,grip,Vector2(87,69),Color("ff612b",a*.8))
	halo(bloom,impact_point,Vector2(285,149),Color("ff1b10",.52*a))
	halo(bloom,impact_point,Vector2(112,105),Color("ffdfbb",a))
	halo(bloom,impact_point,Vector2(262,14),Color("ffb160",a))
