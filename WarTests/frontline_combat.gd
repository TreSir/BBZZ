extends SceneTree
const Rules=preload("res://scripts/battle.gd")
var g
var b
var errors=0

func _initialize():call_deferred("run")

func check(ok,why):
	if not ok:
		push_error(why)
		errors+=1

func unit(side,id,x,y):
	var s=Rules.Soldier.new()
	s.id=b.serial
	b.serial+=1
	s.team=side
	s.dir=1-2*side
	s.type=id
	s.hp=900.
	s.cap=s.hp
	s.ranged=Rules.UNITS[id].reach>200.
	s.x=x
	s.y=y
	s.previous=Vector2(x,y)
	b.team[side].append(s)
	g.spawn(s)
	return s

func run():
	g=load("res://Battle.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.mute=true
	g.music.stop()
	g.tower.level=1
	g.tower.roster=[0,4,9,5,6]
	for side in 2:
		g.reset(false)
		g.countdown=0.
		g.follow=false
		g.set_scroll(1000.)
		b=g.b
		b.wave=1
		b.automatic_enemy=false
		b.rng.seed=123
		b.gold=[0,0]
		var d=1-2*side
		var mouse=unit(side,4,1240.,565.)
		unit(side,4,1240.+35*d,606.).cd=3.
		unit(side,4,1240.+76*d,558.).cd=3.
		unit(1-side,3,1240.+131*d,563.).stun=2.
		var guard=unit(side,0,1740.,575.)
		var archer=unit(1-side,6,1740.+225*d,575.)
		archer.cd=.05
		var support=unit(side,6,1740.-88*d,603.)
		support.cd=3.
		var beast=unit(side,9,2220.,570.)
		beast.momentum=Rules.Units.PERKS.rush_distance
		unit(1-side,0,2220.+148*d,570.).stun=2.
		unit(1-side,4,2220.+145*d,511.).stun=2.
		g.render_units(0.)
		var seen={}
		var a=g.sprites[beast.id]
		var m=g.sprites[mouse.id]
		var goat=g.sprites[guard.id]
		g.rate=2 if side else 1
		for frame in 72:
			if frame==21:b.hurt(support,10.,archer,true)
			g._process(1./(60.*g.rate))
			if frame==19:
				check(a.tech_active and m.tech_active and goat.tech_active,"missing skill pose")
				check(g.warband.vfx.mats.has("mammoth_3_0.0") and goat.crest.visible,"missing shader")
				var frozen=[a.art.frame,m.art.frame,goat.art.frame,beast.rush_time,goat.crest.material.get_shader_parameter("phase"),b.elapsed]
				g.set_battle_paused(true)
				g.ui.mouse=goat.position-Vector2(1000,32)
				g.ui.queue_redraw()
				g._process(.2)
				await RenderingServer.frame_post_draw
				if "--capture" in OS.get_cmdline_user_args():
					root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/frontline-tip.png")
				check(frozen==[a.art.frame,m.art.frame,goat.art.frame,beast.rush_time,goat.crest.material.get_shader_parameter("phase"),b.elapsed],"pause")
				g.set_battle_paused(false)
				g.ui.mouse=Vector2.ZERO
			for actor in [m,a,goat]:
				check(actor.art.frame==actor.shadow.frame and actor.art.texture==actor.shadow.texture,"shadow atlas")
			for item in g.warband.active:seen[item.kind]=true
			await RenderingServer.frame_post_draw
			if "--capture" in OS.get_cmdline_user_args() and frame in [9,23,33,41]:
				root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/frontline-%d-%d.png"%[side,frame])
		print("Side ",side," ",seen.keys())
		for k in ["snowball","powder","cover","icebreak"]:check(seen.has(k),k)
		check(beast.strike==1 and beast.rush_time<0.,"charged first strike")
		g.reset(false)
		check(g.warband.active.is_empty() and not goat.crest.visible,"effect pool reset")
		b=g.b
		var fresh=unit(side,0,1520.,565.)
		check(not g.sprites[fresh.id].tech_active,"reused atlas")
	g.queue_free()
	await process_frame
	print("Frontline FX failures ",errors)
	quit(errors)
