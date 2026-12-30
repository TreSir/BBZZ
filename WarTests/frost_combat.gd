extends "res://../WarTests/festival_combat.gd"

func shot(key):
	if capture:root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bb16-"+key+".png")

func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.music.stop()
	game.tower.roster=[13,14,15,11,0,3,4,6]
	game.tower.level=7
	capture="--capture" in OS.get_cmdline_user_args()
	game.menu("prepare")
	game.ui.camp.age=1.
	game.ui.library.scroll_to(game.ui.library.limit())
	for id in [13,14,15]:
		game.ui.preview=id
		game.ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(game.ui.models[id].visible,"camp model "+str(id))
		shot("camp-"+str(id))
	for t in 2:
		side=t
		game.tower.level=7 if not t else 13
		game.reset(false)
		game.countdown=0.
		game.follow=false
		game.set_scroll(1000.)
		game.rate=1+side
		b=game.b
		b.wave=1
		b.automatic_enemy=false
		b.rng.seed=126
		seen.clear()
		b.event.connect(func(kind,_source,_other,_value):seen[kind]=seen.get(kind,0)+1)
		var bird=place(13,1150.,565.)
		var victim=place(6,1410.,570.,true)
		victim.stun=6.
		bird.strike=2
		var tank=place(14,1730.,520.)
		var melee=place(3,1790.,535.,true)
		melee.cd=.45
		var cat=place(15,2100.,625.)
		var target=place(0,2350.,625.,true)
		target.stun=7.
		game.render_units(.01)
		var pet
		var held_dive=false
		for frame in 168:
			game._process(1./(60.*game.rate))
			await RenderingServer.frame_post_draw
			if frame==56:
				check(victim.chilled and b.frost_zones[side].size()==1,"pool")
				check(b.wisp_count[side]==1 and cat.wisps==1,"call")
				check(melee.toxic_until>b.elapsed and tank.thorn_ready>0,"quills")
				pet=b.team[side].back()
				check(pet.summoned and game.sprites[pet.id].art.texture==game.Actor.WISP_ART,"wisp sprite")
				var frozen=game.warband.ice_nodes[0].material.get_shader_parameter("phase")
				var old=b.ticks
				game.set_battle_paused(true)
				game._process(.3)
				check(old==b.ticks and game.warband.ice_nodes[0].material.get_shader_parameter("phase")==frozen,"pause")
				game.set_battle_paused(false)
			if pet and pet.pending and pet.wind<.12 and not held_dive:
				var actor=game.sprites[pet.id]
				var before=actor.art.transform
				game.set_battle_paused(true)
				game._process(.22)
				check(actor.art.transform==before,"wisp moved during pause")
				game.set_battle_paused(false)
				held_dive=true
			if frame==127 and pet and pet.summoned:
				b.hurt(pet,200.,target)
				check(not game.sprites.has(pet.id),"recycle pet")
			if frame in [13,31,51,58,68,94,119,135]:shot("battle-%d-%d"%[t,frame])
		for key in ["pool_ball","frost_pool","chill_hit","thorns_burst","summon_cast","ember","ember_hit","wisp_hit","summon_pop"]:
			check(seen.has(key),"missing "+key)
		check(held_dive,"no dive to pause")
		print("Combat ",side," ",seen)
		game.reset(false)
		check(game.warband.active.is_empty() and not game.warband.ice_nodes[0].visible,"reset")
	game.queue_free()
	await process_frame
	print("Frost combat errors ",errors)
	quit(errors)
