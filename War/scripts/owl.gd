extends Node2D
# Local units are pixels of the source painting. The staff pivots on its star.
const HEIGHT=830.
const GEM=Vector2(626,-612)
const PERIOD=4.8
const SPAWN=.84
const STAR=Color("ffe98c")
const VIOLET=Color("9760ff")
const ICE=Color("75ffff")
const PINK=Color("ff58e7")
@onready var player=$AnimationPlayer
@onready var staff=$Staff
@onready var root_bone=$Skeleton2D/Breast
var battle=false
var angle=0.
var light=0.
var entrance=1.
var assembly=[]
var cast_start=0.
var return_orbit=0.
var casting=false
var dropped=0.
var assembling=false

func _ready():
	for child in root_bone.get_children():assembly.append(child.get_node("Art"))
	$RearStars.draw.connect(draw_ring.bind($RearStars,false))
	$ForeStars.draw.connect(draw_ring.bind($ForeStars,true))
	$Staff/Gleam.draw.connect(draw_core)
	place_staff(0.,1.,0.)

func start_preview():
	entrance=0.
	player.seek(0.,true)
	update_magic(0.,0.,0.)

func _process(delta):
	if battle:return
	entrance=minf(1.,entrance+delta/1.14)
	if not player.is_playing():return
	var t=player.current_animation_position
	var clip=player.current_animation
	var progress=t/player.current_animation_length
	update_magic(t*TAU/PERIOD if clip=="idle" else 0.,progress if clip=="attack" else 0.,progress if clip=="fall" else 0.)

const COAT_CLOTH=preload("res://fx/coat_cloth.gdshader")
const OWL_TEX=Vector2(1536.0,1024.0)

func setup_battle(coat):
	battle=true
	set_process(false)
	player.pause()
	for art in assembly+[$Staff/Art]:
		if coat and (art.get_parent().name=="Cape" or art.get_parent().name=="Mantle"):
			var cm=coat.duplicate()
			cm.shader=COAT_CLOTH
			if art.get_parent().name=="Cape":
				cm.set_shader_parameter("uv_origin",Vector2(500.,570.)/OWL_TEX)
				cm.set_shader_parameter("uv_span",Vector2(475.,410.)/OWL_TEX)
				cm.set_shader_parameter("pin_axis",Vector2(-0.68,0.73))
				cm.set_shader_parameter("pin_start",0.12)
				cm.set_shader_parameter("pin_end",0.92)
				cm.set_shader_parameter("flow_amp",18.0)
				cm.set_shader_parameter("flutter_amp",8.5)
				cm.set_shader_parameter("wave_freq",5.2)
				cm.set_shader_parameter("wind_push",10.0)
				cm.set_shader_parameter("flow_dir",Vector2(-0.92,0.39))
				cm.set_shader_parameter("sheen_color",Color(0.84,0.72,1.0,1.0))
			else:
				cm.set_shader_parameter("uv_origin",Vector2(975.,125.)/OWL_TEX)
				cm.set_shader_parameter("uv_span",Vector2(440.,385.)/OWL_TEX)
				cm.set_shader_parameter("pin_axis",Vector2(0.0,1.0))
				cm.set_shader_parameter("pin_start",0.48)
				cm.set_shader_parameter("pin_end",0.96)
				cm.set_shader_parameter("flow_amp",8.0)
				cm.set_shader_parameter("flutter_amp",3.8)
				cm.set_shader_parameter("wave_freq",4.8)
				cm.set_shader_parameter("wind_push",3.0)
				cm.set_shader_parameter("flow_dir",Vector2(-0.96,0.28))
				cm.set_shader_parameter("sheen_strength",0.10)
				cm.set_shader_parameter("sheen_color",Color(1.0,0.88,0.52,1.0))
			art.material=cm
		else:
			art.material=coat

func pose(clip:String,t:float,age:float,seed_id:int):
	if player.assigned_animation!=clip:
		player.play(clip)
		player.pause()
	player.seek(t*player.current_animation_length,true)
	entrance=clampf(age/SPAWN,0.,1.)
	var orbit=age*TAU/PERIOD+seed_id*2.4
	if clip=="attack" and not casting:cast_start=wrapf(orbit,-PI,PI)
	casting=clip=="attack"
	if casting:
		# Unwrap the return arc to avoid crossing the ±PI seam mid-swing.
		if t<=.63:return_orbit=wrapf(orbit,-PI,PI)
		else:return_orbit+=wrapf(orbit-return_orbit,-PI,PI)
		orbit=cast_start*(1.-smoothstep(0.,.43,t))+return_orbit*smoothstep(.63,1.,t)
	update_magic(orbit,t if casting else 0.,t if clip=="fall" else 0.)

func update_magic(orbit,cast,fall):
	var call_staff=smoothstep(.03,.41,cast)*(1.-smoothstep(.64,.98,cast))
	var strike=smoothstep(.375,.49,cast)*(1.-smoothstep(.535,.78,cast))
	angle=orbit
	dropped=fall
	light=call_staff*.48+strike*.72
	var depth=sin(orbit)
	var front=maxf(-depth,0.)
	var tilt=.27*cos(orbit)+1.15*front*front
	var zoom=.69-.08*depth
	var core=Vector2(481*cos(orbit),-453-168*depth)+Vector2(12,-347).rotated(tilt)*zoom
	core=core.lerp(GEM+Vector2(-184,-115)*(1.-strike),call_staff)
	tilt=lerpf(tilt,-.17+strike*1.3,call_staff)
	var ground=smoothstep(.16,.83,fall)
	core=core.lerp(Vector2(325,-109),ground)
	tilt=lerpf(tilt,1.5,ground)
	var reveal=smoothstep(.28,.79,entrance)
	core=Vector2(0,-465).lerp(core,reveal)
	place_staff(tilt+(1.-reveal)*2.6,zoom*lerpf(.23,1.,reveal),depth)
	staff.position=core
	staff.modulate.a=reveal*(1.-ground*.6)
	if entrance<1. or assembling:
		assemble()
		assembling=entrance<1.
	$Staff/Gleam.queue_redraw()
	$RearStars.queue_redraw()
	$ForeStars.queue_redraw()

func place_staff(turn,zoom,depth):
	staff.rotation=turn
	staff.scale=Vector2.ONE*zoom
	# Change draw order only at the sides, never across a neighbouring unit.
	var layer=1 if depth>.001 and dropped==0. else 3
	if staff.get_index()!=layer:move_child(staff,layer)

func assemble():
	var center=Vector2(0,-476)
	for i in assembly.size():
		var art=assembly[i]
		var a=entrance
		var k=smoothstep(.27+.021*i,.69+.022*i,a)
		var swirl=i*2.4+a*4.6
		var distance=110.+360.*sin(PI*smoothstep(.03,.69,a))
		var source=center+Vector2(cos(swirl),.8*sin(swirl))*distance
		var kick=sin(PI*smoothstep(.76,.99,a))
		art.position=art.get_parent().transform.affine_inverse()*(source-root_bone.position).rotated(-root_bone.rotation)*(1.-k)
		art.rotation=(1.-k)*(1.7 if i%2 else -1.9)
		art.scale=Vector2.ONE*(.055+.945*k+.064*kick)
		art.modulate=Color(1.+(1.-k),1.+.46*(1.-k),1.+(1.-k)*2.,smoothstep(.23,.6,a))
	$Skeleton2D.visible=entrance>.19

static func spark(canvas,p,r,color):
	if r<.48 or color.a<.01:return
	var pts=PackedVector2Array()
	for j in 8:
		pts.append(p+Vector2.from_angle(j*PI*.25)*(r if j%2==0 else r*.32))
	canvas.draw_colored_polygon(pts,color)

# Reuse the same filaments in the crowd. Keep the two halves on opposite
# sides of the skeleton; only the three orbiting stars change position.
const ORBIT=preload("res://art/characters/02_星羽法师/动画/星轨.svg")

func draw_core():
	var canvas=$Staff/Gleam
	var glow=.24+.08*cos(angle*5.)+light
	if battle:
		var r=(43.+light*58.)*1.07
		canvas.draw_texture_rect_region(ORBIT,Rect2(-128,-128,256,256),Rect2(0,256,128,128),Color(1,1,1,glow))
		canvas.draw_texture_rect_region(ORBIT,Rect2(-r,-r,2.*r,2.*r),Rect2(128,256,64,64))
	else:
		for i in 4:canvas.draw_circle(Vector2.ZERO,126.-i*22,Color(VIOLET,glow*.20))
		spark(canvas,Vector2.ZERO,43.+light*58.,Color("fffaff"))
	if light>.3:canvas.draw_arc(Vector2.ZERO,60+light*96,0,TAU,32,Color(ICE,light*.68),6.,true)

func draw_ring(canvas,front):
	var fade=smoothstep(.53,.94,entrance)*(1.-smoothstep(0.,.46,dropped))
	if fade>.01:
		if battle:
			var y=-293. if front else -421.
			canvas.draw_texture_rect_region(ORBIT,Rect2(-512,y,1024,256),Rect2(0,128 if front else 0,512,128),Color(1,1,1,fade))
		else:
			var path=PackedVector2Array()
			var n=56
			for j in n+1:
				var t=PI*j/n+(PI if front else 0.)
				path.append(Vector2(463*cos(t),-229-124*sin(t)+32*cos(t)))
			canvas.draw_polyline(path,Color(VIOLET,.33*fade),16.,true)
			canvas.draw_polyline(path,Color("a6eaff",.86*fade),4.,true)
		for j in 3:
			var t=angle+j*TAU/3.+.55
			if (sin(t)<0.)!=front:continue
			var p=Vector2(463*cos(t),-229-124*sin(t)+32*cos(t))
			if battle:
				canvas.draw_texture_rect_region(ORBIT,Rect2(p-Vector2(33,33),Vector2(66,66)),Rect2(192,256,64,64),Color(1,1,1,fade))
			else:
				spark(canvas,p,31.,Color("fc9722",fade))
				spark(canvas,p,21.,Color(STAR,fade))
	if front and entrance<1.:draw_entrance(canvas)

func draw_entrance(canvas):
	var a=entrance
	var center=Vector2(0,-475)
	var gather=smoothstep(.31,.74,a)
	var pop=sin(PI*smoothstep(.61,.94,a))
	var fade=smoothstep(0.,.12,a)*(1.-smoothstep(.68,.97,a))
	# Keep the shard silhouette legible at infantry scale.
	var weight=2.15 if battle else 1.
	var count=14 if battle else 24
	if fade<.001:return
	for i in 2:
		var start=a*7.+i*PI
		var r=114.+330.*sin(PI*smoothstep(0.,.76,a))
		var tint=PINK if i else ICE
		canvas.draw_arc(center,r,start,start+1.7,20,Color(VIOLET,.43*fade),22.*weight,true)
		canvas.draw_arc(center,r,start,start+1.7,20,Color(tint,fade),6.*weight,true)
	for i in count:
		var t=2.4*i+a*4.6
		var radius=(110.+410.*sin(PI*smoothstep(.025,.74,a)))*(1.-gather*.65)
		var p=center+Vector2(cos(t),.8*sin(t))*radius*(.68+.16*(i%4))
		var hue=ICE if i%2 else PINK
		var size=(18.+9.*(i%4))*fade*weight
		if size<.65:continue
		var trail=Vector2(sin(t),-cos(t))*(92.+40.*sin(t*3.))
		var edge=Vector2.from_angle(t)*size*.73
		canvas.draw_colored_polygon([p-edge,p+trail,p+edge],Color(hue,.62*fade))
		var ring=PackedVector2Array()
		for j in 5:ring.append(p+Vector2.from_angle(j*PI*.5+t)*size*(1.28 if j%2 else .83))
		canvas.draw_colored_polygon(ring.slice(0,4),Color(VIOLET,.86*fade))
		canvas.draw_polyline(ring,Color(hue,fade),5.*weight,true)
		spark(canvas,p,size*.72,Color(Color.WHITE,fade))
	if a<.93:
		var size=50.+70.*sin(PI*a)+pop*210.+(38. if battle else 0.)
		for j in 4:canvas.draw_circle(center,size*(1.5-j*.25),Color(VIOLET,.14*fade))
		spark(canvas,center,size,Color(ICE,fade))
		spark(canvas,center,size*.77,Color(Color.WHITE,fade))
	if pop>.001:
		canvas.draw_arc(center,510.*smoothstep(.61,.94,a),0.,TAU,48,Color(ICE,pop*.8),11.*pop*weight,true)
		for j in 9:
			var d=Vector2.from_angle(j*TAU/9.+a)
			canvas.draw_line(center+d*240.,center+d*(255.+270.*pop),Color(STAR,.86*pop),6.*weight,true)
