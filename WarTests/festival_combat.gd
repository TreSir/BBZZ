extends SceneTree
const B=preload("res://scripts/battle.gd")
var game
var b
var errors=0
var side=0
var seen={}
var capture=false

func _initialize():call_deferred("run")

func check(ok,msg):
	if not ok:
		push_error(msg+" team "+str(side))
		errors+=1

func place(id,x,y,enemy=false):
	var t=1-side if enemy else side
	b.gold[t]=2000
	b.left[t]=60
	b.cooldown[t]=0.
	b.pressed=true
	b.selected[t]=id
	b.recruit(t)
	b.release()
	var s=b.team[t].back()
	s.x=3600.-x if side else x
	s.y=y
	s.previous=Vector2(s.x,s.y)
	s.hp=600.
	s.cap=600.
	s.cd=8. if enemy else 0.
	return s

func shot(key):
	if capture:root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bb13-"+key+".png")

func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.music.stop()
	game.tower.roster=[11,12,0,3,2,4,6,8]
	game.tower.level=7
	capture="--capture" in OS.get_cmdline_user_args()
	game.menu("prepare")
	game.ui.camp.age=1.
	game.ui.library.scroll_to(game.ui.library.limit())
	for id in [11,12]:
		game.ui.preview=id
		game.ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(game.ui.models[id].visible,"camp model "+str(id))
		shot("camp-"+str(id))
	for t in 2:
		side=t
		game.reset(false)
		game.countdown=0.
		game.follow=false
		game.set_scroll(1000.)
		game.rate=1+side
		b=game.b
		b.wave=1
		b.automatic_enemy=false
		b.rng.seed=143
		seen.clear()
		b.event.connect(func(kind,_source,_other,_value):seen[kind]=seen.get(kind,0)+1)
		var panda=place(11,1150.,555.)
		var front=place(0,1500.,555.,true)
		var rear=place(6,1636.,533.,true)
		place(2,1657.,610.,true)
		var frog=place(12,1960.,625.)
		var yeti=place(3,2140.,625.)
		var prey=place(3,2230.,625.,true)
		frog.cd=.33
		frog.strike=2
		panda.strike=2
		front.stun=4.
		b.gold=[600,600]
		game.render_units(.01)
		var ghost_owner=game.sprites[yeti.id]
		for f in 120:
			game._process(1./(60.*game.rate))
			await RenderingServer.frame_post_draw
			if f==48:
				check(ghost_owner.ghost!=null and ghost_owner.ghost.visible,"borrowed pose")
				if ghost_owner.ghost:
					var frozen=ghost_owner.ghost.material.get_shader_parameter("phase")
					game.set_battle_paused(true)
					game._process(.19)
					check(ghost_owner.ghost.material.get_shader_parameter("phase")==frozen,"paused echo")
					game.set_battle_paused(false)
			if f in [20,48,72,94,101,105,109]:shot("battle-%d-%d"%[t,f])
		print("Team ",side," ",seen)
		for key in ["festival","bounce","fireworks","resonate","echo","echo_hit","beat_hit","pop"]:
			check(seen.get(key,0)==1,key)
		check(rear.hp<rear.cap and front.hp<front.cap and prey.hp<prey.cap,"hit targets")
		check(ghost_owner.ghost and not ghost_owner.ghost.visible,"expired phantom")
		check(b.fuses.is_empty(),"expired bounce")
		game.reset(false)
		check(game.warband.active.is_empty(),"pool reset")
	game.queue_free()
	await process_frame
	print("Festival combat errors ",errors)
	quit(errors)
