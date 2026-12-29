extends SceneTree
const Poses=preload("res://scripts/poses.gd")
const Rules=preload("res://scripts/battle.gd")
var errors=0
var game

func _initialize():call_deferred("test")

func expect(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func check_yeti_anchors():
	const Yeti=preload("res://fx/skills/yeti/yeti_fx.gd")
	var model=load("res://art/characters/03_小雪怪/动画/Yeti.tscn").instantiate()
	root.add_child(model)
	var player=model.get_node("AnimationPlayer")
	var torso=model.get_node("Skeleton2D/root/belly/Art")
	var fist=model.get_node("Skeleton2D/root/belly/fist/nearElbow/nearHand/Art")
	player.play("attack")
	player.pause()
	var pixels=Poses.YETI_SCALE*Rules.UNITS[3].size/137.7
	var count=Poses.HURT-Poses.ATTACK
	expect(Yeti.TORSO_X.size()==count and Yeti.FIST.size()==11,"yeti anchor count")
	for frame in mini(count,Yeti.TORSO_X.size()):
		player.seek(player.current_animation_length*frame/count,true)
		var chest=model.to_local(torso.to_global(torso.get_rect().get_center()))*pixels
		expect(absf(chest.x-Yeti.TORSO_X[frame])<1.,"yeti fire anchor %d"%frame)
		if frame<Yeti.FIST.size():
			var hand=model.to_local(fist.to_global(fist.get_rect().get_center()))*pixels
			expect(hand.distance_to(Yeti.FIST[frame])<1.,"yeti punch anchor %d"%frame)
	model.queue_free()

func test():
	check_yeti_anchors()
	game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.check=true
	game.music.stop()
	game.set_process_input(false)
	game.menu("prepare")
	var ui=game.ui
	for id in [3,1,0]:
		ui.mouse=Vector2(330+164*id,240)
		game.route("unit_%d"%id)
		ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var player=ui.models[id].get_node("AnimationPlayer")
		var before=player.current_animation_position
		await create_timer(.13).timeout
		expect(ui.displayed==id and player.current_animation=="idle" and player.current_animation_position!=before,"live idle")
		for other in ui.models:
			if other!=id:expect(not ui.models[other].visible and not ui.models[other].can_process(),"inactive rig")
		var idle=player.get_animation("idle")
		expect(idle.loop_mode==Animation.LOOP_LINEAR,"idle loop")
		for clip in Poses.CLIPS+[{0:"bash",1:"dash",3:"evolve"}[id]]:expect(player.has_animation(clip),clip)
	for id in [2,10]:
		ui.library.scroll_to(0 if id==2 else ui.library.limit())
		ui.mouse=Vector2(658,245) if id==2 else Vector2(658,460)
		game.route("unit_%d"%id)
		ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var model=ui.models[id]
		var player=model.get_node("AnimationPlayer")
		var before=player.current_animation_position
		await create_timer(.12).timeout
		expect(ui.displayed==id and player.current_animation=="idle" and player.current_animation_position!=before,"live showcase %d"%id)
		for clip in Poses.CLIPS:expect(player.has_animation(clip),clip)
		if id==2:expect(model.entrance>0. and model.entrance<1.,"preview assembly")
	game.reset(false)
	await process_frame
	await RenderingServer.frame_post_draw
	expect(ui.displayed==-1,"hide showcase during battle")
	for id in [0,1,3]+Poses.COMPANY.keys():
		for team in 2:
			check_actor(id,team)
	for id in [2,10]:
		for team in 2:check_rig(id,team)
	game.queue_free()
	await create_timer(.12).timeout
	print("Animation checks ",errors," errors")
	quit(errors)

func check_actor(id,team):
	var s=Rules.Soldier.new()
	s.team=team
	s.type=id
	s.id=10*team+id
	s.dir=1 if team==0 else -1
	s.hp=Rules.UNITS[id].hp
	s.cap=s.hp
	s.x=600.
	s.y=525.
	game.spawn(s)
	var actor=game.sprites[s.id]
	var cell=Poses.COMPANY[id].cell if Poses.COMPANY.has(id) else Poses.CELL
	expect(actor.art.texture.get_size()==Vector2(cell)*Vector2(Poses.columns(id),Poses.ROWS),"sheet size")
	expect(actor.art.frame<Poses.WALK and actor.body.scale.x==s.dir,"idle and direction")
	s.walk=true
	s.step=1.6
	actor.sync(.04,false)
	expect(actor.shadow.frame==actor.art.frame and actor.shadow.z_index<actor.z_index,"moving shadow")
	expect(actor.art.frame>=Poses.WALK and actor.art.frame<Poses.ATTACK,"move")
	if Poses.COMPANY.has(id):
		s.previous_step=0.
		s.step=actor.stride_length*.057*.25
		actor.present(.5)
		expect(actor.art.frame==Poses.WALK+2 and actor.shadow.frame==actor.art.frame,"interpolated stride")
	s.walk=false
	s.hp-=8
	actor.sync(.04,false)
	actor.sync(.08,false)
	expect(actor.art.frame>=Poses.HURT and actor.art.frame<Poses.FALL,"hurt")
	s.action=Rules.UNITS[id].wind
	actor.sync(.04,false)
	expect(actor.art.frame==Poses.ATTACK+(10 if id==3 else 15),"hit marker")
	if id==0:s.shield_bash=true
	elif id==1:game.on_event("dash",s,null,0)
	elif id==8:
		s.action=0.
		s.prayer=2.71
	elif id>=4:s.special_attack=true
	else:
		s.action=0.
		s.evo=1
	actor.sync(.06,false)
	expect(actor.art.frame>=Poses.SPECIAL and actor.art.frame<Poses.END,"special")
	if id==9:
		s.special_attack=false
		s.siege_attack=true
		actor.sync(.04,false)
		expect(actor.art.frame==Poses.END+16 and actor.shadow.frame==actor.art.frame,"gate ram at impact")
		s.siege_attack=false
	actor.fall()
	actor.fade(.75)
	expect(actor.shadow.frame==actor.art.frame,"falling shadow")
	expect(actor.art.frame>=Poses.FALL and actor.art.frame<Poses.FALL+7 and actor.art.material==actor.defeat.dissolve,"death avoids rigid roll")
	expect(actor.shadow.self_modulate.a==0. and actor.self_modulate.a==0.,"death clears ground shadow")
	actor.recycle()
	s.prayer=0.
	s.special_attack=false
	s.evo=0
	s.action=0.
	actor.reuse(s)
	expect(actor.art.material==actor.materials[0] and not actor.defeat.visible and actor.body.position==Vector2.ZERO and actor.body.visible,"reset dissolve")
	expect(actor.art.frame<Poses.WALK and actor.modulate.a==1. and actor.bar.visible and not actor.dashing,"clean pooled state")


func check_rig(id,team):
	var s=Rules.Soldier.new()
	s.team=team
	s.id=100+team*Rules.UNITS.size()+id
	s.dir=1 if team==0 else -1
	s.type=id
	s.hp=Rules.UNITS[id].hp
	s.cap=s.hp
	s.x=504.
	s.y=560.
	game.spawn(s)
	var actor=game.sprites[s.id]
	var rig=actor.rig
	expect(actor.body.scale.x==s.dir and actor.animator.assigned_animation=="idle","rig orientation")
	if id==2:expect(not rig.get_node("Skeleton2D").visible,"owl starts as sparks")
	else:check_stride(actor)
	s.walk=true
	s.age=1.
	actor.sync(.1,false)
	expect(actor.animator.assigned_animation=="walk","rig motion")
	if id==2:
		expect(rig.get_node("Skeleton2D").visible and rig.entrance==1.,"assembled")
		for art in rig.assembly:expect(art.position.is_zero_approx() and art.scale.is_equal_approx(Vector2.ONE),"assembly rest pose")
	s.walk=false
	s.action=Rules.UNITS[id].wind
	actor.sync(.1,false)
	expect(actor.animator.assigned_animation=="attack","rig attack")
	if id==2:expect(rig.staff.position.is_equal_approx(rig.GEM),"staff meets projectile")
	s.action=0.
	s.hp-=4.
	actor.sync(.02,false)
	expect(actor.animator.assigned_animation=="hurt","rig flinch")
	actor.fall()
	actor.fade(.84)
	expect(actor.animator.assigned_animation=="fall" and not actor.body.visible and actor.defeat.visible,"rig dissolved with trailing shards")
	game.recycle(actor)
	s.age=0.
	game.spawn(s)
	expect(game.sprites[s.id]==actor and not actor.falling and actor.modulate.a==1.,"reused")
	if id==2:
		expect(not rig.get_node("Skeleton2D").visible,"replay entrance")
		expect(actor.shadow.self_modulate.a==0.,"no stale shadow before assembly")


func check_stride(actor):
	var bones=actor.rig.get_node("Skeleton2D")
	var paw=bones.get_node("Fore/Pad")
	var elbow=bones.get_node("Fore/Elbow")
	var ruff=bones.get_node("Spine/Ruff")
	actor.set_motion("idle",0.)
	var planted=paw.position
	var joint=elbow.position
	var fur=ruff.position
	actor.set_motion("idle",.25)
	expect(planted.distance_to(paw.position)<.1,"idle paw planted")
	expect(joint.distance_to(elbow.position)>20. and fur.distance_to(ruff.position)>12.,"breathing displaces joint and mane")
	actor.set_motion("walk",1./12.)
	var contact=paw.global_position
	actor.set_motion("walk",1.5/12.)
	var mid=(contact.x-paw.global_position.x)*actor.s.dir
	expect(absf(mid-actor.WOLF_STRIDE*actor.rig.scale.x/24.)<.2,"smooth contact between key poses")
	actor.set_motion("walk",3./12.)
	var travel=(contact.x-paw.global_position.x)*actor.s.dir
	expect(absf(travel-actor.WOLF_STRIDE*actor.rig.scale.x/6.)<.2,"stride follows ground")
	expect(absf(contact.y-paw.global_position.y)<.2,"stance stays level")
	actor.set_motion("walk",.84)
	expect(contact.y-paw.global_position.y>7.,"airborne")
	actor.set_motion("idle",0.)
