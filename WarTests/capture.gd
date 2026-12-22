extends SceneTree
var game
func _initialize():
	call_deferred("test")
func shot(n):
	game.render_units(.1)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../WarTests/v2-"+n+".png"))
func test():
	game=load("res://Battle.tscn").instantiate()
	game.check=true
	root.add_child(game)
	var b=game.b
	b.rng.seed=701
	await shot("intro")
	var build=[3,3,2,2,1,1,1,0,2,0,1,1]
	game.countdown=0.
	b.start()
	b.press(build[0])
	var evol=false
	var peak=0
	for i in 18001:
		if b.won>=0:break
		b.selected[0]=build[b.bought[0]%build.size()]
		if b.shout[0]<.00001 and b.team[0].size()>=3:
			for s in b.team[0]:
				if s.pending:
					game.handle("act")
					break
		game.tick()
		game.ttl-=1./30.
		if i%14==0:
			game.render_units(.2)
			await process_frame
		if b.evolved[0] and not evol:
			evol=true
			await shot("evo")
		if i in [89,390,445,567,920,1440,2260,3120,4590,6780]:await shot(str(i))
		if b.team[0].size()+b.team[1].size()>peak+15:
			peak=b.team[0].size()+b.team[1].size()
			await shot("crowd"+str(peak))
	print("Match ",b.won," seconds ",b.elapsed," evolved ",b.evolved," kills ",b.kills)
	await shot("end")
	quit()