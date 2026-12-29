extends SceneTree
var game
var failures=0

func expect(ok,what):
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func frame(key=""):
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	if key!="" and "--capture" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../WarTests/"+key+".png"))

func tap(pos):
	var e=InputEventScreenTouch.new()
	e.position=pos
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func _initialize():call_deferred("test")

func test():
	game=load("res://Battle.tscn").instantiate()
	game.check=true
	game.mobile=true
	root.add_child(game)
	game.set_process_input(false)
	var tower=game.tower
	tower.save_path="user://stage_ui_fixture.cfg"
	tower.level=6
	tower.roster=range(8)
	game.menu("prepare")
	await frame()
	var camp=game.ui.camp
	camp.age=1.
	await frame("enemy-first")
	expect(camp.enemies.size()>camp.CAPACITY and game.ui.boxes.intel_9.size==Vector2(60,60),"fixed portrait size")
	var next_portrait="intel_%d"%camp.enemies[camp.CAPACITY]
	expect(not game.ui.boxes.has(next_portrait),"hidden portraits have no hit areas")
	camp.scroll(2.1,game.ui)
	camp.scroll(1.,game.ui)
	await frame("enemy-scroll")
	expect(camp.offset==camp.PITCH and not game.ui.boxes.has("intel_9") and game.ui.boxes.has(next_portrait),"automatic scroll")
	var finger=InputEventScreenTouch.new()
	finger.position=game.ui.boxes.intel_2.get_center()
	finger.pressed=true
	game._input(finger)
	game.touch.started-=game.touch.HOLD_MS
	await frame("enemy-hold")
	expect(game.touch.holding() and game.ui.last_hover=="intel_2" and not game.ui.suppressed,"enemy details on hold")
	camp.scroll(3.,game.ui)
	camp.scroll(1.,game.ui)
	expect(camp.offset==camp.PITCH and camp.tracking,"hold pauses scroll")
	var drag=InputEventScreenDrag.new()
	drag.position=finger.position-Vector2(camp.limit(),0)
	game._input(drag)
	finger.position=drag.position
	finger.pressed=false
	game._input(finger)
	await frame()
	expect(camp.offset==camp.limit() and not camp.tracking and game.ui.boxes.has("intel_%d"%camp.enemies.back()),"swipe to last enemy")
	camp.scroll(2.1,game.ui)
	camp.scroll(1.,game.ui)
	expect(camp.offset==camp.limit()-camp.PITCH,"auto reverses at the end")
	tower.level=1
	await frame("enemy-pair")
	camp.scroll(4.,game.ui)
	expect(camp.limit()==0 and camp.offset==0 and game.ui.boxes.intel_4.size==Vector2(60,60),"small group stays centered and static")
	tower.level=6
	await frame()
	var menu=game.ui.legion
	for i in 4:
		tap(menu.KEY.get_center())
		await frame("leaders" if i==0 else "")
		expect(menu.opened,"open commander picker")
		tap(menu.row(i).get_center())
		await frame()
		expect(tower.equipped()==menu.SKILLS.keys()[i] and not menu.opened,"choose commander")
	game.reset(false)
	game.countdown=0.
	var b=game.b
	b.start()
	b.press(0)
	b.release()
	var e=b.encounter
	var boss=e.unit
	var ally=b.team[0][0]
	boss.x=1880.
	ally.x=1650.
	ally.y=boss.y
	boss.previous=Vector2(boss.x,boss.y)
	ally.previous=Vector2(ally.x,ally.y)
	game.set_scroll(860.)
	b.hurt(boss,boss.cap*.55,ally)
	game.follow=false
	for i in 18:game.tick()
	game.render_units(.05)
	await frame("boss")
	expect(game.sprites[boss.id].scale.x>1. and e.wind>0. and e.phase==2,"visible enraged windup")
	var frozen=e.wind
	game.set_battle_paused(true)
	await frame()
	expect(e.wind==frozen,"pause freezes warning")
	game.set_battle_paused(false)
	for i in 43:game.tick()
	game.render_units(.05)
	await frame("impact")
	expect(e.wind==0. and e.hit_count>0,"warning resolves")
	game.reset(false)
	game.countdown=0.
	game.b.start()
	expect(game.b.encounter.phase==1 and game.b.encounter.wind==0. and game.b.encounter.unit.hp==game.b.encounter.unit.cap,"restart fresh encounter")
	tower.level=1
	tower.active_skill="renew"
	game.reset(false)
	game.countdown=0.
	game.b.start()
	expect(game.b.encounter==null and game.b.leaders[0]=="renew","no stale boss or leader")
	game.b.allowed=[9]
	game.b.press(9)
	game.b.release()
	expect(game.sprites[game.b.team[0][0].id].scale==Vector2.ONE,"normal scale")
	game.stop_sounds()
	game.queue_free()
	await create_timer(.35).timeout
	print("Stage UI errors: ",failures)
	quit(failures)
