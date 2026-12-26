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
	for frame in 120:
		game._process(1./60.)
		await process_frame
		if frame==18:
			var pos=game.sprites[fox.id].position
			assert(pos.x>1510.)
			game.set_battle_paused(true)
			game._process(.1)
			assert(game.sprites[fox.id].position==pos)
			game.set_battle_paused(false)
	print(events)
	assert(events.has("dash") and events.has("evolve") and events.get("chain",0)==2)
	var evo=game.sprites[yeti.id]
	game.reset(false)
	b=game.b
	var fresh=unit(0,3,1300.,675.)
	assert(game.spells.is_empty() and game.sprites[fresh.id]==evo and not evo.rage_fx.visible and evo.art.material==evo.materials[0])
	print("Combat skill checks passed")
	game.queue_free()
	await process_frame
	quit()