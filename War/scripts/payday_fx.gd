extends RefCounted
# All positions are in HUD coordinates. The simulation has already paid the
# full amount when this starts, including any gold spent during the flight.
const SOURCE=Vector2(800,102)
const COINS=Vector2(51,770)
const TROOPS=Vector2(49,855)
const GOLD=Color("ffb622")
const MINT=Color("65ffd0")
const WAVES=[0.,.35,.73]
const FLIGHT=.84
const END=2.52
# Relative time, gain and clip offset. Match the three waves and the last bounce.
const CLINKS=[
	[.42,-7.,.066],
	[FLIGHT,-4.,0.],[FLIGHT+.21,-5.,.066],
	[FLIGHT+.38,-6.,0.],
	[FLIGHT+.73,-2.,0.],[FLIGHT+.9,-5.,.066],[FLIGHT+1.13,-7.,.066]
]
var age=END
var gold=0
var food=0
var flights=[]
var halo=GradientTexture2D.new()
var gold_hit=0.
var food_hit=0.

func _init():
	halo.width=96
	halo.height=96
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)
	halo.gradient=Gradient.new()
	halo.gradient.offsets=PackedFloat32Array([0.,.22,.53,1.])
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.75),Color(1,1,1,.27),Color.TRANSPARENT])

func clear():
	age=END
	flights.clear()
	gold_hit=0.
	food_hit=0.

func collect(amount,slots):
	if amount<=0 and slots<=0:return
	var merge=age<.30
	gold=amount+(gold if merge else 0)
	food=slots+(food if merge else 0)
	clear()
	age=0.
	# Fixed low-discrepancy samples keep successive groups spread out without
	# consuming combat RNG. Larger paydays give a denser spray.
	if gold>0:
		var count=clampi(6+floori(gold/470.),6,11)
		for wave in WAVES.size():
			for j in count:
				var i=wave*count+j
				launch(i,WAVES[wave]+j*.023,false)
	if food>0:
		for j in clampi(ceili(food/14.),1,5):
			launch(38+j,(.55 if gold>0 else 0.)+j*.145,true)

func launch(i,delay,helmet):
	var fan=fposmod(i*.618+.31,1.)-.5
	var bend=fposmod(i*.414+.13,1.)-.5
	var dest=TROOPS if helmet else COINS
	var from=SOURCE+Vector2(fan*72.,0.)
	var a=Vector2(683.+fan*757.,254.+bend*228.)
	var b=Vector2(83.+bend*207.,215.+fan*334.)
	if helmet:
		a+=Vector2(-146,24)
		b+=Vector2(-35,135)
	flights.append({"delay":delay,"duration":FLIGHT+.16*(bend+.5)+(.09 if helmet else 0.),
		"start":from,"a":a,"b":b,"dest":dest,"helmet":helmet,"seed":i*2.39996,
		"size":18. if helmet else 15.+4.*sin(i*8.31)})

func advance(sfx,dt):
	if age>=END:return
	var old=age
	age+=dt
	if age>=END:
		clear()
		return
	if gold>0:
		# Reuse the original coin recording at natural speed. Quieter clinks
		# between the landings start after the initial impact of the clip.
		for cue in CLINKS:
			if old<cue[0] and age>=cue[0]:sfx.play("pay",cue[1],cue[2])
	gold_hit=0.
	food_hit=0.
	for c in flights:
		var since=age-c.delay-c.duration
		if since<0. or since>.26:continue
		var power=1.-smoothstep(0.,.26,since)
		if c.helmet:food_hit=maxf(food_hit,power)
		else:gold_hit=maxf(gold_hit,power)

func glow(ui,p,r,tint):
	ui.draw_texture_rect(halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,tint)

func glint(ui,p,r,tint):
	if r<.65:return
	glow(ui,p,r*2.,Color(tint,.45))
	var x=Vector2(r*.75,0)
	var y=Vector2(0,r*1.2)
	ui.draw_colored_polygon([p-y,p+(x-y)*.18,p+x,p+(x+y)*.18,p+y,p+(-x+y)*.18,p-x,p-(x+y)*.18],tint)

func point(c,u):
	# Fan out first, then accelerate into a tight vertical landing.
	var t=u*(.82+.18*u)
	return c.start.bezier_interpolate(c.a,c.b,c.dest,t)

func flight(ui,c,u):
	var p=point(c,u)
	var color=MINT if c.helmet else GOLD
	var r=c.size*(.58+.63*sin(u*PI))*(.4+.6*smoothstep(0.,.11,u))
	var path=PackedVector2Array()
	var light=PackedColorArray()
	var core=PackedColorArray()
	for i in 8:
		var f=i/7.
		path.append(point(c,u-(1.-f)*minf(u,.125)))
		light.append(Color(color,.49*f*f))
		core.append(Color(color.lightened(.77),.97*f*f))
	ui.draw_polyline_colors(path,light,12.,true)
	ui.draw_polyline_colors(path,core,3.5,true)
	glow(ui,p,r*2.15,Color(color,.67))
	var spin=c.seed+u*PI*3.
	var width=1. if c.helmet else .27+.73*absf(cos(spin))
	var angle=sin(spin*.53)*.36
	ui.draw_set_transform(p,angle,Vector2(width,1.))
	var tile=Rect2(-r,-r,2.*r,2.*r)
	var key="helmet" if c.helmet else "coin"
	var edge=tile
	edge.position+=Vector2(3.*sin(spin)/width,2.)
	ui.art(key,edge,Color("a5541a"))
	ui.art(key,tile)
	ui.draw_set_transform(Vector2.ZERO)
	var flicker=pow(maxf(0.,sin(spin*2.)),6.)
	glint(ui,p+Vector2(-r*width*.5,-r*.55),r*.78*flicker,Color("fffbd7"))
	var ember=path[2]+Vector2(14.*sin(c.seed+u*7.),10.*cos(c.seed))
	glint(ui,ember,5.*sin(PI*u),Color(color.lightened(.5),.87))

func impact(ui,p,tint,t):
	if t<0. or t>=.43:return
	var f=t/.43
	var ease=1.-(1.-f)*(1.-f)
	glow(ui,p,63.,Color(tint,.72*(1.-ease)))
	ui.draw_arc(p,13.+ease*32.,0,TAU,40,Color(tint.lightened(.58),1.-ease),3.,true)
	for i in 9:
		var ray=Vector2.from_angle(i*2.4)
		var tip=p+ray*(18.+ease*(18.+(i%4)*6.))
		glint(ui,tip,(4.+i%3)*sin(PI*f),Color("fff4ae",1.-f*f))

func source(ui):
	var p=SOURCE
	var tint=GOLD if gold>0 else MINT
	for wave in (WAVES if gold>0 else [0.]):
		var t=age-wave
		if t<0. or t>.46:continue
		var fade=1.-t/.46
		glow(ui,p,105.,Color(tint,.61*fade))
		for i in 11:
			var ray=Vector2.from_angle(.05+i*.304)
			var end=p+ray*(18.+(1.-fade)*(61.+(i%4)*21.))
			ui.draw_line(end-ray*fade*24.,end,Color(tint,fade),3.*fade,true)
			glint(ui,end,7.*fade,Color("ffefac",fade))

func amount_label(ui):
	if age>.98:return
	var alpha=1.-smoothstep(.71,.98,age)
	var y=159.-12.*smoothstep(.71,.98,age)
	if ui.test_bar.opened:y+=106
	var k=1.+.14*sin(age*20.)*exp(-age*4.)
	var msg="+%d"%gold if gold>0 else "+%d"%food
	var size=roundi(39*k)
	var w=ui.bold.get_string_size(msg,0,-1,size).x
	var x=800.-w*.5+23.
	var icon=Vector2(x-30.,y-14.)
	glow(ui,icon,42.,Color(GOLD if gold>0 else MINT,.53*alpha))
	ui.art("coins" if gold>0 else "population",Rect2(icon-Vector2(24,23),Vector2(48,46)),Color(Color.WHITE,alpha))
	ui.draw_string_outline(ui.bold,Vector2(x,y+3),msg,0,-1,size,10,Color("40200e",alpha))
	ui.draw_string(ui.bold,Vector2(x,y+3),msg,0,-1,size,Color("ffe582" if gold>0 else "9effdf",alpha))

func draw(ui):
	if age>=END:return
	source(ui)
	for c in flights:
		var u=(age-c.delay)/c.duration
		if u>0. and u<1.:flight(ui,c,u)
	amount_label(ui)
	if gold>0:
		for wave in WAVES:impact(ui,COINS,GOLD,age-wave-FLIGHT-.07)
	if food>0:
		impact(ui,TROOPS,MINT,age-(1.58 if gold>0 else 1.03))
