extends SceneTree
const Rules=preload("res://scripts/battle.gd")
const Actor=preload("res://scripts/soldier.gd")
var failures=0
const Poses=preload("res://scripts/poses.gd")
var path=OS.get_environment("TEMP")+"/bbzz-defeat"
func _initialize():call_deferred("run")

func check(ok:bool,msg:String):
	if not ok:
		push_error(msg)
		failures+=1

func make_unit(id,team):
	var s=Rules.Soldier.new()
	s.type=id
	s.team=team
	s.dir=1 if team==0 else -1
	s.id=31+id+team*20
	s.age=7.
	s.hp=Rules.UNITS[id].hp
	s.cap=s.hp
	s.x=447.
	s.y=540.
	s.previous=Vector2(s.x,s.y)
	return s

func run():
	var vp=SubViewport.new()
	vp.size=Vector2i(308,212)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var field=Node2D.new()
	vp.add_child(field)
	var frames=[0,7,13,17,21,26]
	var save_all="--sheet" in OS.get_cmdline_user_args()
	var units=[9,2,10,3,4,5,6,7,8,0,1,3,11,12,13,14,15]
	var compare="--compare" in OS.get_cmdline_user_args()
	for row in units.size():
		var id=units[row]
		var s=make_unit(id,0)
		if row==3:s.evo=1
		var actor=Actor.new()
		field.add_child(actor)
		actor.setup(s)
		if s.evo:
			actor.evolved_at=3.
			actor.sync(.45,false)
		var scale=138./(actor.h*actor.grow)
		field.scale=Vector2.ONE*scale
		field.position=Vector2(150,182)-actor.position*scale
		await RenderingServer.frame_post_draw
		if compare:await baseline(vp,actor,row)
		var sheet=Image.create(6*vp.size.x,(6 if save_all else 1)*vp.size.y,false,Image.FORMAT_RGBA8)
		for f in (range(36) if save_all else frames):
			if f==0:actor.fall()
			actor.fade(f/35.)
			await RenderingServer.frame_post_draw
			var img=vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var rect=img.get_used_rect()
			if f in [0,13,17,21,26]:
				check(rect.has_area(),"missing death frame %s %s"%[id,f])
			if f==35:check(not rect.has_area(),"lingering fragment %s"%id)
			var j=f if save_all else frames.find(f)
			sheet.blit_rect(img,Rect2i(Vector2i.ZERO,vp.size),vp.size*Vector2i(j%6,floori(j/6.)))
		sheet.save_png(path+str(row)+".png")
		print("checked ",Rules.UNITS[id].name," evo=",s.evo)
		actor.recycle()
		actor.reuse(make_unit(id,0))
		check(actor.body.visible and not actor.defeat.visible and actor.self_modulate.a==1.,"pooled body")
		for part in actor.defeat.layers:check(part.material==actor.materials[0],"stale dissolve")
		for part in actor.defeat.magic:check(part.visible,"stale orbit")
		actor.free()
	vp.free()
	await battle()
	print("Defeat checks ",failures," failures")
	quit(failures)

# Historical reference uses the entire authored fall and a whole-character fade.
# Build comparison sheets from the same pose assets, camera and character scale.
func baseline(vp,actor,row):
	var prior=Image.create(vp.size.x*6,vp.size.y*6,false,Image.FORMAT_RGBA8)
	actor.bar.hide()
	if actor.rage_fx:actor.rage_fx.hide()
	for frame in 36:
		var t=frame/35.
		if actor.rig:actor.set_motion("fall",t)
		else:actor.art.frame=Poses.sample(Poses.FALL,Poses.SPECIAL,t)
		actor.modulate.a=1.-smoothstep(.62 if actor.rig else .64,1.,t)
		await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		prior.blit_rect(img,Rect2i(Vector2i.ZERO,vp.size),vp.size*Vector2i(frame%6,floori(frame/6.)))
	prior.save_png(path+"-before"+str(row)+".png")
	actor.modulate=Color.WHITE
	actor.last_pose=-1
	actor.sync(0.,false)

func battle():
	var game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.mute=true
	game.music.stop()
	game.reset(false)
	game.countdown=0.
	game.follow=false
	game.set_scroll(960.)
	var b=game.b
	b.wave=1
	b.gold[1]=0
	var units=[]
	for i in 12:
		var s=make_unit(i%11,i%2)
		s.id=i+128
		s.x=1130.+(i%6)*245.
		s.y=470.+floori(i/6.)*178.
		if i==11:s.type=9
		s.previous=Vector2(s.x,s.y)
		game.spawn(s)
		units.append(s)
	await RenderingServer.frame_post_draw
	for s in units:b.hurt(s,9999.,null)
	check(game.fallen.size()==12,"fallen list")
	for frame in 65:
		game._process(1./60.)
		if frame==14:
			var m=game.fallen[0][0].defeat.dissolve
			var phase=m.get_shader_parameter("phase")
			game.set_battle_paused(true)
			game._process(.4)
			check(phase==m.get_shader_parameter("phase"),"pause")
			game.set_scroll(1100.)
			check(is_equal_approx(phase,m.get_shader_parameter("phase")),"pan changed time")
			game.set_scroll(960.)
			game.set_battle_paused(false)
		await RenderingServer.frame_post_draw
		if frame in [10,20,27,35]:
			root.get_texture().get_image().save_png(path+"-fight"+str(frame)+".png")
	check(game.fallen.is_empty(),"recycled after effect")
	if "--burst" in OS.get_cmdline_user_args():
		await burst(game)
	game.queue_free()
	await process_frame

func burst(game):
	var group=[]
	for i in 160:
		var s=make_unit(i%11,i%2)
		s.id=1200+i
		s.x=1070.+(i%20)*72.
		s.y=408.+floori(i/20.)*40.
		s.previous=Vector2(s.x,s.y)
		s.age=10.
		game.spawn(s)
		group.append(s)
	for f in 4:await RenderingServer.frame_post_draw
	var start=Time.get_ticks_usec()
	for victim in group:game.b.hurt(victim,99999.,null)
	var setup_ms=(Time.get_ticks_usec()-start)/1000.
	check(game.fallen.size()==160,"simultaneous deaths")
	var samples=[]
	var last=start
	for f in 64:
		game._process(1./60.)
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		samples.append((now-last)/1000.)
		last=now
	var first=samples[0]
	samples.sort()
	print("160 simultaneous deaths: setup ms ",setup_ms," first frame ms ",first," median ms ",samples[32]," p95 ms ",samples[60]," max ms ",samples.back())
	check(game.fallen.is_empty(),"burst recycle")
