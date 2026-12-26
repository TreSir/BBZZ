extends Node2D
const Battle=preload("res://scripts/battle.gd")
const Actor=preload("res://scripts/soldier.gd")
const UI=preload("res://scripts/ui.gd")
const Tower=preload("res://scripts/tower.gd")
const Impact=preload("res://scripts/impact_fx.gd")
const Crystal=preload("res://scripts/skywing.gd")
const Landscape=preload("res://scripts/landscape.gd")
var battlefield=CanvasLayer.new()
var land=Landscape.new()
var tower=Tower.new()
var screen="title"
var perf_mode=false
var pending_save=-1
var pending_unit=-1
var show_fps=false
var shake=true
var stomp_time=-1.
var last_fps=0
var frames=0
var fps_clock=0.
var fx_free=[]
const Spell=preload("res://fx/skills/battle_spell.gd")
var spells=[]
var spell_pool=[]
var all_actors=[]
var cam_prev=0.
var cam_now=0.
var cam_display=0.
var save_error=false
const KEYSET=[KEY_Q,KEY_W,KEY_E,KEY_R,KEY_T,KEY_Y,KEY_U,KEY_I,KEY_O,KEY_P]
var b
const PAN=Battle.WORLD-Battle.VIEW
var field=Node2D.new()
var fx=Node2D.new()
var ground_fx=Node2D.new()
var auras=preload("res://scripts/legion_fx.gd").new()
var spell_lights=preload("res://scripts/spell_lights.gd").new()
var ui=UI.new()
var transition=preload("res://scripts/scene_transition.gd").new()
var sprites={}
var effects=[]
var fallen=[]
var pause=false
var rate=1
var mute=false:
	set(value):
		mute=value
		sfx.enabled=not value and not check
var volume=100
var music_volume=45
var music_mute=true
var music=preload("res://scripts/soundtrack.gd").new()
const SLIDERS=["volume","music_volume"]
var settings_open=false
var was_paused=false
var audio_path="user://audio.cfg"
var toast=""
var ttl=0.
var seconds=0.
var sfx=preload("res://scripts/sfx.gd").new()
var result=false
var check=false:
	set(value):
		check=value
		sfx.enabled=not value and not mute
var countdown=3.
var opening=0.
var held=""
var pool={}
var warm=0
var scroll=0.
var follow=true
var drag=""
var accumulator=0.
var alert_time=0.
var toast_limit=0.

func _ready():
	perf_mode="--benchmark" in OS.get_cmdline_user_args()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	battlefield.name="Battlefield"
	battlefield.layer=-1
	add_child(battlefield)
	battlefield.add_child(land)
	battlefield.add_child(field)
	battlefield.add_child(fx)
	fx.z_index=2000
	fx.add_child(spell_lights)
	fx.add_child(auras)
	auras.z_index=-300
	fx.draw.connect(paint_fx)
	fx.add_child(ground_fx)
	ground_fx.z_as_relative=false
	ground_fx.z_index=6
	ground_fx.draw.connect(paint_ground)
	ui.game=self
	add_child(ui)
	ui.z_index=3000
	add_child(transition)
	add_child(sfx)
	add_child(music)
	if "--scratch" in OS.get_cmdline_user_args():
		tower.save_path="user://smoke_snow.cfg"
		audio_path="user://smoke_audio.cfg"
	tower.restore()
	reset(false)
	menu("title")
	load_audio()

func menu(next):
	if settings_open:toggle_settings()
	if pause:set_battle_paused(false)
	release_order()
	stop_sounds()
	if screen=="battle" and next!="battle":
		for o in sprites.values():recycle(o)
		for item in fallen:recycle(item[0])
		sprites.clear()
		all_actors.clear()
		fallen.clear()
		effects.clear()
		clear_spells()
	auras.clear()
	screen=next
	ui.legion.opened=false
	ui.test_bar.opened=false
	select_music()
	ui.presets_open=false
	ui.library.cancel()
	ui.lineup_drag.cancel()
	if next=="prepare":
		ui.lineup_drag.reset_scroll()
		ui.camp.enter()
		ui.preview=tower.roster.front() if not tower.roster.is_empty() else -1
		ui.library.filter_by(0)
		ui.library.back.queue_redraw()
	if not perf_mode:
		Engine.max_fps=240 if screen=="battle" else 60
	pending_unit=-1
	pending_save=-1
	ttl=0.
	pause=false
	result=false
	drag=""
	field.visible=screen=="battle"
	fx.visible=field.visible
	land.visible=field.visible
	land.set_weather(field.visible)
	ui.clear_hover()
	ui.boxes.clear()
	ui.queue_redraw()
	queue_redraw()

# User navigation is animated. Direct route calls set up scenes synchronously.
func navigate(cmd:String):
	if transition.active:return
	var key=cmd.get_slice("_",0)
	if key=="level" and not tower.can_play(int(cmd.get_slice("_",1))):return
	if key=="region" and not tower.can_play(int(cmd.get_slice("_",1))*Tower.STAGES.size()+1):return
	if key=="challenge" and tower.roster.is_empty():
		sound("click")
		note("请先选一名出战士兵")
		return
	if transition.SCREENS.has(key) and not check:
		transition.begin(self,cmd)
	else:route(cmd)

func route(cmd:String):
	var parts=cmd.split("_")
	var idx=int(parts[1]) if parts.size()>1 else -1
	if parts[0]=="filter":
		ui.library.filter_by(idx)
		sound("click")
		return
	if parts[0]!="save":pending_save=-1
	if parts[0]!="slot":pending_unit=-1
	match parts[0]:
		"play","modes":
			menu("modes")
		"climb","world":
			if cmd=="climb":
				tower.level=tower.unlocked
				tower.page=Tower.chapter(tower.level)
			ui.world.enter(tower,tower.page)
			menu("world")
		"region","stages":
			var page=idx if parts[0]=="region" else Tower.chapter(tower.level)
			if page<0 or not tower.can_play(page*Tower.STAGES.size()+1):return
			tower.page=page
			if cmd.ends_with("_go"):tower.level=tower.unlocked
			elif Tower.chapter(tower.level)!=page:
				tower.level=tower.unlocked if Tower.chapter(tower.unlocked)==page else page*Tower.STAGES.size()+1
			ui.expedition.enter(tower)
			menu("stages")
		"title":
			if not tower.roster.is_empty():tower.save()
			menu("title")
		"prepare":menu("prepare")
		"area":
			if screen=="stages":ui.expedition.select_area(tower,idx)
		"level":
			if tower.can_play(idx):
				tower.level=idx
				tower.page=Tower.chapter(idx)
				menu("prepare")
		"unit":
			ui.preview=idx
			if idx not in tower.roster and tower.roster.size()==Battle.SLOTS:
				pending_unit=idx
				note("点击下方头像，换上"+Battle.UNITS[idx].name)
			else:
				tower.toggle(idx)
				if idx in tower.roster:ui.lineup_drag.reveal(tower.roster.find(idx))
				ttl=0.
		"presets":
			ui.presets_open=not ui.presets_open
			ttl=0.
		"preset":
			ui.presets_open=false
			tower.load_preset(idx)
			ui.lineup_drag.reset_scroll()
			ui.preview=tower.roster.front() if not tower.roster.is_empty() else -1
			ttl=0.
			ui.clear_hover()
			ui.library.queue_redraw()
		"slot":
			if pending_unit>=0:
				tower.roster[idx]=pending_unit
				pending_unit=-1
				ttl=0.
			ui.preview=tower.roster[idx]
		"save":
			ui.presets_open=false
			if not tower.roster.is_empty() and not tower.saves[idx].is_empty() and pending_save!=idx:
				pending_save=idx
				note("再点一次确认覆盖阵容 %d"%(idx+1))
			else:
				var msg=tower.store_preset(idx)
				note(msg)
				pending_save=-1
		"challenge":
			if tower.roster.is_empty():
				sound("click")
				note("请先选一名出战士兵")
				return
			save_error=not tower.save()
			reset(not transition.active)
			return
		"reset":
			reset(not transition.active)
			return
		"next":
			if tower.can_play(tower.level+1):tower.level+=1
			menu("prepare")
		"exit":get_tree().quit()
		_:return
	if not transition.active:sound("click")
	ui.queue_redraw()

func select_music():
	if music_mute or perf_mode:
		music.stop()
	elif screen=="battle":
		music.select(music.GRASS if Tower.spring(tower.level) else music.SNOW)
	else:
		music.select(music.HOME)

func apply_audio():
	var effects_bus=AudioServer.get_bus_index(&"Effects")
	var music_bus=AudioServer.get_bus_index(&"Music")
	AudioServer.set_bus_volume_db(effects_bus,linear_to_db(volume*.01))
	AudioServer.set_bus_mute(effects_bus,mute)
	AudioServer.set_bus_volume_db(music_bus,linear_to_db(music_volume*.01))
	AudioServer.set_bus_mute(music_bus,music_mute)
	select_music()
	if mute:
		stop_sounds()
		transition.sweep_audio.stop()
	ui.queue_redraw()

func load_audio():
	var cfg=ConfigFile.new()
	if cfg.load(audio_path)==OK:
		shake=bool(cfg.get_value("display","shake",true))
		land.set_ambience(bool(cfg.get_value("display","ambience",true)))
		volume=clampi(int(cfg.get_value("audio","volume",100)),1,100)
		mute=bool(cfg.get_value("audio","mute",false))
		music_volume=clampi(int(cfg.get_value("audio","music_volume",45)),1,100)
		music_mute=not bool(cfg.get_value("audio","music_enabled",false))
	apply_audio()

func save_audio():
	var cfg=ConfigFile.new()
	cfg.set_value("display","shake",shake)
	cfg.set_value("display","ambience",land.ambience)
	cfg.set_value("audio","volume",volume)
	cfg.set_value("audio","mute",mute)
	cfg.set_value("audio","music_volume",music_volume)
	cfg.set_value("audio","music_enabled",not music_mute)
	if cfg.save(audio_path)!=OK:push_warning("声音设置保存失败")

func toggle_settings():
	ui.legion.opened=false
	if drag in SLIDERS:save_audio()
	ui.library.cancel()
	ui.lineup_drag.cancel()
	ui.presets_open=false
	settings_open=not settings_open
	drag=""
	if screen=="battle":
		if settings_open:was_paused=pause
		set_battle_paused(settings_open or was_paused)
	ui.clear_hover()
	ui.boxes.clear()
	ui.queue_redraw()

func adjust_volume(x):
	var v=clampi(roundi((x-UI.VOLUME.position.x)*100./UI.VOLUME.size.x),0,100)
	if drag=="music_volume":
		music_mute=v==0
		if not music_mute:music_volume=v
	else:
		mute=v==0
		if not mute:volume=v
	apply_audio()

func settings_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:toggle_settings()
		elif e.keycode==KEY_M:handle("mute")
	elif e is InputEventMouseMotion and drag in SLIDERS:
		adjust_volume(e.position.x)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:
			if drag in SLIDERS:
				drag=""
				save_audio()
			return
		var control=ui.at(e.position)
		match control:
			"volume","music_volume":
				drag=control
				adjust_volume(e.position.x)
			"mute","music_mute":handle(control)
			"shake","ambience":
				if control=="shake":
					shake=not shake
					stomp_time=-1.
					show_camera(cam_display)
				else:land.set_ambience(not land.ambience)
				save_audio()
				sound("click")
			"close_settings","done":
				sound("click")
				toggle_settings()
			_:
				if not UI.SETTINGS.has_point(e.position):
					sound("click")
					toggle_settings()

func count_beat():
	var index=3-ceili(countdown)
	sfx.sequence["tick"]=index
	sfx.play("tick",float(index))

func sound(n):
	sfx.play(n)

func stop_sounds():
	sfx.stop_all()

func _exit_tree():
	music.stop()
	if not check:
		stop_sounds()
		OS.delay_msec(90)
func reset(audible:=true):
	menu("battle")
	cam_prev=0.
	cam_now=0.
	cam_display=0.
	stomp_time=-1.
	all_actors.clear()
	land.reset_field(tower.level)
	for o in sprites.values():recycle(o)
	for item in fallen:recycle(item[0])
	countdown=3.
	opening=0.
	held=""
	sprites.clear()
	effects.clear()
	clear_spells()
	fallen.clear()
	b=Battle.new()
	b.configure(tower.level,tower.roster,tower.equipped())
	ui.orders.clear(b)
	b.rng.randomize()
	b.event.connect(on_event)
	result=false
	pause=false
	seconds=0.
	ttl=0.
	if audible:count_beat()
	accumulator=0.
	alert_time=0.
	toast_limit=0.
	rate=1
	follow=true
	drag=""
	set_scroll(0.)
	fx.queue_redraw()
	ground_fx.queue_redraw()
	ui.queue_redraw()

func note(msg):
	toast=msg
	ttl=1.65

func recycle(o):
	var key=o.s.team*Battle.UNITS.size()+o.s.type
	if not pool.has(key):pool[key]=[]
	if pool[key].size()>=40:
		o.queue_free()
		return
	o.recycle()
	pool[key].append(o)

func spawn(s):
	var key=s.team*Battle.UNITS.size()+s.type
	var o
	if pool.has(key) and not pool[key].is_empty():
		o=pool[key].pop_back()
		o.reuse(s)
	else:
		o=Actor.new()
		field.add_child(o)
		o.setup(s)
	sprites[s.id]=o
	all_actors.append(o)

func warm_up():
	if warm>=4*Battle.UNITS.size():return
	var s=Battle.Soldier.new()
	s.team=floori(float(warm)/Battle.UNITS.size())%2
	s.dir=1 if s.team==0 else -1
	s.type=warm%Battle.UNITS.size()
	s.id=warm
	s.hp=Battle.UNITS[s.type].hp
	s.cap=s.hp
	var o=Actor.new()
	field.add_child(o)
	o.setup(s)
	recycle(o)
	warm+=1

func release_order():
	held=""
	if b:b.release()
	ui.queue_redraw()

func _notification(what):
	if drag in SLIDERS and what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		save_audio()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and tower and not tower.roster.is_empty():tower.save()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		drag=""
		if ui:
			ui.library.cancel()
			ui.lineup_drag.cancel()
		release_order()

func choose(i,source):
	if pause or result or not b.wave or i>=tower.roster.size():return
	i=tower.roster[i]
	ui.suppress_hover()
	held=source
	sound("click")
	b.press(i)
	if b.cooldown[0]<=0:
		note("本轮人口不足" if b.left[0]<Battle.UNITS[i].food else "金币不足")
	ui.queue_redraw()

func set_battle_paused(frozen:bool):
	release_order()
	pause=frozen
	drag=""
	ttl=0.
	ui.clear_hover()
	sfx.freeze(frozen)
	for snow in land.flakes:snow.speed_scale=0. if frozen else 1.
	ui.queue_redraw()

func handle(cmd):
	if cmd=="settings":
		sound("click")
		toggle_settings()
		return
	if cmd in ["mute","music_mute"]:
		if cmd=="mute":mute=not mute
		else:music_mute=not music_mute
		apply_audio()
		save_audio()
		if settings_open:sound("click")
		return
	if screen!="battle" or cmd in ["prepare","next","title","stages","reset"]:
		navigate(cmd)
		return
	if result:return
	if cmd=="pause":
		set_battle_paused(not pause)
		sound("click")
		return
	if pause:return
	if cmd=="speed":
		rate=3-rate
		sound("click")
	if not b.wave:return
	match cmd:
		"front":
			follow=true
			set_scroll(front())
			sound("click")
		"act":
			if b.activate_legion_skill():
				sound(Battle.LEGION_SKILLS[b.legion_skill].sound)
				note(Battle.LEGION_SKILLS[b.legion_skill].name+"  ·  已发动")
			else:
				sound("click")
				note("冷却还需 %d 秒"%ceili(b.shout[0]) if b.shout[0]>.00001 else ("没有需要治疗的友军" if b.legion_skill=="renew" else "等待友军出场"))

func set_scroll(x):
	scroll=clampf(x,0.,PAN)
	cam_prev=scroll
	cam_now=scroll
	show_camera(scroll)
	ui.queue_redraw()

func show_camera(x:float):
	cam_display=x
	var age=seconds+accumulator-stomp_time
	var kick=0.
	if shake and not result and age>=0. and age<.21:
		kick=5.5*sin(age*76.)*pow(1.-age/.21,2.)
	field.position=Vector2(-x,kick)
	fx.position=field.position
	land.road.position.y=kick
	land.pan(x)

func front():
	var lead=Battle.GATE
	var rival=Battle.WORLD-Battle.GATE
	for s in b.team[0]:lead=maxf(lead,s.x)
	for s in b.team[1]:rival=minf(rival,s.x)
	var aim=lead+180.
	if b.team[0].is_empty():aim=minf(scroll+Battle.VIEW*.5,rival-140.)
	elif rival-lead<750.:aim=(lead+rival)*.5
	return clampf(aim-Battle.VIEW*.5,0.,PAN)

func pan_map(x):
	follow=false
	set_scroll((x-UI.MAP.position.x)/UI.MAP.size.x*Battle.WORLD-Battle.VIEW*.5)

func _input(e):
	_dispatch_input(e)

func _dispatch_input(e):
	if e is InputEventMouse:
		ui.mouse=e.position
		ui.queue_redraw()
	if transition.active:return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F3:
		show_fps=not show_fps
		ui.queue_redraw()
		return
	if settings_open:
		settings_input(e)
		return
	if screen=="battle" and ui.test_bar.consume(self,e):return
	if screen=="world" and ui.world.consume(ui,e):return
	if screen=="stages" and ui.expedition.consume(ui,e):return
	if screen=="prepare":
		if ui.presets_open:
			if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
				var choice=ui.at(e.position)
				ui.suppress_hover()
				if choice is String:handle(choice)
				else:ui.presets_open=false
			elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
				ui.presets_open=false
			return
		if not ui.library.tracking and ui.lineup_drag.source<0 and not ui.lineup_drag.sliding and ui.legion.consume(self,e):return
		if ui.library.consume(e):return
		if ui.lineup_drag.consume(e):return
	if screen!="battle":
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			ui.suppress_hover()
			var cmd=ui.at(e.position)
			if cmd is String:handle(cmd)
		elif e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE:
				match screen:
					"prepare":navigate("stages")
					"stages":navigate("world")
					"world":navigate("modes")
					"modes":navigate("title")
			elif e.keycode in [KEY_ENTER,KEY_SPACE]:
				match screen:
					"title":navigate("play")
					"modes":navigate("climb")
					"world":navigate("region_%d"%ui.world.focus)
					"stages":navigate("level_%d"%ui.expedition.current)
					"prepare":navigate("challenge")
		return
	if e is InputEventMouseButton:
		if not e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT and held=="mouse":release_order()
			drag=""
			return
		if e.button_index!=MOUSE_BUTTON_LEFT:return
		var id=ui.at(e.position)
		if pause and (id is int or id in ["act","map","front"]):return
		ui.suppress_hover()
		if id is int:choose(id,"mouse")
		elif id is String and id!="map":handle(id)
		elif b.wave and not pause and not result:
			if id=="map":
				drag="map"
				pan_map(e.position.x)
			elif e.position.y<UI.BOTTOM:drag="field"
	if e is InputEventMouseMotion and held=="mouse" and not is_same(ui.at(e.position),tower.roster.find(b.selected[0])):
		release_order()
	if e is InputEventMouseMotion and not drag.is_empty() and not pause and not result:
		if drag=="map":pan_map(e.position.x)
		elif absf(e.relative.x)>0:
			follow=false
			set_scroll(scroll-e.relative.x)
	if e is InputEventKey and not e.echo:
		var idx=KEYSET.find(e.physical_keycode)
		if not e.pressed:
			if idx>=0 and held==str(idx):release_order()
			return
		if result:
			if ui.report.age<.30:return
			if e.keycode in [KEY_ENTER,KEY_SPACE]:handle("next" if b.won==0 and tower.can_play(b.level+1) else "reset")
			elif e.keycode==KEY_ESCAPE:navigate("stages" if b.won==0 else "prepare")
			return
		if e.keycode==KEY_ESCAPE:handle("pause");return
		if pause:return
		if idx>=0:choose(idx,str(idx))
		match e.keycode:
			KEY_SPACE,KEY_ENTER:handle("act")
			KEY_F:handle("front")
			KEY_TAB:handle("speed")
			KEY_M:handle("mute")

func on_event(kind,s,other,value):
	sfx.battle_event(kind,s,other,cam_display)
	land.grass_event(kind,s,seconds,other)
	match kind:
		"spawn":
			if s.team==0:ui.orders.deploy(b,s.type)
			spawn(s)
		"fall":
			all_actors.erase(sprites[s.id])
			sprites[s.id].fall()
			fallen.append([sprites[s.id],seconds])
			sprites.erase(s.id)
			add_fx("dust",s,null,.36)
		"pay":
			ui.orders.payday(b,value)
		"evolve":
			sprites[s.id].evolved_at=s.age
			add_fx(kind,s,null,.72,1)
			if not s.team and seconds>toast_limit:
				note("小雪怪进化为狂暴雪怪！")
				toast_limit=seconds+4.
		"hit":
			if s.type==1 and sprites[s.id].dash_fx and sprites[s.id].dash_fx.visible and sprites[s.id].dashing:
				sprites[s.id].dash_fx.landed(s,other,Battle.UNITS[other.type].size)
			elif s.type==2:
				for spell in spells:
					if not spell.landed and spell.caster==s and spell.target==other:
						spell.landed=true
						spell.travel=seconds-spell.born
						break
			else:add_fx("strike",other,s,.27,value)
			if s.type==0 and s.shield_bash:add_fx("bash",s,other,.29)
			if s.type==3:add_fx("slam",other,s,.48,s.evo)
		"rend":add_fx("rend",other,s,.26)
		"bolt":cast_spell(s,other,value)
		"arrow","seed":
			add_fx(kind,s,other,value)
		"heal":add_fx(kind,s,null,.47)
		"stomp":
			if absf(other.x-cam_display-800.)<980.:
				fx_push(kind,Vector2(other.x,other.y),null,.57,0,s.dir)
				if shake and seconds-stomp_time>.42:stomp_time=seconds
		"blink":add_fx(kind,s,null,.35)
		"cannon":
			var origin=land.towers[1-s.team].fire(3.+seconds-Battle.STEP)
			fx_push(kind,origin,s,value,s.team,-s.dir)
		"chain":cast_spell(s,other,0.,value)
		"siege":
			if s.team:alert_time=2.2
			add_fx(kind,s,null,.34,value)
		"defend":add_fx("guard",s,null,.24)
		"boost":
			if s.team==1 and s.id%3==0:add_fx(kind,s,null,.65,value)
		"dash":
			sprites[s.id].launch_dash(other)

func cast_spell(s,target,duration,index=0):
	if spells.size()>=120:return
	var spell
	if spell_pool.is_empty():
		spell=Spell.new()
		fx.add_child(spell)
		spell.z_index=-350
	else:spell=spell_pool.pop_back()
	spell.start(s,target,duration,seconds,index)
	spells.append(spell)

func recycle_spell(i):
	var spell=spells.pop_at(i)
	spell.hide()
	spell.target=null
	spell.caster=null
	spell_pool.append(spell)

func clear_spells():
	while not spells.is_empty():recycle_spell(spells.size()-1)

func add_fx(kind,s,t,dur,v=0):
	if effects.size()>=120 or absf(s.x-scroll-800.)>1250.:return
	fx_push(kind,Vector2(s.x,s.y),t,dur,v,s.dir)

func fx_push(kind,p,target,duration,value,dir):
	var e=fx_free.pop_back() if not fx_free.is_empty() else [null,null,null,null,null,null,null]
	e[0]=kind
	e[1]=p
	e[2]=target
	e[3]=duration
	e[4]=duration
	e[5]=value
	e[6]=dir
	effects.append(e)

func paint_ground():
	for e in effects:
		if e[0]!="stomp":continue
		var u=clampf(1.-(e[3]-accumulator)/e[4],0.,1.)
		Impact.stomp(ground_fx,e[1],u,land.spring)

func paint_fx():
	spell_lights.begin()
	# The skill nodes draw their own projectiles. Follow them with the terrain lights.
	for spell in spells:
		if not spell.visible:continue
		if spell.branch:
			spell_lights.cast(spell.position+spell.marks[0]*spell.scale,Color("c478ff"),.54*(1.-spell.clock/.23))
		elif spell.clock<spell.travel:
			var tip=spell.position+spell.flight(spell.clock/spell.travel)*spell.scale
			spell_lights.cast(tip,Color("d058ff"),.66)
	for e in effects:
		var k=e[0]
		if e[1].x<scroll-420. or e[1].x>scroll+2020.:continue
		var p=e[1]
		var u=clampf(1.-(e[3]-accumulator)/e[4],0.,1.)
		var a=1-u
		var v=e[5]
		var d=e[6]
		var end=e[2]
		var col=Color("a8edff") if v!=1 else Color("ff7b2d")
		match k:
			"cannon":
				var target=Vector2(end.x,end.y-39)
				var tip=Crystal.projectile(fx,p,target,u*e[4],e[4],v==1)
				spell_lights.cast(tip,Crystal.BLUE if v else Crystal.RED,.65)
			"arrow","seed":
				var q=Vector2(end.x,end.y-39)
				var start=p+Vector2(13*d,-47)
				var tip=start.lerp(q,u)-Vector2(0,66*sin(PI*u))
				var line=(q-start-Vector2(0,205*cos(PI*u))).normalized()
				if k=="arrow":
					fx.draw_line(tip-line*27,tip,Color("6e341d"),2.6,true)
					fx.draw_colored_polygon([tip+line*7,tip-line*4+line.orthogonal()*4,tip-line*4-line.orthogonal()*4],Color("1a294e"))
				else:
					var c=Color("50f997")
					spell_lights.cast(tip,c,.28)
					var r=5.
					fx.draw_line(tip-line*40,tip,Color(c,.65),r,true)
					fx.draw_circle(tip,r*1.8,Color(c,.38))
					fx.draw_circle(tip,r,c)
					fx.draw_circle(tip,r*.58,Color.WHITE)
			"heal":
				p.y-=55+45*u
				fx.draw_line(p-Vector2(11,0),p+Vector2(11,0),Color("29e183",a),6)
				fx.draw_line(p-Vector2(0,11),p+Vector2(0,11),Color("29e183",a),6)
			"stomp":Impact.debris(fx,p,u,land.spring)
			"blink":
				fx.draw_set_transform(p,0.,Vector2(1.,.4))
				fx.draw_arc(Vector2.ZERO,18+u*66,0,TAU,36,Color("ad63ff",a),8.*a,true)
				fx.draw_set_transform(Vector2.ZERO)
			"bolt","chain":
				var q=Vector2(end.x,end.y-51)
				var from=p+Vector2(0,-51) if k=="chain" else p+Vector2(d*Actor.OWL.GEM.x,Actor.OWL.GEM.y)*(Battle.UNITS[2].size/Actor.OWL.HEIGHT)
				if k=="chain":
					spell_lights.cast(q,Color("c478ff"),a*.54)
					fx.draw_line(from,q,Color("cd8bff",a),5,true)
				else:
					var tip=from.lerp(q,u)-Vector2(0,75*sin(PI*u))
					spell_lights.cast(tip,Color("d058ff"),.66)
					var tail=Vector2(from.x-q.x,from.y-q.y+75.*PI*cos(u*PI)).normalized()
					fx.draw_line(tip,tip+tail*36.,Color("8855e7"),6,true)
					fx.draw_line(tip,tip+tail*25.,Color("e694ff"),2,true)
					fx.draw_circle(tip,14,Color(.54,.2,1.,.4))
					Actor.OWL.spark(fx,tip,17.,Actor.OWL.PINK)
					Actor.OWL.spark(fx,tip,12.,Color.WHITE)
					Actor.OWL.spark(fx,tip+tail*26.,5.,Actor.OWL.STAR)
			"bash":
				var center=p+Vector2(d*31,-38)
				var angle=0. if d>0 else PI
				var radius=29.+32.*(1.-a*a)
				fx.draw_arc(center,radius,angle-1.08,angle+1.08,22,Color("13bdb7",a*.85),10.*a,true)
				fx.draw_arc(center,radius+2.,angle-.97,angle+.97,22,Color("fff6be",a),4.*a,true)
				for j in 5:
					var ray=Vector2.from_angle(angle+(j-2)*.46)
					fx.draw_line(center+ray*radius,center+ray*(radius+15.*a),Color("ffcd61",a),3.*a,true)
			"rend":
				for j in 3:
					var c=p+Vector2((j-1)*12,-48)
					var trail=Vector2(d*25,-38)
					fx.draw_line(c-trail*u,c+trail*a,Color("20385c",a),6.*a,true)
					fx.draw_line(c-trail*u,c+trail*a,Color("59ffff",a),3.*a,true)
			"slam":
				for j in 7:
					var q=p+Vector2((j-3)*(12+u*17),0)
					var tall=sin(u*PI)*(36+23*(j%2))
					if tall>1:
						var apex=q+Vector2((j-3)*9,-tall)
						fx.draw_colored_polygon([q-Vector2(10,0),q+Vector2(10,0),apex],Color(col,a))
						fx.draw_line(q,apex,Color(Color.WHITE,a),2)
			"evolve":spell_lights.cast(p-Vector2(0,52),col,a*.68)
			"boost":
				fx.draw_arc(p-Vector2(0,52),18+86*u,0,TAU,54,Color("ffca49",a),3*a,true)
			"strike","siege","guard","dust":
				if k=="siege":p.x=Battle.WORLD-Battle.GATE if d>0 else Battle.GATE
				p.y-=48
				for j in 7:
					var r=Vector2.from_angle(j*.898)
					fx.draw_line(p+r*(5+24*u),p+r*(15+32*u),Color("ffdc6a" if k!="dust" else "ffffff",a),4*a,true)
				if v>=56 and k!="siege":ui.number(fx,p+Vector2(-22,-36-32*u),str(v),a)
	spell_lights.finish()

func tick():
	if result:return
	seconds+=Battle.STEP
	alert_time-=Battle.STEP
	b.advance()
	if b.won>=0:
		release_order()
		result=true
		ui.test_bar.opened=false
		if b.won==0:save_error=not tower.win()
		stop_sounds()
		ui.report.age=0.
		if b.towers.has(0):
			follow=false
			var base=land.towers[b.towers.find(0)]
			if absf(base.position.x-cam_display-800.)>660.:
				set_scroll(base.position.x-800.)
			ui.report.age=-ui.report.BREAK_LEAD
			sound("break")
		sound(["victory","defeat","draw"][b.won])
	for i in range(fallen.size()-1,-1,-1):
		var progress=(seconds-fallen[i][1])/fallen[i][0].fall_time
		if progress>=1.:
			recycle(fallen[i][0])
			fallen.remove_at(i)
		else:fallen[i][0].fade(progress)
	for i in range(effects.size()-1,-1,-1):
		effects[i][3]-=Battle.STEP
		if effects[i][3]<=0:
			effects[i][2]=null
			fx_free.append(effects[i])
			effects.remove_at(i)
	cam_prev=scroll
	if follow:
		var dest=front()
		scroll=move_toward(scroll,dest,minf(27.,absf(dest-scroll)*.115))
	cam_now=scroll
	land.interact(b,seconds)

func render_units(dt):
	for o:Actor in all_actors:
		var visible_now=o.s.x>=scroll-164 and o.s.x<scroll+1764
		if o.visible!=visible_now:o.visible=visible_now
		if visible_now:o.sync(dt,o.s.buff>0)
	if not result:sfx.march(all_actors,cam_display,land.spring)
	ui.queue_redraw()

func update_battle_clock():
	var clock=seconds+accumulator+3.-countdown
	RenderingServer.global_shader_parameter_set("battle_clock",clock)
	land.pose_crystals(clock)

func _process(delta):
	if check:return
	var duck=not mute and Time.get_ticks_msec()<sfx.duck_until
	if result:music.target=-20. if not mute else -6.
	elif pause or settings_open:music.target=-8.
	elif duck:music.target=-5.
	elif screen=="battle":music.target=-2.
	else:music.target=0.
	fps_clock+=delta
	frames+=1
	if fps_clock>=.5:
		last_fps=roundi(frames/fps_clock)
		frames=0
		fps_clock=0.
	ttl-=delta
	if transition.active:
		transition.advance(self,delta)
		return
	transition.advance_tail(self,delta)
	if screen!="battle":
		if screen=="stages":ui.expedition.update(tower,delta)
		if screen=="world" and not settings_open:ui.world.update(ui,delta)
		if screen in ["prepare","stages","world"] or show_fps:ui.queue_redraw()
		return
	if not pause and countdown>0:
		warm_up()
		var previous=ceili(countdown)
		countdown=maxf(0.,countdown-minf(delta,.1))
		update_battle_clock()
		if countdown==0.:
			b.start()
			sound("start")
			opening=.82
		elif ceili(countdown)!=previous:count_beat()
		ui.queue_redraw()
		return
	if not pause and not result and b.wave:
		opening=maxf(0.,opening-delta)
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT):
			follow=false
			set_scroll(scroll+delta*1020.*(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT))))
		accumulator+=minf(delta,.16)*rate
		var advanced=0.
		while accumulator>=Battle.STEP:
			tick()
			accumulator-=Battle.STEP
			advanced+=Battle.STEP
		update_battle_clock()
		if advanced>0.:render_units(advanced)
		var alpha=accumulator/Battle.STEP
		show_camera(lerpf(cam_prev,cam_now,alpha))
		for o:Actor in all_actors:
			if o.visible:o.present(alpha)
		auras.update(all_actors)
		for i in range(spells.size()-1,-1,-1):
			if not spells[i].update(seconds+accumulator,cam_display,sprites):recycle_spell(i)
		if not effects.is_empty() or advanced>0:
			fx.queue_redraw()
			ground_fx.queue_redraw()
	else:ui.queue_redraw()
