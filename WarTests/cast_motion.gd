extends SceneTree
# Check weapon sockets, the mirrored spirit approach and the recovery after
# the target disappears. --capture also produces a native rig pose sheet.
const Actor=preload("res://scripts/soldier.gd")
const Battle=preload("res://scripts/battle.gd")
const Poses=preload("res://scripts/poses.gd")
const Cat=preload("res://fx/skills/lynx.gd")
const Bird=preload("res://fx/skills/penguin.gd")
var errors=0

func _initialize():call_deferred("run")

func check(ok,what):
	if not ok:
		push_error(what)
		errors+=1

func spirit(side):
	var pet=Battle.Soldier.new()
	pet.id=24
	pet.type=Battle.LYNX
	pet.team=side
	pet.dir=1-2*side
	pet.summoned=true
	pet.hp=30.
	pet.cap=30.
	pet.age=2.
	var actor=Actor.new()
	root.add_child(actor)
	actor.setup(pet)
	return actor

func sample(actor,t):
	var pet=actor.s
	var wind=Battle.Units.PERKS.summon_wind
	var point=Vector2(51.*pet.dir,-33.)
	pet.age=2.+t
	pet.wind=maxf(0.,wind-t)
	pet.pending=t<wind
	pet.action=maxf(0.,2.*wind-t)
	actor.wisp_goal=point
	if not pet.pending:
		pet.age=2.+wind
		actor.wisp_contact(point)
		pet.age=2.+t
	actor.sync(0.,false)
	actor.present(0.)

func run():
	var capture="--capture" in OS.get_cmdline_user_args()
	var sheet=Image.create(1440,920,false,Image.FORMAT_RGB8) if capture else null
	var view=SubViewport.new()
	view.size=Vector2i(288,230)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg=ColorRect.new()
	bg.color=Color("273c53")
	bg.size=view.size
	view.add_child(bg)
	var row=0
	for path in [Bird.THROW,Bird.LOB,Cat.SWING,Cat.CALL]:
		var id=15 if path in [Cat.SWING,Cat.CALL] else 13
		var clip="special" if path in [Bird.LOB,Cat.CALL] else "attack"
		var model=load("res://art/characters/"+Poses.COMPANY[id].folder+"/动画/Model.tscn").instantiate()
		view.add_child(model)
		model.scale=Vector2.ONE*.275
		model.position=Vector2(122,207)
		var player=model.get_node("AnimationPlayer")
		player.play(clip)
		player.pause()
		var socket=model.get_node("Skeleton2D/Chain/Lamp" if id==15 else "Skeleton2D/Orb")
		var count=Poses.END-Poses.SPECIAL if clip=="special" else Poses.HURT-Poses.ATTACK
		check(path.point_count==count,"socket length")
		for frame in count:
			var phase=float(frame)/count
			player.seek(phase*player.current_animation_length,true)
			var centre=model.to_local(socket.to_global(Vector2(0.,68.) if id==15 else Vector2.ZERO))
			check(centre.distance_to(path.get_point_position(frame))<.05,"socket differs from pose")
		var rise=path.get_point_position(count/4).y-path.get_point_position(count/2).y
		var minimum=125. if id==15 else (430. if clip=="special" else 290.)
		check(rise>minimum,"short stroke "+clip+" "+str(rise))
		if capture and path!=Cat.CALL:
			var moments=[0.,.24,.39,.50,.74]
			for i in moments.size():
				player.seek(moments[i]*player.current_animation_length,true)
				await RenderingServer.frame_post_draw
				var img=view.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img,Rect2i(Vector2i.ZERO,view.size),Vector2i(i*288,row*230))
		model.free()
		row+=1
	for side in 2:
		var actor=spirit(side)
		var wind=Battle.Units.PERKS.summon_wind
		sample(actor,0.)
		var home=actor.art.position
		sample(actor,wind*.34)
		check(actor.art.position.y<home.y-10.,"no anticipation")
		sample(actor,wind)
		var face=actor.body.transform*(actor.art.position+Vector2(13.,3.).rotated(actor.art.rotation))
		check(face.distance_to(actor.wisp_goal)<.1,"contact off centre")
		var low=-INF
		for i in range(1,22):
			sample(actor,wind+i/60.)
			low=maxf(low,actor.art.position.y)
		check(low>-24. and low< -10.,"recovery bank outside hover band")
		sample(actor,wind+.1)
		var pet=actor.s
		actor.recycle()
		pet.action=0.
		pet.age=2.
		actor.reuse(pet)
		check(actor.wisp_goal==Vector2.INF and actor.wisp_energy==0. and actor.art.position.distance_to(home)<.1,"stale dive")
		if capture and side==0:
			var rig=Node2D.new()
			view.add_child(rig)
			rig.scale=Vector2.ONE*2.65
			rig.position=Vector2(86,178)
			actor.reparent(rig,false)
			var times=[0.,.07,.133,wind,wind+.125]
			for i in times.size():
				sample(actor,times[i])
				RenderingServer.global_shader_parameter_set("battle_clock",times[i]+2.)
				await RenderingServer.frame_post_draw
				var img=view.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img,Rect2i(Vector2i.ZERO,view.size),Vector2i(i*288,690))
		actor.free()
	if capture:sheet.save_png(OS.get_environment("TEMP")+"/bb-cast.png")
	view.free()
	print("Cast motion errors ",errors)
	quit(errors)
