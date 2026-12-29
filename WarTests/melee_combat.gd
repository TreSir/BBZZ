extends SceneTree
var game
var b
var frames={}
var failures=[]
var prefix="bbzz-melee"
func _initialize():call_deferred("run")

func unit(t,k,x,y):
	b.gold[t]=900
	b.left[t]=60
	b.cooldown[t]=0.
	b.selected[t]=k
	b.pressed=true
	b.recruit(t)
	b.pressed=false
	var s=b.team[t].back()
	s.x=x
	s.y=y
	s.previous=Vector2(x,y)
	s.age=10.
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
	var args=OS.get_cmdline_user_args()
	game.tower.level=1
	game.tower.roster=[0,1,3,4,6,10]
	if "--grass" in args:game.tower.level=7
	game.reset(false)
	game.countdown=0.
	game.follow=false
	game.set_scroll(960.)
	b=game.b
	b.wave=1
	b.rng.seed=783
	var t=int("--mirror" in args)
	var extra="--extra" in args
	if extra:prefix+="extra"
	if t:prefix+="mirror"
	for i in 4:
		var x=1160.+i*395.
		var k=([1,6,10,0] if extra else [3,0,10,3])[i]
		var attacker=unit(t,k,x,578.)
		var defender=unit(1-t,0 if extra and i==1 else 4,x+attacker.dir*minf(113.,b.UNITS[k].reach-3.),578.)
		defender.stun=1.8
		if extra and i==1:defender.guard_started=defender.age
		if i==1 and not extra:attacker.strike=2
		if i==2:defender.hp=12. if extra else 210.
		if i==3 and not extra:attacker.evo=1
	b.gold=[0,0]
	game.render_units(.01)
	var ice_contact=null
	var ice_lane=null
	for frame in 74:
		game._process(1./60.)
		for e in game.effects:
			frames[e[0]]=true
			if e[0]=="frost":
				if not e[2] is Vector3:
					failures.append("missing ice contact")
				elif ice_contact==null:
					ice_contact=e[2]
					ice_lane=e[1]
					if ice_contact.z<=0. or ice_contact.y>=ice_lane.y:failures.append("ice anchor")
				elif ice_contact!=e[2] or ice_lane!=e[1]:failures.append("moving ice origin")
			if e[0] in ["rend","frost","fury","bash","bite","saber"] and e[6]!=(1 if not t else -1):
				failures.append("direction "+e[0])
		if frame==31:
			game.set_battle_paused(true)
			var frozen=game.effects.duplicate(true)
			game._process(.12)
			if game.effects!=frozen:failures.append("pause")
			game.set_battle_paused(false)
		await RenderingServer.frame_post_draw
		if frame in [11,18,23,28,34,41,49,60] and "--capture" in args:
			root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/"+prefix+str(frame)+".png")
	var wanted=["bite","rend","frost","fury","bash"]
	if extra:wanted=["bite","rend","drain","saber","parry","strike","soil" if game.land.spring else "snow"]
	for k in wanted:
		if not frames.has(k):failures.append("missing "+k)
	var at=Vector2(1500.,510.)
	game.fx_push("frost",at,null,game.Melee.Yeti.Frost.DURATION,0,1)
	if game.Melee.size_for("frost",at,game.effects,true)>=1.:failures.append("overlap")
	if game.Melee.size_for("frost",at+Vector2(300,0),game.effects,true)!=1.:failures.append("separate")
	game.reset(false)
	if not game.effects.is_empty():failures.append("pooled effect survived reset")
	print("Melee ",frames.keys()," failures ",failures)
	game.queue_free()
	await process_frame
	quit(failures.size())
