extends "res://fx/skills/fox_ink.gd"

# One timeline drives the rig, echoes and hit stop, including when scrubbing backwards.
const GO=.86
const TURN=1.005
const HIT=1.10
const START=Vector2(397,561)
const END=Vector2(1185,561)
const TARGET=Vector2(870,552)
const IMPACT=Vector2(873,466)
const SIZE=.416
const ECHO=preload("res://fx/skills/echo.gdshader")

@onready var hero=$Swordsman
@onready var mage=$Mage
@onready var anim=$Swordsman/AnimationPlayer
@onready var blade=hero.find_child("blade",true,false)
var joints=[]
var echoes=[]
var tip=Vector2.ZERO
var kick=Vector2.ZERO
var dim=0.

func _ready():
	super()
	mage.setup_battle(null)
	joints=hero.find_children("*","Bone2D",true,false)
	var parts=hero.find_children("*","Sprite2D",true,false)
	parts.sort_custom(func(a,b):return a.z_index<b.z_index)
	# Cache only the posed art, without extra rigs, animation players or viewports.
	for i in 5:
		var stamp=Node2D.new()
		add_child(stamp)
		stamp.z_index=-12+i
		stamp.material=ShaderMaterial.new()
		stamp.material.shader=ECHO
		var time=GO+i*.028
		set_hero(time)
		for part in parts:
			var art=Sprite2D.new()
			art.texture=part.texture
			art.region_enabled=true
			art.region_rect=part.region_rect
			art.region_filter_clip_enabled=true
			art.offset=part.offset
			art.centered=part.centered
			art.use_parent_material=true
			stamp.add_child(art)
			art.global_transform=part.global_transform
		echoes.append(stamp)

func clip(key:String,phase:float):
	if anim.assigned_animation!=key:
		anim.play(key)
		anim.pause()
	anim.seek(clampf(phase,0.,.9999)*anim.current_animation_length,true)

func set_hero(t):
	var run=clampf((t-GO)/(TURN-GO),0.,1.)
	var load_up=smoothstep(.28,.7,t)
	var turn=smoothstep(TURN-.027,TURN+.03,t)
	var x=lerpf(START.x-32.*load_up,END.x+52.,run)
	x-=52.*smoothstep(TURN,HIT,t)
	hero.position=Vector2(x,START.y-30.*sin(PI*run))
	hero.scale=Vector2(-SIZE if t>=TURN else SIZE,SIZE)
	var dt=t-HIT
	if t<.28 or dt>.79:
		clip("idle",fposmod(t*.4167,1.))
	elif t<.7:
		clip("idle",t*.4167)
		var rest=[]
		for bone in joints:rest.append(bone.transform)
		clip("dash",0.)
		for i in joints.size():joints[i].transform=rest[i].interpolate_with(joints[i].transform,load_up)
	elif t<TURN:
		clip("dash",.025*smoothstep(.7,GO,t)+.245*run)
	elif dt<0.:
		clip("dash",lerpf(.25,.5,(t-TURN)/(HIT-TURN)))
	else:
		clip("dash",.5+.10*smoothstep(.074,.31,dt)+.4*smoothstep(.31,.79,dt))
	hero.modulate=Color.WHITE.lerp(Color(1.72,.33,.28),sin(turn*PI)*.85)
	grip=to_local(blade.global_position)
	tip=to_local(blade.to_global(Vector2(372,-9)))

func sample(t:float):
	set_hero(t)
	for i in echoes.size():
		var age=(t-GO-.028*i)/(.44-.025*i)
		var stamp=echoes[i]
		stamp.visible=age>0. and age<1.
		if stamp.visible:
			stamp.position.x=-58.*age
			stamp.material.set_shader_parameter("age",age)
	var dt=t-HIT
	var hurt=clampf((dt-.041)/.48,0.,1.)
	var bounce=sin(PI*pow(hurt,.63))
	mage.pose("hurt" if dt>=0. and hurt<1. else "idle",hurt if dt>=0. and hurt<1. else fposmod(t/4.8,1.),4.1+t,0)
	mage.position=TARGET+Vector2(-96.*bounce,-36.*bounce)
	mage.rotation=-.32*bounce
	mage.scale=Vector2(-.306,.306)
	mage.modulate=Color.WHITE.lerp(Color(4.8,1.82,1.45),0. if dt<0. else 1.-smoothstep(.045,.18,dt))
	dim=.41*smoothstep(.33,.88,t)*(1.-smoothstep(1.15,1.91,t))
	kick=Vector2(-12.*cos(dt*79.),6.*sin(dt*91.))*(0. if dt<0. else exp(-dt*12.))
	super(t)
	sample_hit(dt,IMPACT)

func paint(c,over):
	var dt=clock-HIT
	var flight=clock-GO
	if not over:
		shadow(c,TARGET,130.)
		shadow(c,hero.position,131.)
		if flight>=0. and flight<.88:
			dust(c,START-Vector2(83,0),flight,1.,1.)
			dust(c,START+Vector2(152,0),flight-.038,1.,.65)
			dust(c,END+Vector2(52,0),flight-.15,-1.,.62)
			streams(c,flight,START,END)
		var power=smoothstep(.34,.79,clock)*(1.-smoothstep(.0,.33,flight))
		halo(c,hero.position-Vector2(0,87),Vector2(197,147),Color(BLOOD,power*.44))
		if dt>=0. and dt<.48:
			halo(c,IMPACT+Vector2(0,96),Vector2(360,39),Color(FIRE,.78*(1.-dt/.48)))
		return
	var charge=smoothstep(.38,.79,clock)*(1.-smoothstep(GO,GO+.06,clock))
	if charge>0.:
		var edge=grip.lerp(tip,smoothstep(.45,.84,clock))
		halo(c,edge,Vector2.ONE*70,Color(FIRE,charge*.83))
		star(c,edge,24.*charge,CORE,clock*3.5,.105)
		trail(c,edge,edge-Vector2(135,0),2.*charge,Color(FIRE,charge))
		for i in 13:
			var f=fposmod(clock*2.+noise(i),1.)
			var p=edge+Vector2.from_angle(i*2.4)*(1.-f)*93.
			trail(c,p,p+(p-edge)*.41,2.,Color(GOLD,sin(PI*f)*charge))
	if flight>=0. and clock<TURN+.05:
		var alpha=1.-smoothstep(TURN-.01,TURN+.05,clock)
		var p=hero.position-Vector2(-68,128)
		trail(c,p,p-Vector2(333,7),5.,Color(FIRE,alpha))
		trail(c,p,p-Vector2(170,3),1.9,Color(CORE,alpha))
	if clock>=TURN-.03 and dt<.39:
		var shine=smoothstep(TURN-.03,TURN+.047,clock)*(1.-smoothstep(.05,.39,dt))
		halo(c,grip,Vector2.ONE*76,Color(FIRE,.78*shine))
		halo(c,tip,Vector2.ONE*69,Color(FIRE,.85*shine))
		c.draw_line(grip,tip,Color(FIRE,shine*.86),8.,true)
		c.draw_line(grip,tip,Color(CORE,shine),2.7,true)
		star(c,grip,32.*shine,CORE,.38+dt*5.,.12)
	if dt>-.055 and dt<.59:cut(c,dt)