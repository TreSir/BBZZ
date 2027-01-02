extends SceneTree
var game
var b
var events={}
func _initialize():call_deferred("run")

func unit(t,k,x,y):
	b.gold[t]=900
	b.cooldown[t]=0.
	b.selected[t]=k
	b.pressed=true
	b.recruit(t)
	b.pressed=false
	var s=b.team[t].back()
	s.x=x
	s.y=y
	s.previous=Vector2(x,y)
	s.age=9.
	s.cd=0.
	s.hp=900.
	s.cap=900.
	return s

func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.mute=true
	game.music.stop()
	game.reset(false)
	game.countdown=0.
	game.follow=false
	game.set_scroll(960.)
	b=game.b
	b.wave=1
	b.rng.seed=824
	b.event.connect(func(kind,_s,_target,_v):events[kind]=events.get(kind,0)+1)
	var fox=unit(0,1,1250.,468.)
	unit(1,2,1510.,468.)
	var mage=unit(0,2,1770.,604.)
	mage.strike=2
	unit(1,0,2050.,584.).stun=1.
	unit(1,0,2110.,527.).stun=1.
	unit(1,0,2110.,661.).stun=1.
	var yeti=unit(0,3,1300.,675.)
	yeti.credit=2
	yeti.age=11.99
	unit(1,1,2430.,455.)
	unit(0,2,2240.,460.)
	b.gold[1]=0
	game.render_units(.01)
	var crowded="--crowded" in OS.get_cmdline_user_args()
	var cached_dash=false
	var cached_beams={}
	for frame in 120:
		game._process(1./60.)
		if crowded:
			var dash=game.sprites[fox.id].dash_fx
			if dash and dash.visible:
				dash.crowded=true
				cached_dash=true
			for spell in game.spells:
				spell.crowded=true
				if spell.charged and spell.landed:cached_beams[spell.index]=true
		await process_frame
		if crowded and frame in [19,59]:
			root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-chain"+str(frame)+".png")
		if frame==18:
			var pos=game.sprites[fox.id].position
			assert(pos.x>1510.)
			var rage=game.sprites[yeti.id].rage_fx
			assert(rage.visible and rage.player.assigned_animation=="awaken")
			var held=rage.sampled_time
			game.set_battle_paused(true)
			game._process(.1)
			assert(game.sprites[fox.id].position==pos)
			assert(rage.sampled_time==held)
			game.set_battle_paused(false)
		if frame==55:
			var actor=game.sprites[yeti.id]
			assert(not actor.art.visible and actor.rage_fx.fingers[0].visible)
		if frame==98:
			var rage=game.sprites[yeti.id].rage_fx
			assert(not rage.fingers[0].visible and rage.sockets[0].visible)
			assert(rage.glints.all(func(flare):return flare.visible))
	if crowded:assert(cached_dash and cached_beams.size()==3)
	print(events)
	assert(events.has("dash") and events.has("evolve") and events.get("chain",0)==2)
	var evo=game.sprites[yeti.id]
	yeti.age=evo.evolved_at+3.1
	evo.sync(.01,false)
	assert(evo.rage_fx.visible and not evo.art.visible)
	assert(evo.rage_fx.transient.all(func(layer):return not layer.visible))
	assert(evo.rage_fx.sockets[0].texture==evo.rage_fx.GAUNTLET)
	assert(evo.rage_fx.sockets[2].texture==evo.rage_fx.SNARL)
	assert(evo.rage_fx.sampled_pose==evo.art.frame)
	game.reset(false)
	b=game.b
	var fresh=unit(0,3,1300.,675.)
	assert(game.spells.is_empty() and game.sprites[fresh.id]==evo and not evo.rage_fx.visible and evo.art.material==evo.materials[0])
	print("Combat skill checks passed")
	game.queue_free()
	await process_frame
	quit()
