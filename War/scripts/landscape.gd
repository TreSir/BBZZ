extends Node2D
const Rules=preload("res://scripts/battle.gd")
const SKY=preload("res://art/summits.png")
const FIR=preload("res://art/pines.png")
const ROAD=preload("res://art/snowfield.png")
const EDGE=preload("res://art/rim.png")
const FLORA=preload("res://art/flora.png")
const FORT=preload("res://art/bastion.png")
const SHADER=preload("res://fx/crystal.gdshader")
var far_layer
var pines
var road=Node2D.new()
var edge=Node2D.new()
var grass=[]
var patches={}
var towers=[]
var flakes=[]
var powder=Node2D.new()
var prints=PackedVector4Array()
var cursor=0
var now=0.
var offset=0.
var hp=[Rules.BASE,Rules.BASE]
var sparkle=[0.,0.]
var seed_gen=RandomNumberGenerator.new()

func picture(container,texture,x,y,w,h):
	var obj=Sprite2D.new()
	obj.texture=texture
	obj.centered=false
	obj.position=Vector2(x,y)
	obj.scale=Vector2(float(w)/texture.get_width(),float(h)/texture.get_height())
	container.add_child(obj)
	return obj

func _ready():
	seed_gen.seed=982
	far_layer=picture(self,SKY,0,-6,1780,488)
	pines=picture(self,FIR,0,-32,2150,453)
	add_child(road)
	for i in 3:
		var floor_piece=picture(road,ROAD,i*1260,394,1261,380)
		floor_piece.flip_h=i%2==1
		floor_piece.material=ShaderMaterial.new()
		floor_piece.material.shader=preload("res://fx/bank.gdshader")
	for t in 2:
		var x=Rules.GATE if t==0 else Rules.WORLD-Rules.GATE
		var tower=picture(road,FORT,x-189,192,378,371)
		tower.flip_h=t==1
		tower.material=ShaderMaterial.new()
		tower.material.shader=SHADER
		tower.material.set_shader_parameter("enemy",float(t))
		towers.append(tower)
	for i in 118:
		var x=seed_gen.randf_range(0.,Rules.WORLD)
		var y=seed_gen.randf_range(431.,719.)
		var kind=seed_gen.randi_range(0,3)
		if i<70:
			y=seed_gen.randf_range(419.,461.) if i%2 else seed_gen.randf_range(695.,741.)
		elif kind==1:kind=3
		var obj=Sprite2D.new()
		obj.texture=FLORA
		obj.region_enabled=true
		obj.region_rect=Rect2(kind*543+6,286,531,302)
		obj.region_filter_clip_enabled=true
		obj.offset=Vector2(0,-134)
		obj.position=Vector2(x,y)
		obj.flip_h=i%2==1
		obj.scale=Vector2.ONE*seed_gen.randf_range(.091,.17)*(1. if i<70 else .58)
		obj.modulate=Color(1,1,1,.84 if i<70 else .68)
		road.add_child(obj)
		if kind==1:continue
		var cell=int(x/98.)
		if not patches.has(cell):patches[cell]=[]
		patches[cell].append(obj)
		grass.append(obj)
	add_child(edge)
	edge.z_index=1980
	for j in 4:
		var lip=picture(edge,EDGE,j*1030,614,1031,164)
		lip.flip_h=j%2==1
		lip.region_enabled=true
		lip.region_rect=Rect2(495,93,1630,631)
		lip.scale=Vector2(1031./1630.,164./631.)
	add_child(powder)
	powder.z_index=1970
	powder.draw.connect(draw_tracks)
	prints.resize(96)
	for i in 2:
		var snow=CPUParticles2D.new()
		add_child(snow)
		snow.z_index=1990 if i else 1
		snow.amount=72 if i else 134
		snow.position=Vector2(940,-60)
		snow.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		snow.emission_rect_extents=Vector2(1090,46)
		snow.lifetime=12.
		snow.preprocess=10.
		snow.direction=Vector2(-.4,1.)
		snow.spread=13
		snow.gravity=Vector2(-1.,2.)
		snow.initial_velocity_min=71. if i else 48.
		snow.initial_velocity_max=110. if i else 79.
		snow.scale_amount_min=1.7 if i else 1.
		snow.scale_amount_max=4.8 if i else 2.7
		snow.angular_velocity_max=70.
		snow.color=Color(1.,1.,1.,.77)
		snow.emitting=true
		flakes.append(snow)

func set_weather(active):
	for snow in flakes:snow.emitting=active

func reset_field():
	prints.fill(Vector4.ZERO)
	powder.queue_redraw()
	now=0.
	for i in 2:
		towers[i].show()
		towers[i].material.set_shader_parameter("hit",0.)
		sparkle[i]=0.
		hp[i]=Rules.BASE

func pan(x:float):
	offset=x
	far_layer.position.x=-x*.086
	pines.position.x=-x*.264
	road.position.x=-x
	powder.position.x=-x
	edge.position.x=-x*1.16

func interact(b,clock):
	now=clock
	for t in 2:
		if b.towers[t]!=hp[t]:
			sparkle[t]=.9
			hp[t]=b.towers[t]
			if hp[t]==0:towers[t].hide()
		if sparkle[t]>0.:
			sparkle[t]=maxf(0.,sparkle[t]-.21)
			towers[t].material.set_shader_parameter("hit",sparkle[t])
		towers[t].material.set_shader_parameter("discharge",maxf(0.,b.defense[t]-.89)*3.)
	if b.ticks%2:return
	for g:Sprite2D in grass:
		if g.position.x<offset-75 or g.position.x>offset+1680:continue
		g.skew=lerpf(g.skew,.09*sin(now*2.4+g.position.x*.025),.26)
	for line in b.team:
		for s:Rules.Soldier in line:
			if not s.walk or s.x<offset-45. or s.x>offset+1645.:continue
			var col=int(s.x/98.)
			if patches.has(col):
				for g:Sprite2D in patches[col]:
					if absf(g.position.y-s.y)<16. and absf(g.position.x-s.x)<28.:g.skew=-s.dir*.8
			if (int(b.ticks/2.)+s.id)%6==0:
				prints[cursor]=Vector4(s.x,s.y,clock,s.dir)
				cursor=(cursor+1)%prints.size()
	powder.queue_redraw()

func draw_tracks():
	for p in prints:
		var t=(now-p.z)*2.4
		if p.w==0 or t>=1. or t<0.:continue
		var q=Vector2(p.x,p.y)
		powder.draw_line(q-Vector2(4,0),q+Vector2(5,0),Color(.22,.33,.52,.31*(1.-t)),3)
		for j in 3:
			powder.draw_circle(q-Vector2(p.w*(6+t*(22+j*7)),(j+1)*sin(PI*t)*5),3.6-1.7*t,Color(1,1,1,.88*(1.-t)))