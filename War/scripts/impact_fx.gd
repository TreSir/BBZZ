extends RefCounted

static func stomp(fx,p,u,spring):
	var spread=1.-pow(1.-u,4.)
	var a=1.-smoothstep(.24,1.,u)
	var shade=Color("603929") if spring else Color("324579")
	# Ground fractures open outwards, then fade in place.
	for j in 10:
		var ray=Vector2.from_angle(j*TAU/10.+sin(j*21.)*.12)*Vector2(1.,.67)
		var axis=ray.orthogonal()*(1. if j%2 else -1.)
		var span=(114.+21.*cos(j*43.))*spread
		if span<4.:continue
		var crack=PackedVector2Array([p+ray*span*.1,p+(ray*.37+axis*.075)*span,p+(ray*.51-axis*.044)*span,p+(ray*.72+axis*.064)*span,p+ray*span])
		fx.draw_polyline(crack,Color(shade,a*.85),5.,true)
		fx.draw_polyline(crack,Color("ffd066",a*.92),1.8,true)
		fx.draw_line(crack[2],crack[2]+(ray-axis)*span*.21,Color(shade,a),2.,true)
	fx.draw_set_transform(p,0.,Vector2(1.,.72))
	for i in 2:
		var f=clampf((u-i*.13)*1.58,0.,1.)
		var radius=9.+139.*(1.-pow(1.-f,3.))
		if f<=0. or f>=1.:continue
		fx.draw_arc(Vector2.ZERO,radius,0,TAU,68,Color("ff9c37",.34*(1.-f)),21.*(1.-f),true)
		fx.draw_arc(Vector2.ZERO,radius+3.,0,TAU,68,Color("fff5c0",1.-f),6.*(1.-f),true)
	fx.draw_set_transform(Vector2.ZERO)

static func debris(fx,p,u,spring):
	var spread=1.-pow(1.-u,4.)
	var a=1.-smoothstep(.24,1.,u)
	var dust=Color("ffdea0") if spring else Color("b8edff")
	var shade=Color("603929") if spring else Color("324579")
	var stone=Color("976346") if spring else Color("76a2dc")
	for i in 19:
		var dir=Vector2.from_angle(i*2.4)*Vector2(1.,.61)
		var q=p+dir*(18.+spread*(85.+27.*cos(i*19.)))
		var r=(8.+i%7)*a
		if r<.1:continue
		fx.draw_circle(q-Vector2(0,u*32),r*1.5,Color(dust,.37*a),true,-1,true)
		q.y-=(26.+i*31%72)*sin(PI*u)
		var d=Vector2.from_angle(i+u*7.)*r*.64
		var w=d.orthogonal()*.58
		fx.draw_polygon([q-d,q+w,q+d,q-w],[Color(shade,a),Color(stone,a),Color(dust,a),Color(stone,a)])

static func shatter(ui,base,age):
	var p=base.position+base.heart.position-Vector2(ui.game.cam_display,0)
	var r=age/.58
	var a=1.-smoothstep(.27,1.,r)
	if a<.012:return
	var glow=base.tint
	var edge=glow.darkened(.48)
	var light=glow.lightened(.64)
	for i in 12:
		ui.draw_circle(p,(12-i)*(10.+r*17.),Color(glow,.083*a),true,-1,true)
	for i in (22 if r>.001 else 0):
		var axis=Vector2.from_angle(i*2.4)
		var side=axis.orthogonal()*13.*a
		var tip=p+axis*(112.+i%5*46.)*(1.-pow(1.-r,4.))
		ui.draw_polygon([p+side,p-side,tip],[Color(Color.WHITE,a),Color(light,a),Color(glow,0.)])
	for i in 30:
		var dir=Vector2.from_angle(i*2.4)
		var q=p+dir*(18.+(85.+i*37%193)*r)+Vector2(0,295.*r*r-121.*r)
		var d=Vector2.from_angle(i*1.31+r*(3.+i%4))*(10.+i%7*3.)*a
		var w=d.orthogonal()*.52
		# Tiny shards near the end lose precision in full battlefield coordinates.
		if d.length_squared()<.16:continue
		ui.draw_set_transform(q)
		ui.draw_colored_polygon([-d,-w,d],Color(edge,a))
		ui.draw_colored_polygon([-d,w,d],Color(glow,a))
		ui.draw_colored_polygon([-d,w,Vector2.ZERO],Color(light,a))
		ui.draw_line(-d,w,Color(Color.WHITE,a),1.6,true)
		ui.draw_set_transform(Vector2.ZERO)
	if r<.38:ui.draw_circle(p,55.*(1.-r/.38),Color(Color.WHITE,a),true,-1,true)
