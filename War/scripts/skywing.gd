extends Node2D
# The root sits on the lane. Every bone is posed from the same battle clock,
# so camera scrolling, pause and replay never restart the hover.
const FOOT_Y=580.
const DEPTH=100+2*int(FOOT_Y)

# Reserve a small gap around the tower for the relative z of live rig parts.
# A whole soldier crosses the plinth together, including its weapon.
static func lane_depth(y:float)->int:
	return 100+2*int(y)+(-32 if y<FOOT_Y else 32)
const SOCKET=Vector2(0,-120)
const CHARGE=.10
const BLUE=Color("31daff")
const RED=Color("ff5035")
const SURFACE=preload("res://fx/crystal.gdshader")
@onready var plinth:Bone2D=$Skeleton2D/Plinth
@onready var heart:Bone2D=$Skeleton2D/Heart
@onready var wing:Bone2D=$Skeleton2D/Wing
@onready var pennant:Bone2D=$Skeleton2D/Pennant
@onready var fx:Node2D=$Radiance
var surface=ShaderMaterial.new()
var tint=BLUE
var time=0.
var shot=-10.
var hurt=-10.
var power=0.
var reveal=0.
var flash=0.

func _ready():
	z_index=DEPTH
	surface.shader=SURFACE
	for joint in [plinth,heart,wing,pennant]:
		joint.get_node("Art").material=surface
	fx.draw.connect(draw_glow)

func reset(team:int):
	show()
	scale.x=1. if team==0 else -1.
	tint=BLUE if team==0 else RED
	surface.set_shader_parameter("enemy",float(team))
	shot=-10.
	hurt=-10.
	pose(0.)

func covers(world_point:Vector2)->bool:
	if not visible or absf(world_point.x-position.x)>165.:return false
	var screen_point=get_parent().to_global(world_point)
	for joint in [plinth,wing,pennant,heart]:
		if not joint.visible:continue
		var sprite:Sprite2D=joint.get_node("Art")
		var local=sprite.to_local(screen_point)
		if sprite.get_rect().has_point(local) and sprite.is_pixel_opaque(local):return true
	return false

func hit(clock:float):
	hurt=clock

func fire(clock:float)->Vector2:
	shot=clock
	# Projectiles live under the same camera as the terrain, in battle coordinates.
	return position+Vector2(0.,hover_y(clock+CHARGE))

# Spread volleys over the lower facets. Use the same clock at launch and impact.
func aim(clock:float,unit_id:int)->Vector2:
	return position+Vector2(float((unit_id*17)%43)-21.,hover_y(clock)+float((unit_id*31)%59)-15.)

func base_contact(attacker)->Vector2:
	# The stone occupies a smaller vertical interval than the whole walkable lane.
	var reach=clampf(absf(attacker.x-position.x)*.24,9.,32.)
	var row=clampf(attacker.y-position.y-46.,-106.,-19.)
	return position+Vector2(-attacker.dir*reach,row)

func hover_y(clock:float)->float:
	return heart.rest.origin.y+8.5*sin((clock-1.4)*TAU/2.85)

func pose(clock:float):
	if not visible:return
	time=clock
	var age=clock-shot
	var after=age-CHARGE
	var recoil=sin(clampf(after/.32,0.,1.)*PI)*exp(-maxf(0.,after)*6.)
	var impact=maxf(0.,time-hurt)
	flash=1.-smoothstep(0.,.24,impact)
	var rise=smoothstep(.22,1.35,time)
	reveal=smoothstep(.22,1.13,time)
	var lift=sin(PI*smoothstep(.78,1.68,time))
	var charge=smoothstep(0.,CHARGE,age)*(1.-smoothstep(0.,.26,after))
	power=maxf(charge,1.-smoothstep(.18,1.25,time))
	heart.visible=reveal>.001
	# Keep the growing lower tip above the socket even halfway through emergence.
	var gap=SOCKET.y-hover_y(time)-95.
	heart.position.y=SOCKET.y-95.*reveal-gap*rise-lift*13.-recoil*13.
	heart.scale=Vector2.ONE*maxf(.001,reveal*(1.-.065*charge+.074*recoil))
	wing.rotation=.27*(1.-rise)-.13*lift-.28*recoil+.025*sin(time*2.2)
	pennant.rotation=.045*sin(time*3.4)+.021*sin(time*6.1)-.14*recoil
	pennant.scale.x=.97+.03*sin(time*3.4+.5)
	plinth.position.x=-flash*3.*sin(impact*48.)
	surface.set_shader_parameter("hit",flash)
	surface.set_shader_parameter("energy",power)
	fx.queue_redraw()

func halo(at:Vector2,r:float,strength:float):
	for i in 7:
		fx.draw_circle(at,r*(1.-i*.12),Color(tint,.055*strength))

func star(at:Vector2,r:float,alpha:float):
	var up=Vector2.UP*r
	var right=Vector2.RIGHT*r*.58
	fx.draw_line(at-up,at+up,Color(tint,alpha),2.,true)
	fx.draw_line(at-right,at+right,Color(Color.WHITE,alpha),1.4,true)
	fx.draw_circle(at,r*.19,Color(Color.WHITE,alpha))

func draw_glow():
	var center=heart.position
	var pulse=.5+.5*sin(time*TAU/2.85)
	var age=time-shot
	var blast=clampf((age-CHARGE)/.28,0.,1.)
	fx.draw_set_transform(SOCKET,0.,Vector2(1.,.23))
	halo(Vector2.ZERO,56.+power*22.,.9+power)
	fx.draw_arc(Vector2.ZERO,32.+pulse*4.,0.,TAU,36,Color(tint,.6),2.,true)
	fx.draw_set_transform(Vector2.ZERO)
	if not heart.visible:return
	halo(center,64.+power*26.,(.25+.1*pulse+power)*reveal)
	# Light travels up from the socket, leaving the air gap visible at rest.
	for i in 8:
		var t=fposmod(time*(.51+.06*(i%3))+i*.381,1.)
		var p=SOCKET.lerp(center,t)
		p.x=sin(i*2.4+time*.86)*(17.+t*55.)
		star(p,(2.6+power*2.)*(1.+.2*(i%3)),sin(PI*t)*(.48+.48*power))
	if power>.01:
		star(center,8.+power*26.,power)
	if blast>0. and blast<1.:
		var fade=1.-blast
		var radius=18.+82.*(1.-fade*fade)
		fx.draw_arc(center,radius,0.,TAU,56,Color(tint,fade*.84),3.*fade+.6,true)
		for i in 10:
			var ray=Vector2.from_angle(TAU*i/10.)
			fx.draw_line(center+ray*radius*.75,center+ray*(radius+24.*fade),Color(Color.WHITE,fade),1.8,true)

static func projectile(canvas:Node2D,origin:Vector2,target:Vector2,age:float,duration:float,blue:bool)->Vector2:
	var t=clampf((age-CHARGE)/maxf(.01,duration-CHARGE),0.,1.)
	var color=BLUE if blue else RED
	var head=origin.lerp(target,t)
	if t<=0.:return head
	var trail=origin.lerp(target,maxf(0.,t-.36))
	var ray=head-trail
	for i in 3:
		var width=[17.,8.,3.][i]
		var ink=[Color(color,.2),Color(color,.86),Color.WHITE][i]
		canvas.draw_line(trail+ray*(i*.08),head,ink,width,true)
	canvas.draw_circle(head,17.,Color(color,.33))
	canvas.draw_circle(head,10.,color)
	canvas.draw_circle(head,6.,Color.WHITE)
	return head
