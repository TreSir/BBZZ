extends ColorRect

enum { CAMP, OCEAN, BATTLE }
const SCREENS={
	"play":"modes","modes":"modes","climb":"world","world":"world",
	"region":"stages","stages":"stages","title":"title","level":"prepare",
	"prepare":"prepare","next":"prepare","challenge":"battle","reset":"battle","versus":"battle"
}
const ORDER=["title","modes","world","stages","prepare","battle"]
const COVER=.36
const OPEN=.52
const CLEAR=.94
const END=1.40
var command=""
var style=CAMP
var elapsed=0.
var switched=false
var active:bool:
	get:return command!=""
var entering:bool:
	get:return active and switched and style==BATTLE
var top=Vector2.ZERO
var menu_material=ShaderMaterial.new()
var battle_material=ShaderMaterial.new()
var sweep_audio=AudioStreamPlayer.new()
var sounded=false
var middle=0.
var reveal=.35
var backwards=false
var trailing=false
var arrival=1.
var bottom=Vector2.ZERO

func _ready():
	name="SceneTransition"
	size=Vector2(1600,900)
	z_index=4000
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	menu_material.shader=preload("res://fx/menu_wipe.gdshader")
	battle_material.shader=preload("res://fx/scene_wipe.gdshader")
	battle_material.set_shader_parameter("badge",preload("res://art/ui/modes/climb/badge.png"))
	# Only this voice crosses the stop_all() at the scene boundary.
	sweep_audio.bus="Effects"
	add_child(sweep_audio)
	hide()

func cancel_duel(game):
	if command!="versus":return
	command=""
	top=Vector2.ZERO
	bottom=Vector2.ZERO
	game.battlefield.scale=Vector2.ONE
	hide()

func begin(game,cmd):
	var dest=SCREENS[cmd.get_slice("_",0)]
	command=cmd
	style=BATTLE if dest=="battle" else (OCEAN if "world" in [dest,game.screen] else CAMP)
	elapsed=0.
	switched=false
	sounded=false
	trailing=false
	arrival=1.
	backwards=ORDER.find(dest)<ORDER.find(game.screen)
	middle=COVER if style==BATTLE else (.32 if style==OCEAN else .28)
	reveal=.39 if style==OCEAN else .35
	if style==BATTLE:
		material=battle_material
		battle_material.set_shader_parameter("badge",game.ui.modes.BADGES[1 if cmd=="versus" else 0])
		material.set_shader_parameter("style",style)
		material.set_shader_parameter("progress",0.)
		material.set_shader_parameter("seal",0.)
		material.set_shader_parameter("flash",0.)
	else:
		material=menu_material
		material.set_shader_parameter("ocean",style==OCEAN)
		material.set_shader_parameter("mid",middle)
		material.set_shader_parameter("uncover",reveal)
	material.set_shader_parameter("seconds",0.)
	material.set_shader_parameter("direction",-1. if backwards else 1.)
	game.release_order()
	game.ui.clear_hover()
	game.sound("click")
	show()

# Each group lands with a small overshoot. The cards follow the tray in order.
func slide(start,duration):
	var t=clampf((elapsed-start)/duration,0.,1.)-1.
	return -t*t*(1.62*t+.62)

func card_drop(slot):
	return 155.*slide(.94+.014*slot,.30) if entering else 0.

# Follow the wipe direction so the panel under its trailing edge settles first.
func delay_at(x):
	var f=clampf(x/1600.,0.,1.)
	return (.95-f*.60 if backwards else .35+f*.60)*reveal

func settle(delay,duration=.36):
	var u=clampf((arrival-delay)/duration,0.,1.)-1.
	return -u*u*(1.95*u+.95)

func advance_tail(game,dt):
	if not trailing:return
	arrival+=minf(dt,.05)
	material.set_shader_parameter("seconds",middle+arrival)
	if arrival>=reveal+.55:
		arrival=1.
		trailing=false
		hide()
	game.ui.queue_redraw()

func advance(game,dt):
	var battle=style==BATTLE
	elapsed+=minf(dt,.05)
	if not battle and not sounded and elapsed>=.10:
		sounded=true
		if game.sfx.enabled:
			sweep_audio.stream=preload("res://audio/wipe_tide.wav") if style==OCEAN else preload("res://audio/wipe_ember.wav")
			sweep_audio.volume_db=3. if style==OCEAN else -2.
			sweep_audio.play()
	if not switched and elapsed>=middle:
		# Render at least one fully covered frame even on a long first load.
		elapsed=middle
		switched=true
		game.route(command)
		if battle:
			game.update_battle_clock()
			game.sfx.play("shield",-4.)
	material.set_shader_parameter("seconds",elapsed)
	if battle:
		var closed=smoothstep(0.,COVER,elapsed)-smoothstep(OPEN,CLEAR,elapsed)
		material.set_shader_parameter("progress",closed)
		material.set_shader_parameter("seal",smoothstep(.20,.35,elapsed)*(1.-smoothstep(.51,.65,elapsed)))
		material.set_shader_parameter("flash",1.-smoothstep(0.,.22,absf(elapsed-COVER)))
		if switched:
			game.warm_up()
			# The arena art ends under the deployment tray. Hold a tighter shot
			# until the tray covers the lower edge, leaving HUD coordinates fixed.
			var pullback=1.-smoothstep(.63,1.36,elapsed)
			game.battlefield.scale=Vector2.ONE*(1.+.32*pullback)
			var left=72.*pullback
			if game.b.local_side:left=game.Battle.WORLD-game.Battle.VIEW/game.battlefield.scale.x-left
			game.show_camera(left)
			top.y=-122.*slide(.80,.37)
			bottom.y=213.*slide(.865,.405)
			if elapsed>=CLEAR:hide()
	else:
		if switched:
			arrival=elapsed-middle
			if game.screen=="world":game.ui.world.update(game.ui,dt)
	if elapsed>=(END if battle else middle+reveal):
		trailing=not battle
		if battle:hide()
		command=""
		top=Vector2.ZERO
		bottom=Vector2.ZERO
		if battle and not game.b.duel:game.count_beat()
		game.ui.clear_hover()
	game.ui.queue_redraw()
