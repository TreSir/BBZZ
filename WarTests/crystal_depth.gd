extends "res://../WarTests/crystal_combat.gd"

func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.mute=true
	game.music.stop()
	for team in 2:
		game.tower.level=7 if team else 1
		setup(team)
		game.update_battle_clock()
		var tower=game.land.towers[1-team]
		var side=1. if team else -1.
		var s=attacker(team,13,557.)
		s.x=tower.position.x
		s.previous=Vector2(s.x,s.y)
		s.hp*=.26
		var actor=game.sprites[s.id]
		game.render_units(.01)
		game.ui.mouse=actor.position+game.field.position-Vector2(0,29)
		await RenderingServer.frame_post_draw
		check(actor.z_index<tower.z_index and actor.bar.z_index<tower.z_index,"rear layers")
		check(game.ui.soldier_at()==null,"tower masks hover")
		tower.hide()
		check(game.ui.soldier_at()==s,"no invisible hit mask after tower breaks")
		tower.show()
		s.y=tower.position.y+8.
		game.render_units(.01)
		game.ui.mouse=actor.position+game.field.position-Vector2(0,29)
		check(actor.z_index>tower.z_index and game.ui.soldier_at()==s,"front layers")
		s.x+=48.*side
		var wing=attacker(team,2,542.)
		wing.x=tower.position.x+117.*side
		var tank=attacker(team,0,509.)
		tank.x=tower.position.x-105.*side
		var fox=attacker(team,1,631.)
		fox.x=tower.position.x-70.*side
		game.render_units(.01)
		game.ui.mouse=Vector2(-200,-200)
		game.ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if "--capture" in OS.get_cmdline_user_args():capture("depth-"+str(team))
	game.queue_free()
	await process_frame
	print("Crystal depth errors ",errors)
	quit(errors)
