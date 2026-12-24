extends Node2D
const Rules=preload("res://scripts/battle.gd")
const SKY=preload("res://art/scenes/pass/summit.png")
const FOREST=preload("res://art/scenes/pass/foothills.png")
const BRIDGE=preload("res://art/scenes/pass/bridge.png")
const ROAD=preload("res://art/scenes/pass/drift.png")
const FLORA=[
	preload("res://art/scenes/pass/props/grass.png"),
	preload("res://art/scenes/pass/props/rock.png"),
	preload("res://art/scenes/pass/props/pine.png"),
	preload("res://art/scenes/pass/props/crystal.png"),
]
const FORT=preload("res://art/scenes/pass/bastion.png")
const SHADER=preload("res://fx/crystal.gdshader")
const Tower=preload("res://scripts/tower.gd")
const SpringFort=preload("res://art/scenes/spring/bastion.png")
const VALLEYS=[
	preload("res://art/scenes/spring/orchard.png"),
	preload("res://art/scenes/spring/valley.png"),
	preload("res://art/scenes/spring/citadel.png")]
var spring=false
var valley
var meadow
var foundations=Node2D.new()
var snow_ground=Node2D.new()
var tracks=preload("res://scripts/tracks.gd").new()
var far_layer
var forest
var bridge
var road=Node2D.new()
var edge=Node2D.new()
var grass=[]
var patches={}
var towers=[]
var flakes=[]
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
	far_layer=picture(self,SKY,0,0,1780,446)
	forest=picture(self,FOREST,0,38,1870,335)
	bridge=picture(self,BRIDGE,0,43,1980,395)
	bridge.material=ShaderMaterial.new()
	bridge.material.shader=preload("res://fx/cascade.gdshader")
	valley=picture(self,VALLEYS[0],0,0,1980,500)
	valley.material=ShaderMaterial.new()
	valley.material.shader=preload("res://fx/valley.gdshader")
	valley.hide()
	add_child(road)
	road.add_child(snow_ground)
	for i in 3:
		var floor_piece=picture(snow_ground,ROAD,i*1260,377,1261,396)
		floor_piece.light_mask=2
		floor_piece.flip_h=i%2==1
		floor_piece.material=ShaderMaterial.new()
		floor_piece.material.shader=preload("res://fx/bank.gdshader")
	snow_ground.add_child(tracks)
	road.add_child(foundations)
	foundations.draw.connect(draw_foundations.bind(foundations))
	for t in 2:
		var x=Rules.GATE if t==0 else Rules.WORLD-Rules.GATE
		var tower=picture(road,FORT,x-186,191,372,372)
		tower.flip_h=t==1
		tower.material=ShaderMaterial.new()
		tower.material.shader=SHADER
		tower.material.set_shader_parameter("enemy",float(t))
		towers.append(tower)
	# Keep the lane clear. Only the low grass can be brushed by troops.
	for i in 30:
		var x=(i+seed_gen.randf_range(.18,.82))*Rules.WORLD/30.
		if x<396 or x>Rules.WORLD-396:continue
		var kind=[1,0,0,0,0,1,0,3,1,0,1][i%11]
		var y=seed_gen.randf_range(405.,436.)
		var size=seed_gen.randf_range(34.,66.) if kind==1 else seed_gen.randf_range(24.,43.)
		var obj=prop(snow_ground,kind,x,y,size)
		if kind==0:register_grass(obj)
	for i in 15:
		var x=seed_gen.randf_range(395.,Rules.WORLD-395.)
		var y=seed_gen.randf_range(449.,489.) if i%2 else seed_gen.randf_range(654.,699.)
		var obj=prop(snow_ground,0,x,y,seed_gen.randf_range(15.,26.))
		obj.modulate.a=.68
		register_grass(obj)
	add_child(edge)
	edge.z_index=1980
	for j in 32:
		var x=(j+seed_gen.randf_range(.1,.9))*128.
		var kind=[0,1,0,2,1,0,1,3,0,1,0][j%11]
		prop(edge,kind,x,seed_gen.randf_range(727.,744.),seed_gen.randf_range(44.,71.))
	# Soft disks keep large nearby flakes from looking like square pixels.
	var img=Image.create(16,16,false,Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var radius=Vector2(x-7.5,y-7.5).length()
			img.set_pixel(x,y,Color(1,1,1,1.-smoothstep(2.,8.,radius)))
	var texture=ImageTexture.create_from_image(img)
	for i in 3:
		var snow=CPUParticles2D.new()
		snow.texture=texture
		snow.z_index=[1,3,1990][i]
		snow.amount=[360,194,96][i]
		snow.position=Vector2(995,-48)
		snow.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		snow.emission_rect_extents=Vector2(1160,46)
		snow.lifetime=[15.,11.,8.][i]
		snow.preprocess=snow.lifetime
		snow.direction=Vector2(-.38,1.)
		snow.spread=16
		snow.gravity=Vector2(-1.,2.)
		snow.initial_velocity_min=[50.,80.,118.][i]
		snow.initial_velocity_max=[78.,116.,169.][i]
		snow.scale_amount_min=[.17,.29,.48][i]
		snow.scale_amount_max=[.38,.62,1.02][i]
		snow.color=Color(1.,1.,1.,[.83,.92,.77][i])
		add_child(snow)
		flakes.append(snow)

func draw_foundations(layer):
	for x in [Rules.GATE,Rules.WORLD-Rules.GATE]:
		layer.draw_set_transform(Vector2(x,546),0.,Vector2(1,.17))
		layer.draw_circle(Vector2.ZERO,155,Color("4459be29"))
		layer.draw_circle(Vector2.ZERO,131,Color("373d803a"))
		layer.draw_set_transform(Vector2.ZERO)
		if spring:continue
		layer.draw_texture_rect(FLORA[1],Rect2(x-152,528,54,42),false)
		layer.draw_texture_rect(FLORA[0],Rect2(x+118,533,38,33),false)

func prop(parent,kind,x,y,width):
	var obj=Sprite2D.new()
	obj.texture=FLORA[kind]
	obj.offset=Vector2(0,-199)
	obj.position=Vector2(x,y)
	obj.flip_h=seed_gen.randf()>.5
	obj.scale=Vector2(width/535.,width/590.)
	parent.add_child(obj)
	return obj

func register_grass(obj):
	var cell=int(obj.position.x/98.)
	if not patches.has(cell):patches[cell]=[]
	patches[cell].append(obj)
	grass.append(obj)

func set_weather(active):
	for snow in flakes:
		snow.visible=active and not spring
		snow.emitting=snow.visible

func reset_field(level=1):
	spring=Tower.spring(level)
	RenderingServer.global_shader_parameter_set("meadow_phase",float((level-1)%6)/5. if spring else -1.)
	for item in [far_layer,forest,bridge,snow_ground,edge,tracks]:
		item.visible=not spring
	valley.visible=spring
	if spring and not meadow:
		meadow=preload("res://scripts/meadow.gd").new()
		road.add_child(meadow)
		road.move_child(meadow,0)
	if meadow:meadow.visible=spring
	if spring:
		meadow.reset(level)
		meadow.grove.pan(offset)
		valley.material.set_shader_parameter("pan",offset)
		valley.texture=VALLEYS[floori((level-1)%6/2.)]
		valley.material.set_shader_parameter("orchard",(level-1)%6<2)
		valley.material.set_shader_parameter("afternoon",float((level-1)%6)/5.)
	foundations.queue_redraw()
	set_weather(visible)
	tracks.clear()
	now=0.
	for i in 2:
		towers[i].texture=SpringFort if spring else FORT
		towers[i].show()
		towers[i].material.set_shader_parameter("hit",0.)
		sparkle[i]=0.
		hp[i]=Rules.BASE

func pan(x:float):
	offset=x
	RenderingServer.global_shader_parameter_set("battle_pan",x)
	far_layer.position.x=-x*.086
	forest.position.x=-x*.129
	bridge.position.x=-x*.182
	road.position.x=-x
	valley.position.x=-x*.182
	if spring:
		valley.material.set_shader_parameter("pan",x)
		meadow.grove.pan(x)
	edge.position.x=-x*1.16

func grass_event(kind,s,clock):
	if not spring or not s:return
	if kind=="fall":meadow.contact.strides.erase(s.id)
	if s.type==2:return
	var point=Vector2(s.x,s.y)
	match kind:
		"stomp":meadow.contact.impact(point,119.,clock)
		"hit":
			if s.type==0 and s.shield_bash:meadow.contact.impact(point+Vector2(s.dir*49,0),64.,clock)
			elif s.type==3:meadow.contact.impact(point+Vector2(s.dir*54,0),95. if s.evo else 70.,clock)
		"dash","blink":meadow.contact.impact(point,47.,clock)
		"fall":meadow.contact.impact(point,clampf(Rules.UNITS[s.type].size*.59,32.,78.),clock)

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
	if spring:
		meadow.contact.advance(b,clock)
		return
	tracks.advance(b,clock)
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
