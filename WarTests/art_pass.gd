extends SceneTree
var g
const PREFIX="new-"
func _initialize():call_deferred("test")
func shot(key):
	g.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_png(OS.get_environment("TEMP")+"/bbzz-"+PREFIX+key+".png")
	return im
func test():
	g=load("res://Battle.tscn").instantiate()
	g.check=true
	root.add_child(g)
	g.music.stop()
	g.set_process_input(false)
	g.tower.roster=[0,1,2,3,4,5,6,7,8,9]
	var sheet=Image.create(1000,640,false,Image.FORMAT_RGBA8)
	for i in 4:
		g.tower.level=1+i*6
		g.reset(false)
		g.countdown=0.
		g.follow=false
		g.set_scroll(1040.)
		g.b.rng.seed=1234
		g.b.wave=1
		for side in 2:
			for j in 11:
				g.b.selected[side]=j
				g.b.pressed=true
				g.b.gold[side]=800
				g.b.cooldown[side]=0.
				g.b.recruit(side)
				g.b.release()
				var s=g.b.team[side][-1]
				s.x=1840.-s.dir*(65.+(j%5)*144.+(j/5)*80.)
				s.y=472.+(j/5)*106.
				s.previous=Vector2(s.x,s.y)
				s.age=2.4
				if j in [0,5,9]:s.hp*=.42
				g.sprites[s.id].last_hp=s.hp
				g.sprites[s.id].trailing_hp=s.hp
		g.seconds=2.
		g.update_battle_clock()
		g.render_units(.1)
		g.ui.orders.clear(g.b)
		g.ui.mouse=Vector2.ZERO
		var im=await shot(g.land.terrain)
		sheet.blit_rect(im,Rect2i(390,245,500,320),Vector2i(i%2*500,(i/2)*320))
		if i==1:
			g.ui.mouse=Vector2(471,780)
			await create_timer(.32).timeout
			await shot("hover")
			g.ui.mouse=Vector2.ZERO
			for tick in 45:
				g.tick()
				g.render_units(g.Battle.STEP)
				g.update_battle_clock()
			g.fx.queue_redraw()
			g.ground_fx.queue_redraw()
			await shot("fight")
	sheet.save_png(OS.get_environment("TEMP")+"/bbzz-"+PREFIX+"light.png")
	g.b.elapsed=126.
	g.b.kills[0]=33
	g.b.evolved[0]=2
	g.b.towers=[1310,0]
	g.result=true
	g.b.won=0
	g.ui.report.age=.82
	await shot("won")
	g.b.won=1
	g.b.towers=[0,927]
	await shot("lost")
	g.tower.level=7
	g.route("prepare")
	g.ui.preview=2
	g.ui.camp.age=1.
	await create_timer(1.35).timeout
	await shot("prep")
	g.menu("title")
	g.queue_free()
	await create_timer(.3).timeout
	quit()
