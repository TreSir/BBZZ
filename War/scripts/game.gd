extends Node2D
const Battle=preload("res://scripts/battle.gd")
const Actor=preload("res://scripts/soldier.gd")
const UI=preload("res://scripts/ui.gd")
const Tower=preload("res://scripts/tower.gd")
const Crystal=preload("res://scripts/skywing.gd")
const Landscape=preload("res://scripts/landscape.gd")
var battlefield=CanvasLayer.new()
var land=Landscape.new()
var tower=Tower.new()
var duel=preload("res://scripts/duel.gd").new()
var screen="title"
var perf_mode=false
var pending_save=-1
var pending_unit=-1
var show_fps=false
var show_damage=true
var shake=true
var stomp_time=-1.
var strike_time=-1.
var last_fps=0
var frames=0
var fps_clock=0.
var fx_free=[]
const Melee=preload("res://fx/skills/melee_field.gd")
const Spell=preload("res://fx/skills/battle_spell.gd")
var spells=[]
var spell_pool=[]
var all_actors=[]
var cam_prev=0.
var cam_now=0.
var cam_display=0.
var save_error=false
const KEYSET=[KEY_Q,KEY_W,KEY_E,KEY_R,KEY_T,KEY_Y,KEY_U,KEY_I]
var b
const PAN=Battle.WORLD-Battle.VIEW
var field=Node2D.new()
var fx=Node2D.new()
var ground_fx=Node2D.new()
var warband=preload("res://fx/skills/warband_field.gd").new()
var auras=preload("res://scripts/legion_fx.gd").new()
var spell_lights=preload("res://scripts/spell_lights.gd").new()
var ui=UI.new()
var touch=preload("res://scripts/touch_input.gd").new()
var mobile=OS.has_feature("mobile")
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
var aiming=false
var placing=false
var pool={}
var warm=0
var scroll=0.
var follow=true
var drag=""
var accumulator=0.
var alert_time=0.
var toast_limit=0.

func _ready():
	if Battle.UNITS.is_empty():
		get_tree().quit(1)
		return
	perf_mode="--benchmark" in OS.get_cmdline_user_args()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	battlefield.name="Battlefield"
	battlefield.layer=-1
	add_child(battlefield)
	battlefield.add_child(land)
	fx.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	battlefield.add_child(field)
	battlefield.add_child(fx)
	fx.z_index=2000
	fx.add_child(spell_lights)
	fx.add_child(warband)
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
	cancel_aim()
	touch.cancel(self)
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
	if next=="title":ui.summit.enter()
	else:ui.summit.leave()
	ui.legion.opened=false
	ui.test_bar.opened=false
	select_music()
	ui.presets_open=false
	ui.library.cancel()
	ui.camp.cancel()
	ui.lineup_drag.cancel()
	if next=="prepare":
		ui.lineup_drag.reset_scroll()
		ui.camp.enter()
		ui.preview=tower.roster.front() if not tower.roster.is_empty() else -1
		ui.library.filter_by(0)
		ui.library.back.queue_redraw()
	if not perf_mode:
		Engine.max_fps=240 if screen=="battle" and not mobile else 60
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
	if duel.active:
		if cmd in ["title","stages","modes"]:
			duel.action(self,"lanback")
			return
		if cmd=="challenge":
			duel.action(self,"lanready")
			return
		if cmd in ["next","reset","world","prepare"]:return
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
	if cmd=="duel":
		duel.action(self,cmd)
		return
	var parts=cmd.split("_")
	var idx=int(parts[1]) if parts.size()>1 else -1
	if parts[0]=="filter":
		ui.library.filter_by(idx)
		sound("click")
		return
	if parts[0]!="save":pending_save=-1
	if parts[0]!="slot":pending_unit=-1
	match parts[0]:
		"theme":
			if screen!="modes" or settings_open or idx==ui.modes.theme_id:return
			ui.modes.select_theme(idx)
			save_audio()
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
		"versus":
			if duel.phase=="play":reset(false)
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
		music.select(music.GRASS if duel.in_room or Tower.spring(tower.level) else music.SNOW)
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
		ui.modes.select_theme(int(cfg.get_value("display","mode_theme",1)))
		show_damage=bool(cfg.get_value("display","damage",true))
		show_fps=bool(cfg.get_value("display","fps",false))
		shake=bool(cfg.get_value("display","shake",true))
		land.set_ambience(bool(cfg.get_value("display","ambience",true)))
		volume=clampi(int(cfg.get_value("audio","volume",100)),1,100)
		mute=bool(cfg.get_value("audio","mute",false))
		music_volume=clampi(int(cfg.get_value("audio","music_volume",45)),1,100)
		music_mute=not bool(cfg.get_value("audio","music_enabled",false))
	apply_audio()

func save_audio():
	var cfg=ConfigFile.new()
	cfg.set_value("display","mode_theme",ui.modes.theme_id)
	cfg.set_value("display","damage",show_damage)
	cfg.set_value("display","fps",show_fps)
	cfg.set_value("display","shake",shake)
	cfg.set_value("display","ambience",land.ambience)
	cfg.set_value("audio","volume",volume)
	cfg.set_value("audio","mute",mute)
	cfg.set_value("audio","music_volume",music_volume)
	cfg.set_value("audio","music_enabled",not music_mute)
	if cfg.save(audio_path)!=OK:push_warning("声音设置保存失败")

func toggle_settings():
	touch.cancel(self)
	ui.legion.opened=false
	if drag in SLIDERS:save_audio()
	ui.library.cancel()
	ui.camp.cancel()
	ui.lineup_drag.cancel()
	ui.presets_open=false
	settings_open=not settings_open
	drag=""
	if screen=="battle":
		if settings_open:was_paused=pause
		if duel.in_room:
			cancel_aim()
			release_order()
		else:set_battle_paused(settings_open or was_paused)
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
			"shake","ambience","damage","fps":
				match control:
					"shake":
						shake=not shake
						stomp_time=-1.
						strike_time=-1.
						show_camera(cam_display)
					"ambience":land.set_ambience(not land.ambience)
					"damage":show_damage=not show_damage
					"fps":show_fps=not show_fps
				ui.queue_redraw()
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
	duel.leave()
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
	strike_time=-1.
	visible_count=0
	all_actors.clear()
	land.reset_field(7 if duel.in_room else tower.level)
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
	if duel.phase=="play":
		b.configure_duel(duel.side,duel.rosters,duel.leaders,duel.match_seed)
	else:
		b.configure(tower.level,tower.roster,tower.equipped(),[],[tower.equipped()])
		b.rng.randomize()
	sfx.local_side=b.local_side
	ui.orders.clear(b)
	ui.legion.reset_motion()
	b.event.connect(on_event)
	b.combat_event.connect(on_combat_event)
	result=false
	pause=false
	seconds=0.
	ttl=0.
	if audible:count_beat()
	accumulator=0.
	alert_time=0.
	toast_limit=0.
	rate=1
	for snow in land.flakes:snow.speed_scale=1.
	follow=true
	drag=""
	set_scroll(PAN if b.local_side else 0.)
	fx.queue_redraw()
	ground_fx.queue_redraw()
	ui.queue_redraw()

func note(msg):
	toast=msg
	ttl=1.65

func recycle(o):
	if ui.inspected_actor==o:ui.highlight(null)
	var key=-1-o.s.team if o.s.summoned else o.s.team*Battle.UNITS.size()+o.s.type
	if not pool.has(key):pool[key]=[]
	if pool[key].size()>=40:
		o.queue_free()
		return
	o.recycle()
	pool[key].append(o)

func spawn(s):
	var key=-1-s.team if s.summoned else s.team*Battle.UNITS.size()+s.type
	var o
	if pool.has(key) and not pool[key].is_empty():
		o=pool[key].pop_back()
		o.reuse(s)
	else:
		o=Actor.new()
		field.add_child(o)
		o.setup(s)
	o.scale=Vector2.ONE*s.rank_scale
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
	if duel.held_slot>=0:
		duel.order("up")
		duel.held_slot=-1
	elif b and not b.duel:b.release()
	ui.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if transition.active:return
		touch.cancel(self)
		if screen=="title" and not settings_open:
			get_tree().quit()
			return
		var back=InputEventKey.new()
		back.keycode=KEY_ESCAPE
		back.pressed=true
		_dispatch_input(back)
		return
	if drag in SLIDERS and what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		save_audio()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and tower and not tower.roster.is_empty():tower.save()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		cancel_aim()
		touch.cancel(self)
		drag=""
		if ui:
			ui.library.cancel()
			ui.camp.cancel()
			ui.lineup_drag.cancel()
		release_order()
		if mobile and screen=="battle" and not result and not duel.in_room:
			if settings_open:was_paused=true
			elif not pause:set_battle_paused(true)

func choose(i,source):
	if pause or result or not b.wave or i<0 or i>=b.allowed.size():return
	var slot=i
	i=b.allowed[i]
	ui.suppress_hover()
	held=source
	sound("click")
	if b.duel:
		duel.held_slot=slot
		duel.order("down",i)
		return
	b.press(i)
	if b.cooldown[0]<=0:
		note("本轮人口不足" if b.left[0]<Battle.UNITS[i].food else "金币不足")
	ui.queue_redraw()

func set_battle_paused(frozen:bool):
	cancel_aim()
	touch.cancel(self)
	release_order()
	pause=frozen
	drag=""
	ttl=0.
	ui.clear_hover()
	sfx.freeze(frozen)
	for snow in land.flakes:snow.speed_scale=0. if frozen else float(rate)
	ui.queue_redraw()

func handle(cmd):
	if cmd.begins_with("lan") or cmd.begins_with("join_") or cmd.begins_with("digit_"):
		sound("click")
		duel.action(self,cmd)
		return
	if duel.in_room and cmd in ["pause","speed"]:
		if cmd=="pause":duel.pause_button(self)
		return
	if cmd=="replay_title" and screen=="title":
		sound("click")
		ui.summit.enter(true)
		ui.queue_redraw()
		return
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
		for snow in land.flakes:snow.speed_scale=float(rate)
		sound("click")
	if not b.wave:return
	match cmd:
		"front":
			follow=true
			set_scroll(front())
			sound("click")
		"act":
			if Battle.LEGION_SKILLS[b.legion_skill].has("radius") and b.shout[b.local_side]<=.00001:
				if aiming:cancel_aim()
				else:
					touch.cancel_camera(self)
					aiming=true
					ttl=0.
				ui.queue_redraw()
			else:cast_skill()

func cancel_aim():
	aiming=false
	placing=false

func aim_point(pos:Vector2)->Vector2:
	return Vector2(clampf(pos.x+cam_display,0.,Battle.WORLD),clampf(pos.y,Battle.TOP,Battle.BOTTOM))

func cast_skill(point:=Vector2.INF):
	if b.duel:
		duel.order("cast",roundi(point.x) if point.is_finite() else -1,roundi(point.y) if point.is_finite() else -1)
		cancel_aim()
		return
	skill_feedback(b.activate_legion_skill(point))

func skill_feedback(activated):
	ui.legion.press(activated)
	if activated:
		cancel_aim()
		sound(Battle.LEGION_SKILLS[b.legion_skill].sound)
		note(Battle.LEGION_SKILLS[b.legion_skill].name+"  ·  已发动")
	else:
		sound("click")
		if b.shout[b.local_side]>.00001:note("冷却还需 %d 秒"%ceili(b.shout[b.local_side]))
		elif aiming or b.legion_skill=="bastion":note("范围内没有友军，请重新选点")
		else:note("没有需要治疗的友军" if b.legion_skill=="renew" else "等待友军出场")

func aim_input(e):
	if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed:
		cancel_aim()
		return true
	if not e is InputEventMouseButton:return false
	if e.button_index==MOUSE_BUTTON_RIGHT:
		cancel_aim()
		return true
	if e.button_index!=MOUSE_BUTTON_LEFT:return false
	var field_hit=Rect2(0,105,1600,UI.BOTTOM-105).has_point(e.position) and ui.at(e.position)==null
	if e.pressed and field_hit:
		placing=true
		return true
	if not e.pressed and placing:
		placing=false
		if field_hit:cast_skill(aim_point(e.position))
		return true
	return false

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
	elif shake and not result:
		var t=(seconds+accumulator-strike_time)/.13
		if t>=0. and t<1.:kick=2.5*sin(t*TAU)*pow(1.-t,2.)
	field.position=Vector2(-x,kick)
	fx.position=field.position
	land.road.position.y=kick
	land.pan(x)
	# Sample after camera interpolation so the fracture field stays on the unit.
	for item in fallen:
		var actor:Actor=item[0]
		actor.visible=actor.position.x>=x-210. and actor.position.x<x+1810.
		if actor.visible:actor.fade((seconds+accumulator-item[1])/actor.fall_time)

func front():
	var lead=Battle.GATE
	var rival=Battle.WORLD-Battle.GATE
	for s in b.team[0]:lead=maxf(lead,s.x)
	for s in b.team[1]:rival=minf(rival,s.x)
	if b.local_side:
		var center=rival-180.
		if b.team[1].is_empty():center=maxf(scroll+Battle.VIEW*.5,lead+140.)
		elif rival-lead<750.:center=(lead+rival)*.5
		return clampf(center-Battle.VIEW*.5,0.,PAN)
	var aim=lead+180.
	if b.team[0].is_empty():aim=minf(scroll+Battle.VIEW*.5,rival-140.)
	elif rival-lead<750.:aim=(lead+rival)*.5
	return clampf(aim-Battle.VIEW*.5,0.,PAN)

func pan_map(x):
	follow=false
	set_scroll((x-UI.MAP.position.x)/UI.MAP.size.x*Battle.WORLD-Battle.VIEW*.5)

func _input(e):
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		touch.consume(self,e)
		return
	_dispatch_input(e)

func _dispatch_input(e):
	if e is InputEventMouse:
		ui.mouse=e.position
		ui.queue_redraw()
	if transition.active:return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F3:
		show_fps=not show_fps
		save_audio()
		ui.queue_redraw()
		return
	if settings_open:
		settings_input(e)
		return
	if screen=="lan" and e is InputEventKey and e.pressed:
		if e.keycode==KEY_ESCAPE:handle("lanback")
		elif duel.phase=="ip":
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:handle("lanjoin")
			elif e.keycode==KEY_BACKSPACE:handle("digit_del")
			elif e.ctrl_pressed and e.keycode==KEY_V:
				duel.digits=DisplayServer.clipboard_get().strip_edges().left(15)
				if not duel.link.local(duel.digits):duel.digits=""
			elif e.unicode>=46 and e.unicode<=57 and e.unicode!=47:handle("digit_"+String.chr(e.unicode))
		return
	if screen=="battle" and not (b.duel and pause) and ui.test_bar.consume(self,e):return
	if aiming and aim_input(e):return
	if screen=="world" and ui.world.consume(ui,e):return
	if screen=="stages" and ui.expedition.consume(ui,e):return
	if screen=="prepare":
		if duel.phase=="camp" and duel.ready[duel.side]:
			if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:handle("lanready")
			elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
				var key=ui.at(e.position)
				if key in ["lanback","lanready","settings"]:handle(key)
			return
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
		if not ui.library.tracking and ui.lineup_drag.source<0 and not ui.lineup_drag.sliding and not duel.in_room and ui.camp.consume(ui,e):return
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
	if e is InputEventMouseMotion and held=="mouse" and not is_same(ui.at(e.position),duel.held_slot if b.duel else b.allowed.find(b.selected[0])):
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
			if b.duel:
				if e.keycode==KEY_ESCAPE:handle("lanback")
				elif e.keycode in [KEY_ENTER,KEY_SPACE]:handle("lanagain")
				return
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

func on_combat_event(kind,_source,_target,value):
	match kind:
		"kill":sfx.animal_event(kind,_source,_target,cam_display)
		"damage":
			sfx.contact(_source,_target,value,cam_display)
			if sprites.has(_target.id):
				sprites[_target.id].take_impact(_source,value)
		"test_action":
			if _source==b.local_side:ui.test_bar.applied(self,_target,value)
		"pickup":note("截获军资  +%d 金  ·  本局已获 %d 金"%[value,b.loot_gold])
		"phase":note("象王狂暴！震击范围扩大，间隔缩短")
		"commander_down":note("象王倒下！敌方水晶解除护封，耐久 -%d"%value if value>0 else "神射手已被击败，箭雨停止")
		"impact":
			if absf(_target.x-cam_display-800.)<1000.:
				sound("stomp" if b.encounter.boss else "arrow")
				if shake and b.encounter.boss:stomp_time=seconds

func on_event(kind,s,other,value):
	sfx.battle_event(kind,s,other,cam_display)
	land.grass_event(kind,s,seconds,other)
	match kind:
		"spawn":
			if not s.summoned and s.team==b.local_side:ui.orders.deploy(b,s.type)
			spawn(s)
		"summon_pop","wisp_mist":
			var at=Vector2(s.x,s.y)
			warband.add(kind,at,at,s.dir,.5 if kind=="summon_pop" else .4,0,0.)
			var actor=sprites[s.id]
			sprites.erase(s.id)
			all_actors.erase(actor)
			recycle(actor)
		"summon_cast":
			warband.add(kind,Vector2(s.x,s.y),Vector2(other.x,other.y),s.dir,.66,0,0.,null,0.,0,s)
		"thorns_burst":
			var at=Vector2(s.x,s.y)
			warband.add(kind,at,at,s.dir,.62,0,0.)
		"fall":
			all_actors.erase(sprites[s.id])
			sprites[s.id].fall(other)
			fallen.append([sprites[s.id],seconds])
			sprites.erase(s.id)
			add_fx("soil" if land.terrain in ["meadow","forge"] else "snow",s,null,.43)
		"pay":
			ui.orders.payday(b,value)
		"evolve":
			sprites[s.id].evolved_at=s.age
			add_fx(kind,s,null,.72,1)
			if s.team==b.local_side and seconds>toast_limit:
				note("小雪怪进化为狂暴雪怪！")
				toast_limit=seconds+4.
		"hit":
			if shake and value>=50 and s.type in [3,9] and seconds-strike_time>.54 and absf(other.x-cam_display-800.)<760.:strike_time=seconds
			if s.type==1 and sprites.has(s.id) and sprites[s.id].dash_fx and sprites[s.id].dash_fx.visible and sprites[s.id].dashing:
				sprites[s.id].dash_fx.landed(s,other,Battle.height(other))
			elif s.type==2:land_spell(s,other)
			elif s.type==Battle.PORCUPINE:warband.add("thorn_hit",Vector2(s.x,s.y),Vector2(other.x,other.y),s.dir,.33,0,Battle.height(other),null,0.,value)
			elif s.type>=4 and s.type<=9:warband.hit(s,other,value)
			elif s.type==3:
				Melee.Yeti.strike(self,s,Vector2(other.x,other.y),value)
			elif s.type==0 and s.shield_bash:melee_hit("bash",other,s.dir,.43,value)
			elif s.type==10:melee_hit("bite",other,s.dir,.24,value)
			elif s.type==1:melee_hit("saber",other,s.dir,.29,value)
			else:melee_hit("strike",other,s.dir,.26,value)
		"intercept":
			melee_at("parry",Vector2(s.x+53.*s.dir,s.y-41.),s.dir,.30,0)
			if other!=s:warband.add("cover",Vector2(s.x+35.*s.dir,s.y-40.),Vector2.ZERO,s.dir,.32,0,Battle.height(other),other)
		"snowball":
			warband.add(kind,Vector2(s.x+21.*s.dir,s.y-34.),Vector2.ZERO,s.dir,value,0,Battle.height(other),other)
		"snow_hit":
			warband.add("powder",Vector2.ZERO,Vector2(other.x,other.y),s.dir,.28,0,Battle.height(other))
		"rush_impact","break_rush":
			var broken=kind=="break_rush"
			var point=Vector2(s.x,s.y)
			var tooth=warband.Mammoth.tusk_at(24)
			if broken and sprites.has(s.id):
				var actor=sprites[s.id]
				tooth=warband.Mammoth.tusk_at(clampi(actor.last_pose-actor.TECH,0,23))
			point.x+=tooth.x*s.dir
			if broken or value>0:
				warband.add("icebreak",Vector2(s.x,s.y),point,s.dir,.58,int(broken),-tooth.y,null,0.,0,s)
			if shake and value>0 and absf(point.x-cam_display-800.)<850. and seconds-strike_time>.54:strike_time=seconds
		"rend":melee_hit("rend",other,s.dir,.42,0)
		"bolt":cast_spell(s,other,value)
		"shell","festival","beat","echo","chill","pool_ball","ember":
			var aim=Vector2.ZERO if other else land.towers[1-s.team].aim(3.+seconds+value,s.id)
			var h=Battle.height(other) if other and kind!="pool_ball" else 0.
			warband.add(kind,Vector2(s.x,s.y),aim,s.dir,value,0,h,other,0.,0,s)
			if kind=="echo" and sprites.has(s.id):sprites[s.id].borrow_pose()
		"pop","beat_hit","echo_hit","chill_hit","ember_hit","wisp_hit":
			var h=Battle.height(other)
			if kind=="wisp_hit" and sprites.has(s.id):
				sprites[s.id].wisp_contact(Vector2(other.x,other.y-h*.47))
			warband.add(kind,Vector2(s.x,s.y),Vector2(other.x,other.y),s.dir,.4 if kind=="echo_hit" else .32,0,h,null,0.,value)
		"resonate":
			warband.add(kind,Vector2(s.x,s.y),Vector2(other.x,other.y),s.dir,.4,0,0.)
		"bounce":
			var h=Battle.height(other)
			warband.add(kind,Vector2(other.x,other.y-h*.47),value,s.dir,Battle.BOUNCE_TICKS*Battle.STEP,0,0.)
		"fireworks":
			warband.add(kind,value,value,s.dir,.72,0,0.)
			sfx.at("festival",value.x,cam_display)
		"arrow","seed":
			var aim=Vector2.ZERO if other else land.towers[1-s.team].aim(3.+seconds+value,s.id)
			warband.projectile(s,other,value,aim)
		"pinions":
			var h=Battle.height(other)
			warband.add(kind,Vector2(s.x,s.y),Vector2(other.x,other.y),s.dir,.43,0,h)
		"heal":
			if other and other.type==8:
				warband.add("bloom",Vector2(other.x,other.y),Vector2.ZERO,other.dir,.83,0,Battle.UNITS[s.type].size,s)
			elif s.type==10 and s==other:add_fx("drain",s,s,.53)
			else:add_fx(kind,s,null,.47)
		"stomp":
			if absf(other.x-cam_display-800.)<980.:
				warband.add(kind,Vector2(s.x,s.y),Vector2(other.x,other.y),s.dir,warband.Mammoth.STOMP_TIME)
				if shake and seconds-stomp_time>.42:stomp_time=seconds
		"blink":warband.add(kind,s.previous,Vector2(s.x,s.y),s.dir,.45)
		"cannon":
			var origin=land.towers[1-s.team].fire(3.+seconds-Battle.STEP)
			fx_push(kind,origin,s,value,s.team,-s.dir)
		"chain":cast_spell(s,other,0.,value)
		"siege":
			if s.team!=b.local_side:alert_time=2.2
			crystal_contact(s,value)
		"defend":add_fx("guard",s,null,.24)
		"boost":
			if s.team!=b.local_side and s.id%3==0:add_fx(kind,s,null,.65,value)
		"dash":
			sprites[s.id].launch_dash(other)

func crystal_contact(s:Battle.Soldier,power:int):
	var base=land.towers[1-s.team]
	var point=base.aim(3.+seconds,s.id) if s.ranged else base.base_contact(s)
	if s.type==2:
		land_spell(s,null)
	elif s.type in [Battle.PENGUIN,Battle.PORCUPINE,Battle.LYNX]:
		if s.summoned and sprites.has(s.id):sprites[s.id].wisp_contact(point)
		var contact="wisp_hit" if s.summoned else {Battle.PENGUIN:"chill_hit",Battle.PORCUPINE:"thorn_hit",Battle.LYNX:"ember_hit"}[s.type]
		warband.add(contact,Vector2(s.x,s.y),point,s.dir,.33,0,0.,null,0.,power)
	elif s.type in [Battle.PANDA,Battle.DRUMMER]:
		warband.add("pop" if s.type==Battle.PANDA else "beat_hit",Vector2(s.x,s.y),point,s.dir,.32,0,0.,null,0.,power)
	elif s.type>=4 and s.type<=9:
		warband.crystal_hit(s,point,power)
	elif s.type==3:
		# The snow beast's strike contains a floor pass below its fist.
		Melee.Yeti.strike(self,s,point+Vector2(0,36),power)
	elif s.type==1:melee_at("saber",point,s.dir,.29,power)
	elif s.type==10:melee_at("bite",point,s.dir,.24,power)
	else:melee_at("strike",point,s.dir,.26,power)

func land_spell(s,target):
	for spell in spells:
		if not spell.landed and spell.caster==s and spell.target==target:
			spell.landed=true
			spell.travel=seconds-spell.born
			break

func cast_spell(s,target,duration,index=0):
	if spells.size()>=120:return
	var spell
	if spell_pool.is_empty():
		spell=Spell.new()
		fx.add_child(spell)
		spell.z_index=-350
	else:spell=spell_pool.pop_back()
	spell.crowded=all_actors.size()>80
	spell.dense=spell.crowded and spells.size()>=6
	var aim=Vector2.ZERO if target else land.towers[1-s.team].aim(3.+seconds+duration,s.id)
	spell.start(s,target,duration,seconds,index,aim)
	spells.append(spell)

func recycle_spell(i):
	var spell=spells.pop_at(i)
	spell.hide()
	spell.target=null
	spell.caster=null
	spell_pool.append(spell)

func clear_spells():
	warband.clear()
	while not spells.is_empty():recycle_spell(spells.size()-1)

func melee_hit(kind:String,victim:Battle.Soldier,dir:int,dur:float,power,ground:=false):
	var point=Vector2(victim.x,victim.y)
	if not ground:
		point.y-=Battle.height(victim)*.48
		if kind=="bash":point+=Vector2(-19.*dir,-4.)
		if kind=="parry":point.x+=12.*dir
	melee_at(kind,point,dir,dur,power)

func melee_at(kind:String,point:Vector2,dir:int,dur:float,power,contact=null):
	if effects.size()>=120 or absf(point.x-scroll-800.)>1250.:return
	var size=Melee.size_for(kind,point,effects,all_actors.size()>90)
	# b.advance emits the contact before this tick ages the pool.
	fx_push(kind,point,contact,dur,power,dir,size,Battle.STEP)

func add_fx(kind,s,t,dur,v=0):
	if effects.size()>=120 or absf(s.x-scroll-800.)>1250.:return
	fx_push(kind,Vector2(s.x,s.y),t,dur,v,s.dir)

func fx_push(kind,p,target,duration,value,dir,size:=1.,delay:=0.):
	var e=fx_free.pop_back() if not fx_free.is_empty() else [null,null,null,null,null,null,null,null]
	e[0]=kind
	e[1]=p
	e[2]=target
	e[3]=duration+delay
	e[4]=duration
	e[5]=value
	e[6]=dir
	e[7]=size
	effects.append(e)

func paint_ground():
	warband.paint_pass(ground_fx,true,self)
	Melee.ground(self,ground_fx,effects,accumulator,cam_display)

func paint_fx():
	spell_lights.begin()
	warband.paint_pass(fx,false,self)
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
			"heal":
				p.y-=55+45*u
				warband.vfx.spark(fx,true,p,18.,Color("29e183"),u,0.0)
			"bolt","chain":
				var q=Vector2(end.x,end.y-51)
				var from=p+Vector2(0,-51) if k=="chain" else p+Vector2(d*Actor.OWL.GEM.x,Actor.OWL.GEM.y)*(Battle.UNITS[2].size/Actor.OWL.HEIGHT)
				var bi=warband.vfx.item_for(fx,true,"beam",0,1.0,1)
				if k=="chain":
					spell_lights.cast(q,Color("c478ff"),a*.54)
					warband.vfx.beam(bi,from,q,14.,Color("9d56ff"),u)
				else:
					var spine=PackedVector2Array()
					for j in 8:
						var f=maxf(0.,u-(7-j)*.035)
						spine.append(from.lerp(q,f)-Vector2(0.,75.*sin(PI*f)))
					var tip=spine[-1]
					spell_lights.cast(tip,Color("d058ff"),.66)
					var ti=warband.vfx.item_for(fx,true,"beam",2,1.0,0)
					warband.vfx.ribbon(ti,spine,9.,Color("a25eff"),u,0.7)
					var oi=warband.vfx.item_for(fx,true,"lance",2,1.0,2)
					warband.vfx.quad(oi,tip,18.,18.,Actor.OWL.PINK,u,u*6.)
			"frost","fury","bash","parry","rend","bite","saber","strike","guard","snow","soil","drain":
				Melee.front(self,k,p,u,d,v,end,e[7])
			"evolve":spell_lights.cast(p-Vector2(0,52),col,a*.68)
			"boost":
				var qi=warband.vfx.item_for(fx,true,"burst",2,1.0,1)
				warband.vfx.quad(qi,p-Vector2(0.,46.),42.+64.*u,22.+24.*u,Color("ffca49"),u,0.0)
	spell_lights.finish()

func tick():
	if result:return
	seconds+=Battle.STEP
	warband.advance(Battle.STEP)
	alert_time-=Battle.STEP
	if b.duel:duel.step(self)
	b.advance()
	if b.duel:duel.after_step(b)
	if b.won>=0:
		if b.duel:duel.finish()
		cancel_aim()
		touch.cancel(self)
		release_order()
		result=true
		ui.test_bar.opened=false
		if not b.duel and b.won==0:save_error=not tower.win()
		stop_sounds()
		ui.report.age=0.
		if b.towers.has(0):
			follow=false
			var base=land.towers[b.towers.find(0)]
			if absf(base.position.x-cam_display-800.)>660.:
				set_scroll(base.position.x-800.)
			ui.report.age=-ui.report.BREAK_LEAD
			sound("break")
		sound("draw" if b.won==2 else ("victory" if b.won==b.local_side else "defeat"))
	for i in range(fallen.size()-1,-1,-1):
		var progress=(seconds-fallen[i][1])/fallen[i][0].fall_time
		if progress>=1.:
			recycle(fallen[i][0])
			fallen.remove_at(i)
	for i in range(effects.size()-1,-1,-1):
		effects[i][3]-=Battle.STEP
		if effects[i][3]<=0:
			effects[i][2]=null
			fx_free.append(effects[i])
			effects.remove_at(i)
	cam_prev=scroll
	if follow and not aiming:
		var dest=front()
		scroll=move_toward(scroll,dest,minf(27.,absf(dest-scroll)*.115))
	cam_now=scroll
	land.interact(b,seconds)

# Prioritize critical / newly hit units. Resolve overlap in small screen cells
# without changing the soldier, hitbox, or the lifetime of its status effect.
var bar_groups=[[],[],[],[],[]]
var occupied_bars={}
func arrange_bars():
	occupied_bars.clear()
	for rank in range(4,0,-1):
		for o:Actor in bar_groups[rank]:
			var top=o.position+Vector2(0.,o.bar_y())
			var cell=Vector2i(floori(top.x/48.),floori(top.y/13.))
			var covered=false
			for x in range(cell.x-1,cell.x+2):
				for y in range(cell.y-1,cell.y+2):
					var other=occupied_bars.get(Vector2i(x,y))
					if other!=null and absf(other.x-top.x)<47. and absf(other.y-top.y)<12.:
						covered=true
						break
				if covered:break
			if not covered:occupied_bars[cell]=top
			o.crowded_out=covered
			o.bar.visible=not covered or o.inspected
		bar_groups[rank].clear()

var visible_count:=0
func render_units(dt):
	var density=smoothstep(32.,100.,float(visible_count))
	visible_count=0
	for o:Actor in all_actors:
		var visible_now=o.s.x>=scroll-164 and o.s.x<scroll+1764
		if o.visible!=visible_now:o.visible=visible_now
		if visible_now:
			visible_count+=1
			o.set_density(density)
			if o.s.summoned and o.s.pending:
				var victim=o.s.target.get_ref() if o.s.target else null
				if victim:o.wisp_goal=Vector2(victim.x,victim.y-Battle.height(victim)*.47)
				elif not o.s.target:o.wisp_goal=land.towers[1-o.s.team].base_contact(o.s)
			o.sync(dt,o.s.buff>0)
			if o.priority:bar_groups[o.priority].append(o)
			if o.dash_fx:o.dash_fx.crowded=all_actors.size()>90
	arrange_bars()
	if not result:sfx.march(all_actors,cam_display,land.spring)
	ui.queue_redraw()

func update_battle_clock():
	var clock=seconds+accumulator+3.-countdown
	RenderingServer.global_shader_parameter_set("battle_clock",clock)
	land.pose_crystals(clock)

func _process(delta):
	if check:return
	duel.poll(self)
	ui.test_bar.poll(self)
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
	if b.duel and not duel.live:
		duel.loaded(self)
		if not duel.live:return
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
		if b.local_side and duel.frames.size()>2:
			accumulator=maxf(accumulator,minf(duel.frames.size(),8)*Battle.STEP)
		while accumulator>=Battle.STEP and not result:
			if b.local_side and (duel.frames.is_empty() or duel.link.error!=""):
				accumulator=Battle.STEP
				break
			tick()
			accumulator-=Battle.STEP
			advanced+=Battle.STEP
		if result:accumulator=0.
		update_battle_clock()
		if advanced>0.:render_units(advanced)
		var alpha=accumulator/Battle.STEP
		show_camera(lerpf(cam_prev,cam_now,alpha))
		for o:Actor in all_actors:
			if o.visible:o.present(alpha)
		auras.update(all_actors)
		warband.sync_ice(self)
		for i in range(spells.size()-1,-1,-1):
			if not spells[i].update(seconds+accumulator,cam_display,sprites):recycle_spell(i)
		if not effects.is_empty() or not warband.active.is_empty() or not b.frost_zones[0].is_empty() or not b.frost_zones[1].is_empty() or advanced>0:
			fx.queue_redraw()
			ground_fx.queue_redraw()
	else:ui.queue_redraw()
