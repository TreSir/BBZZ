extends Node2D
# The panorama, airborne props and terrace all have independent camera depth.
# Only the airborne layer may drift relative to the stonework.
const FORGE=preload("res://art/scenes/realms/forge.png")
const AERIE=preload("res://art/scenes/realms/aerie.png")
const FLOOR=preload("res://art/scenes/realms/promenades.png")
const PROPS=preload("res://art/scenes/realms/landmarks.png")
const SKY_SHADER=preload("res://fx/realm_sky.gdshader")
const TERRACE_SHADER=preload("res://fx/terrace.gdshader")
const PROP_SHADER=preload("res://fx/standard.gdshader")
const CELLS=[
	Rect2(24,2,444,475),Rect2(493,67,545,410),Rect2(1124,2,309,475),
	Rect2(19,504,427,492),Rect2(451,506,580,490),Rect2(1040,501,492,510)
]
const PIVOTS=[.691,.5,.5,.684,.47,.5]
var panorama=Sprite2D.new()
var horizon=Node2D.new()
var deck=Node2D.new()
var shadows=Node2D.new()
var motes=Node2D.new()
var paving=[]
var pieces=[]
var airborne=[]
var anchors=[]
var coals=[]
var floor_mat=ShaderMaterial.new()
var hot=false
var moving=true
var progress=0.
var clock=0.
var camera=0.
var halo=GradientTexture2D.new()

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	panorama.centered=false
	panorama.material=ShaderMaterial.new()
	panorama.material.shader=SKY_SHADER
	add_child(panorama)
	add_child(horizon)
	add_child(deck)
	floor_mat.shader=TERRACE_SHADER
	for i in 4:
		var tile=Sprite2D.new()
		tile.texture=FLOOR
		tile.region_enabled=true
		tile.centered=false
		tile.flip_h=i%2==1
		tile.position=Vector2(i*920,375)
		tile.material=floor_mat
		tile.light_mask=2
		deck.add_child(tile)
		paving.append(tile)
	deck.add_child(shadows)
	shadows.draw.connect(draw_contacts)
	add_child(motes)
	motes.z_index=4
	motes.draw.connect(draw_air)
	halo.width=96
	halo.height=96
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)
	halo.gradient=Gradient.new()
	halo.gradient.offsets=PackedFloat32Array([0.,.28,.68,1.])
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.66),Color(1,1,1,.13),Color(1,1,1,0)])

func place(kind:int,x:float,y:float,h:float,flip:=false):
	var r:Rect2=CELLS[kind]
	var item=Sprite2D.new()
	item.texture=PROPS
	item.region_enabled=true
	item.region_rect=r
	item.centered=false
	item.offset=-r.size*Vector2(1.-PIVOTS[kind] if flip else PIVOTS[kind],1.)
	item.flip_h=flip
	item.position=Vector2(x,y)
	item.scale=Vector2.ONE*h/r.size.y
	item.material=ShaderMaterial.new()
	item.material.shader=PROP_SHADER
	var uv=r.position/PROPS.get_size()
	var wh=r.size/PROPS.get_size()
	item.material.set_shader_parameter("cell",Vector4(uv.x,uv.y,wh.x,wh.y))
	item.material.set_shader_parameter("kind",kind)
	item.material.set_shader_parameter("seed",x*.031)
	pieces.append(item)
	if kind==5:
		horizon.add_child(item)
		airborne.append([item,y])
	else:
		deck.add_child(item)
		anchors.append([item.position,h*[.31,.8,.37,.24,.51][kind],h])
		if kind==2:coals.append(item.position-Vector2(0,h*.71))

func configure(key:String,phase:float):
	hot=key=="forge"
	progress=phase
	panorama.texture=FORGE if hot else AERIE
	panorama.scale=Vector2(1900,454)/panorama.texture.get_size()
	panorama.position.y=-33.
	for mat in [panorama.material,floor_mat]:
		mat.set_shader_parameter("forge",hot)
		mat.set_shader_parameter("progress",phase)
	for tile in paving:
		tile.region_rect=Rect2(1,2 if hot else 629,1252,623)
		tile.scale=Vector2(920./1252.,378./623.)
	for item in pieces:item.free()
	pieces.clear()
	airborne.clear()
	anchors.clear()
	coals.clear()
	# Stagger clusters along the back curb. Each pair of levels moves the
	# open vista to another point of the approach.
	var area=floori(roundf(phase*5.)*.5)
	var shift=[-98.,64.,-16.][area]
	if hot:
		for pair in [[0,134],[610,96],[1210,132],[2150,89],[2710,143],[3600,154]]:
			place(1,pair[0]+shift,386,pair[1],pair[0]%3==0)
		for x in [497,1425,2425,3210]:
			place(0,x+shift,393,175.+area*17.,x>1800)
		for x in [893,1563,1961,2547,3086]:
			place(2,x+shift,397,105.+14.*cos(x),x>1800)
	else:
		for pair in [[425,279,111],[918,233,75],[1412,312,145],[2207,256,109],[2617,310,138]]:
			place(5,pair[0]-shift,pair[1],pair[2],pair[0]%2==0)
		for x in [586,1582,2680,3595]:
			place(4,x+shift,394,184.+31.*cos(x),x>1800)
		for x in [454,1050,1337,1986,2320,2815,3196]:
			place(3,x+shift,398,173.+area*14.+18.*sin(x),x>1800)
	shadows.queue_redraw()
	set_ambience(moving)
	pose(0.)

func draw_contacts():
	for pair in anchors:
		var p:Vector2=pair[0]
		var w:float=pair[1]
		var length:float=pair[2]*.66
		var tint=Color("21112461" if hot else "453c783c")
		var cast=Vector2(-.94,.36) if hot else Vector2(.94,.36)
		shadows.draw_set_transform(p,cast.angle())
		shadows.draw_texture_rect(halo,Rect2(-length*.33,-w*.42,length*1.64,w*.84),false,tint)
		shadows.draw_set_transform(Vector2.ZERO)
		shadows.draw_texture_rect(halo,Rect2(p-Vector2(w,11),Vector2(2.*w,24)),false,Color("291338c4" if hot else "4b518daa"))
		shadows.draw_texture_rect(halo,Rect2(p-Vector2(w*.7,5),Vector2(1.4*w,12)),false,Color("181329aa"))

	# Windblown debris stays attached to the two curb lines.
	for i in 115:
		var point=Vector2(fposmod(i*337.21,3670.),(412. if i%3 else 704.)+9.*sin(i*.79))
		var axis=Vector2.from_angle(sin(i*17.)*.58)*(3.+i%5)
		var n=axis.orthogonal()*.48
		shadows.draw_line(point-axis+Vector2(1,2),point+axis+Vector2(1,2),Color("24183145"),2.4,true)
		shadows.draw_primitive([point-axis,point+n,point+axis,point-n],
			[Color("362335" if hot else "b57719"),Color("c8794a" if hot else "ffda74"),Color("6b3d42" if hot else "ffd257"),Color("2f2636" if hot else "ecac3c")],[])

func set_ambience(active:bool):
	moving=active
	motes.visible=active
	panorama.material.set_shader_parameter("moving",active)
	floor_mat.set_shader_parameter("moving",active)
	for obj in pieces:obj.material.set_shader_parameter("moving",active)
	pose(clock)

func pose(time:float):
	clock=time
	for pair in airborne:
		var item:Sprite2D=pair[0]
		item.position.y=pair[1]+(7.*sin(item.position.x*.019+time*.76) if moving else 0.)
	if moving:motes.queue_redraw()

func pan(x:float):
	camera=x
	panorama.position.x=-8.-progress*94.-x*.09
	horizon.position.x=-x*.55
	deck.position.x=-x
	if moving:motes.queue_redraw()

func draw_air():
	if hot:
		for at in coals:
			var p=at-Vector2(camera,0.)
			if p.x< -100. or p.x>1700.:continue
			var pulse=.66+.17*cos(at.x+clock*7.)+.15*sin(at.x-clock*13.)
			motes.draw_texture_rect(halo,Rect2(p-Vector2(51,57),Vector2(102,96)),false,Color(1.,.36,.055,pulse*.58))
			motes.draw_texture_rect(halo,Rect2(p+Vector2(-67,63),Vector2(134,32)),false,Color(1.,.32,.03,pulse*.39))
			for j in 6:
				var u=fposmod(j*.38+at.x*.13+clock*(.51+j*.087),1.)
				var q=p+Vector2(8.*sin(clock*2.+j)+u*14.,-10.-u*(55.+j*5.))
				motes.draw_line(q,q+Vector2(-1,4),Color(1.,.83,.31,sin(PI*u)),1.85,true)
		for i in 104:
			var f=fposmod(i*.618+clock*(.092+.016*(i%5)),1.)
			var x=fposmod(i*173.1-camera*(.54+.11*(i%4))+f*92.+sin(i+f*9.)*23.,1680.)-40.
			var p=Vector2(x,402.+(i%6)*20.-f*(217.+i%5*53.))
			var a=sin(PI*f)*(.6+.3*sin(i+clock*5.))
			var r=5.+i%5
			motes.draw_texture_rect(halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(1.,.36,.04,a))
			motes.draw_line(p,p+Vector2(-1.6,2.+i%5),Color(1.,.81,.35,a),1.2+i%3*.4,true)
	else:
		# Sunlit drifting banks pass IN FRONT of the little islands.
		for i in 14:
			var x=fposmod(i*279.-camera*.69-clock*(9.+i%3*3.),2180.)-290.
			var y=338.+22.*sin(i*2.8+clock*.32)
			motes.draw_texture_rect(halo,Rect2(x-212,y-29,424,58),false,Color(1.,.975,.955,.39))
		for i in 39:
			var f=fposmod(i*.618+clock*(.059+.005*(i%5)),1.)
			var x=fposmod(i*379.-camera*.78-clock*43.+sin(f*6.)*31.,1660.)-30.
			var p=Vector2(x,139.+f*334.+sin(i+f*14.)*13.)
			var v=Vector2.from_angle(i+clock*2.3)
			var a=sin(PI*f)*.84
			var n=v.orthogonal()*(1.1+1.5*absf(sin(i+clock*2.)))
			motes.draw_primitive([p-6.*v,p+n,p+6.*v,p-n],
				[Color(.82,.43,.02,a),Color(.98,.67,.08,a),Color(1.,.98,.75,a),Color(1.,.8,.2,a)],[])
		for j in 6:
			var x=fposmod(1290.+clock*38.-camera*.34,2020.)-150.-j*23.
			var p=Vector2(x,183.+j*8.+13.*sin(clock*.84-j*.64))
			var rise=4.6*sin(clock*5.7-j*1.6)
			for side in [-1,1]:
				motes.draw_primitive([p+Vector2(0,2),p+Vector2(side*4,-2),p+Vector2(side*10,rise),p+Vector2(side*4,1)], [Color("324d7ba8")],[])
			motes.draw_line(p-Vector2(2,0),p+Vector2(3,0),Color("38477cab"),2.,true)
