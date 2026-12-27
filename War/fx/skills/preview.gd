extends Node2D
const Characters=preload("res://scripts/character_catalog.gd")
const DURATIONS=[3.18,4.24,2.84]
const POS=[Vector2(873,571),Vector2(1179,474),Vector2(1264,661)]
const HEIGHT=[92.,65.,79.]
@onready var stage=$Stage
@onready var land=$Stage/Landscape
@onready var owl=$Stage/Lightning/Owl
@onready var fox=$Stage/Lightning/Fox
@onready var chain=$Stage/Lightning/StarChain
@onready var yeti=$Stage/Transformation/Yeti
@onready var rage=$Stage/Transformation/Rage
@onready var dash=$Stage/Dash
@onready var controls=$Controls
var targets=[]
var clips={}
var mode=0
var elapsed=0.
var slow=false
var paused=false
var cycle=false
var spring=false
var dragging=false
var continuous=0.

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Engine.max_fps=144
	get_window().title="暴兵战争  ·  技能特效预览"
	land.pan(967.)
	land.reset_field(1)
	owl.setup_battle(null)
	for sprite in yeti.find_children("*","Sprite2D",true,false):
		sprite.material=rage.coat
	targets.append(fox)
	for item in [[Characters.SETS[4].battle,136.],[Characters.SETS[5].battle,168.]]:
		var unit=Node2D.new()
		$Stage/Lightning.add_child(unit)
		var art=Sprite2D.new()
		unit.add_child(art)
		art.texture=item[0]
		art.flip_h=true
		art.scale=Vector2.ONE*item[1]/art.texture.get_height()
		art.position.y=-item[1]*.5
		targets.append(unit)
	chain.feet=PackedVector2Array([Vector2(312,583)]+POS)
	chain.marks.resize(3)
	chain.source=owl.position+owl.GEM*owl.scale
	# The preview only reads the player's effects preference.
	var config=ConfigFile.new()
	config.load("user://audio.cfg")
	var volume=float(config.get_value("audio","volume",100))*.01
	for key in ["bolt","chain","spark","evolve","burst","slam","dash","blade2","pierce"]:
		var voice=AudioStreamPlayer.new()
		voice.stream=load("res://audio/"+key+".wav")
		voice.volume_db=-13.+linear_to_db(maxf(.01,volume))
		add_child(voice)
		if not config.get_value("audio","mute",false):clips[key]=voice
	restart(2)

func restart(which:int):
	for v in clips.values():v.stop()
	mode=which
	elapsed=0.
	$Stage/Lightning.visible=mode==0
	$Stage/Transformation.visible=mode==1
	dash.visible=mode==2
	pose(0.)

func cue(key:String,at:float,t:float):
	if elapsed<at and t>=at and clips.has(key):clips[key].play()

func _process(delta):
	if paused or dragging:return
	var step=minf(delta,.05)*(.35 if slow else 1.)
	continuous+=step
	var t=elapsed+step
	if t>=DURATIONS[mode]:
		restart((mode+1)%DURATIONS.size() if cycle else mode)
		return
	if mode==0:
		cue("bolt",chain.FIRE,t)
		cue("spark",chain.HIT,t)
		cue("chain",chain.HIT+.07,t)
	elif mode==2:
		cue("dash",dash.GO-.04,t)
		cue("blade2",dash.HIT-.05,t)
		cue("pierce",dash.HIT,t)
	else:
		cue("evolve",.81,t)
		cue("burst",rage.BURST-.025,t)
		cue("slam",rage.BURST+.07,t)
	pose(t)

func animate(model,clip:String,phase:float):
	var player=model.get_node("AnimationPlayer")
	if player.assigned_animation!=clip:
		player.play(clip)
		player.pause()
	player.seek(clampf(phase,0.,.9999)*player.current_animation_length,true)

func pose(t:float):
	elapsed=t
	RenderingServer.global_shader_parameter_set("battle_clock",continuous)
	land.pose_crystals(continuous)
	stage.position=Vector2.ZERO
	var darkness=0.
	if mode==0:
		var charge=smoothstep(.35,.94,t)*(1.-smoothstep(1.48,2.26,t))
		darkness=charge*.41
		var phase=(t-.35)/1.22
		if phase>=0. and phase<1.:owl.pose("attack",phase,3.+t,0)
		else:owl.pose("idle",fposmod(t*.42,1.),3.+t,0)
		chain.gem=owl.position+owl.staff.position*owl.scale
		for i in 3:
			var u=t-chain.HIT-chain.DELAYS[i]
			var impact=0. if u<0. else exp(-u*5.)*sin(u*14.)
			var unit=targets[i]
			unit.position=POS[i]+Vector2(36.*impact,-absf(15.*impact))
			unit.rotation=.21*impact
			unit.modulate=Color.WHITE.lerp(Color(2.9,1.72,4.5),0. if u<0. else exp(-u*9.)*(.66+.34*cos(53.*u)))
			chain.marks[i]=unit.position-Vector2(0,HEIGHT[i])
			if i>0:unit.scale.y=1.+sin(3.2*t+i)*.014-.08*impact
		if t>=chain.HIT and t<chain.HIT+.41:animate(fox,"hurt",(t-chain.HIT)/.41)
		else:animate(fox,"idle",fposmod(t*.42,1.))
		chain.sample(t)
	elif mode==2:
		dash.sample(t)
		stage.position=dash.kick
		darkness=dash.dim
	else:
		var dt=t-rage.BURST
		var phase=(t-.56)/1.61
		if phase>=0. and phase<1.:animate(yeti,"evolve",phase)
		else:animate(yeti,"idle",fposmod(t*.46,1.))
		darkness=.46*smoothstep(.32,1.37,t)*(1.-smoothstep(1.44,2.71,t))+.13*smoothstep(1.8,2.32,t)
		yeti.scale=Vector2.ONE*(.365+.088*smoothstep(-.03,.19,dt)+.034*sin(PI*smoothstep(-.01,.36,dt)))
		var shake=0. if dt<0. else exp(-dt*8.)
		stage.position=Vector2(sin(dt*88.)*5.,cos(dt*72.)*10.)*shake
		rage.sample(t)
	land.modulate=Color.WHITE.lerp(Color(.18,.16,.41),.17+darkness)
	$Stage/Shade.color=Color(.09,.055,.21,.05+.7*darkness if spring else 0.)
	controls.queue_redraw()

func freeze():
	for v in clips.values():
		if v.playing or v.stream_paused:v.stream_paused=paused or dragging
	for snow in land.flakes:snow.speed_scale=0. if paused or dragging else (.35 if slow else 1.)

func action(key):
	match key:
		"chain","rage","dash":
			cycle=false
			paused=false
			restart(["chain","rage","dash"].find(key))
		"cycle":cycle=not cycle
		"pause":paused=not paused
		"speed":slow=not slow
		"replay":
			paused=false
			restart(mode)
		"season":
			land.next_backdrop()
			spring=land.spring
			land.pan(967.)
	freeze()
	controls.queue_redraw()

func scrub(x):
	pose(clampf((x-controls.RAIL.position.x)/controls.RAIL.size.x,0.,.999)*DURATIONS[mode])

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1:action("chain")
			KEY_2:action("rage")
			KEY_3:action("dash")
			KEY_SPACE:action("pause")
			KEY_R:action("replay")
			KEY_S:action("speed")
			KEY_ESCAPE:get_tree().quit()
	if e is InputEventMouseMotion:
		if dragging:scrub(e.position.x)
		controls.queue_redraw()
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:
			dragging=false
			freeze()
		elif controls.RAIL.has_point(e.position):
			dragging=true
			paused=true
			for v in clips.values():v.stop()
			freeze()
			scrub(e.position.x)
		else:action(controls.at(e.position))
