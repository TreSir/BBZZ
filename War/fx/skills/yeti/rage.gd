extends "res://fx/skills/brush.gd"
const ShaderFX=preload("res://fx/skills/shared/shader_fx.gd")
const BURST=1.46
const Yeti=preload("res://fx/skills/yeti/yeti_fx.gd")
var vfx=ShaderFX.new()
var foot=Vector2(800,592)
var coat=ShaderMaterial.new()
var flame=ColorRect.new()
var heat=0.
var burst=0.
var charge=0.
var settled=false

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
	coat.shader=preload("res://fx/skills/yeti/ignition.gdshader")
	flame.material=ShaderMaterial.new()
	flame.material.shader=preload("res://fx/skills/yeti/blaze.gdshader")
	flame.material.set_shader_parameter("atlas",preload("res://fx/skills/yeti/yeti_elements.jpg"))
	flame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flame.z_index=-12
	add_child(flame)

func _exit_tree():
	vfx.release()

func _draw_pass(layer,over):
	if over:vfx.clear_front()
	else:vfx.clear_back()
	paint(layer,over)

func sample(t:float):
	var dt=t-BURST
	var idle_fire=foot==Vector2.ZERO and dt>1.15
	coat.set_shader_parameter("ground",to_global(foot).y)
	if idle_fire and settled:
		flame.material.set_shader_parameter("clock",t)
		coat.set_shader_parameter("clock",t)
		return
	settled=idle_fire
	super(t)
	heat=smoothstep(-.105,.135,dt)
	burst=exp(-maxf(dt,0.)*3.2)*smoothstep(-.09,.012,dt)
	charge=smoothstep(.27,1.17,t)*(1.-smoothstep(-.04,.21,dt))
	flame.visible=heat>.001
	flame.size=Vector2(500+burst*273.,454+burst*173.)
	flame.position=foot-Vector2(flame.size.x*.5,flame.size.y-40)
	flame.material.set_shader_parameter("clock",t)
	flame.material.set_shader_parameter("energy",heat)
	flame.material.set_shader_parameter("burst",burst)
	coat.set_shader_parameter("height",365.*global_scale.y)
	coat.set_shader_parameter("chill",charge)
	coat.set_shader_parameter("progress",smoothstep(-.18,.16,dt))
	coat.set_shader_parameter("flash",burst*.92)
	coat.set_shader_parameter("clock",t)

# Only the residual fire follows the lunging torso. Keep the cracked ground
# and the initial eruption locked to the feet.
func follow_pose(actor):
	var frame=actor.art.frame-Yeti.Poses.ATTACK
	var offset=0.
	if frame>=0 and frame<Yeti.TORSO_X.size():
		offset=Yeti.TORSO_X[frame]*actor.s.dir*actor.grow/scale.x
	flame.position.x=foot.x-flame.size.x*.5+offset

func paint(c,over):
	if settled:return
	var dt=clock-BURST
	var p=foot
	var center=p-Vector2(0,165)
	var field=foot==Vector2.ZERO
	if not over and not field:shadow(c,p,191.)
	# A contracting belt of ice tracks a tilted plane around the body. Hand
	# each fragment to the far or near pass according to its signed depth.
	if charge>.005:
		var time=clampf((clock-.28)/1.18,0.,1.)
		var lift=smoothstep(.1,1.,time)
		var tighten=smoothstep(.59,1.,time)
		var radius=266.-154.*tighten
		var ring=vfx.item_for(c,over,Yeti.PRESSURE,3,1. if over else -1.,0)
		var at=p-Vector2(0.,38.+102.*lift)
		vfx.quad(ring,at,radius*1.45,radius*.56,Yeti.ink(false,charge),time,-.12)
		var bits=vfx.item_for(c,over,Yeti.MATTER,0,1. if over else -1.,1)
		for i in (7 if field else 11):
			var theta=i*2.4+time*3.7+time*time*1.9
			var depth=sin(theta)
			if (depth>=0.)!=over:continue
			var size=(19.+noise(i)*21.)*(1.+depth*.24)
			var pos=at+Vector2(cos(theta)*radius,depth*radius*.25+sin(i*12.+time*6.)*28.-cos(theta)*28.)
			vfx.quad(bits,pos,size*.58,size,Yeti.ink(false,charge),.32,theta*.6+i)
		if not over:
			var glow=vfx.item_for(c,false,Yeti.PRESSURE,1,-1.,-2)
			vfx.quad(glow,center,350.,320.,Yeti.ink(false,.58*charge),time)
	if dt<0.:return
	var u=clampf(dt/1.1,0.,1.)
	if not over and u<1.:
		var gi=vfx.item_for(c,false,Yeti.PRESSURE,0,0.,-3)
		vfx.quad(gi,p,405.,117.,Yeti.ink(true),u)
		var fire=vfx.item_for(c,false,Yeti.MATTER,0,-1.,-1)
		for s in [-1.,1.]:
			for j in (2 if field else 3):
				var phase=(u-.06*j)*1.22
				var at=p+Vector2(s*(98.+58.*j),-18.+14.*j)
				Yeti.column(vfx,fire,at,233.-58.*j,141.-25.*j,.19+.31*j,s,true,phase,1.,.2*j)
	if over and u<1.:
		var impact=vfx.item_for(c,true,Yeti.PRESSURE,2,1.,3)
		if dt<.30:vfx.quad(impact,center,443.,334.,Yeti.ink(true,.72),dt/.30)
		var dust=vfx.item_for(c,true,Yeti.MATTER,1,1.,0)
		var outward=1.-pow(1.-u,4.)
		for s in [-1.,1.]:
			vfx.quad(dust,p+Vector2(s*(54.+210.*outward),-17.),170.,65.+49.*outward,Yeti.ink(false,.87),u,0.,-s)
	if u<1.:
		Yeti.particles(vfx,c,p,352.,u,false,1.,10 if field else 22,over)
		Yeti.particles(vfx,c,p,414.,u,true,-1.,12 if field else 31,over)
	if heat>.01 and u<1.:
		var ring=vfx.item_for(c,over,Yeti.PRESSURE,3,1. if over else -1.,0)
		vfx.quad(ring,p-Vector2(0.,20.+208.*u),386.+54.*sin(PI*u),148.,Yeti.ink(true,1.-smoothstep(.15,.87,u)),u,.17)
