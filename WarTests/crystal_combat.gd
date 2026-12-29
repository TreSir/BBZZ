extends SceneTree
const Rules=preload("res://scripts/battle.gd")
const IMPACT=["strike","saber","bolt","frost","club","lance","feather","knife","bud","tusk","bite","pop","beat_hit","chill_hit","thorn_hit","ember_hit"]
var game
var b
var errors=0

func _initialize():call_deferred("run")

func check(ok,detail):
	if not ok:
		push_error(detail)
		errors+=1

func setup(team):
	game.reset(false)
	game.countdown=0.
	game.follow=false
	b=game.b
	b.wave=1
	b.gold[1]=0
	b.defense[1-team]=10.
	b.shout[1]=10.
	game.set_scroll(0. if team else Rules.WORLD-Rules.VIEW)

func attacker(team,id,y):
	var s=Rules.Soldier.new()
	s.id=b.serial
	b.serial+=1
	s.type=id
	s.team=team
	s.dir=1 if team==0 else -1
	s.age=5.
	s.strength=1.
	s.ranged=Rules.UNITS[id].reach>200.
	s.strike=3
	s.hp=1000.
	s.cap=s.hp
	s.prayer=1.
	s.x=Rules.GATE+Rules.UNITS[id].reach-1.
	if not team:s.x=Rules.WORLD-s.x
	s.y=y
	s.previous=Vector2(s.x,s.y)
	b.team[team].append(s)
	game.spawn(s)
	return s

func capture(label):
	root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/bbzz-gate-"+label+".png")

func single(team,id):
	setup(team)
	var s=attacker(team,id,448. if team else 699.)
	var tower=game.land.towers[1-team]
	var flight=false
	var hit=false
	var contact=Vector2.INF
	var landing=Vector2.INF
	var start=b.towers[1-team]
	for frame in 36:
		game._process(Rules.STEP)
		if not b.bolts.is_empty() and not flight:
			check(b.towers[1-team]==start,"HP changed before the projectile arrived")
			flight=true
			if id==2:
				check(game.spells.size()==1 and not game.spells[0].charged,"ordinary star")
				var spell=game.spells[0]
				landing=spell.position+spell.marks[0]*spell.scale
			else:
				for item in game.warband.active:
					if item.kind=={6:"arrow",8:"seed",11:"shell",12:"beat",13:"chill",15:"ember"}[id]:
						check(item.follows==null and item.tier==0,"ordinary crystal flight")
						landing=item.end
			check(absf(landing.x-tower.position.x)<32. and absf(landing.y-329.)<61.,"aim %s"%id)
			var remaining=b.bolts[0][3]
			game.set_battle_paused(true)
			game._process(.3)
			check(b.bolts[0][3]==remaining,"flight during pause")
			game.set_battle_paused(false)
		if b.towers[1-team]<start:
			hit=true
			check(start-b.towers[1-team]==Rules.UNITS[id].siege*(3 if id==9 else 1),"damage %s"%id)
			check(tower.flash>.9,"crystal flash")
			if id==2:
				if game.spells.size()==1 and game.spells[0].landed:contact=landing
			elif id in [4,5,6,7,8,9,11,12,13,14,15]:
				for item in game.warband.active:
					if item.kind==IMPACT[id]:contact=item.end
			else:
				for item in game.effects:
					if item[0]==IMPACT[id]:contact=item[1]
			check(contact.is_finite(),"impact "+IMPACT[id])
			if s.ranged:
				check(contact.distance_to(landing)<.1,"mismatched aim")
			else:
				check(absf(contact.x-tower.position.x)<38. and contact.y>=470. and contact.y<=600.,"missed base %s"%id)
			check(s.strike==3,"siege consumed combo")
			game._process(Rules.STEP)
			await RenderingServer.frame_post_draw
			break
	check(hit and flight==s.ranged,"missing siege %s"%id)

func run():
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.mute=true
	game.music.stop()
	game.tower.level=13
	for team in 2:
		for id in Rules.UNITS.size():await single(team,id)
		print("team ",team," contacts ",Rules.UNITS.size()," failures ",errors)
	setup(1)
	for i in 35:
		var s=attacker(1,6,450.+(i%7)*40.)
		s.cd=floori(i/7.)*.085
	for f in 70:
		game._process(1./60.)
		await RenderingServer.frame_post_draw
		if f==42:
			check(game.warband.active.size()>=30,"missing crowd arrows")
			capture("arrows")
		if f==54:capture("impact")
	check(b.towers[0]==Rules.BASE-35*Rules.UNITS[6].siege,"volley damage")
	setup(0)
	for i in 3:
		attacker(0,[6,2,8][i],456.+115.*i)
	for f in 70:
		game._process(1./60.)
		await RenderingServer.frame_post_draw
		if f==33:capture("mixed")
		if f==36:
			for s in b.team[0]:b.hurt(s,9000,null)
	check(b.towers[1]==Rules.BASE-37,"shots lost when caster died")
	setup(1)
	check(game.spells.is_empty() and game.warband.active.is_empty(),"pooled shots")
	print("crystal attacks ",errors," failures, map ",game.land.terrain)
	game.queue_free()
	await process_frame
	quit(errors)
