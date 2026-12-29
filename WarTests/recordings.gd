extends SceneTree
var errors=0
func expect(ok,message):
	if not ok:
		printerr("FAIL ",message)
		errors+=1

func _initialize():
	call_deferred("test")

func test():
	if not "--scratch" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.audio_path="user://sfx_recording_test.cfg"
	game.tower.save_path="user://sfx_recording_tower.cfg"
	game.tower.level=1
	game.tower.roster=[0,1,2,3,6,9,11,12]
	var old=ConfigFile.new()
	old.set_value("audio","music_mute",false)
	old.save(game.audio_path)
	game.load_audio()
	game.mute=false
	game.volume=100
	game.apply_audio()
	var mix=game.sfx
	expect(not game.music.playing and game.music_mute,"old config defaults to music off")
	var bus=AudioServer.get_bus_index("Effects")
	expect(bus>0 and AudioServer.get_bus_index("Voice")>0,"mix buses")
	var count=0
	for key in mix.BANK:
		for clip in mix.clips[key]:
			expect(clip!=null and clip.get_length()>.04,"missing "+key)
			count+=1
		mix.stop_all()
		mix.play(key)
		expect(mix.next_allowed.has(key),"play "+key)
	mix.stop_all()
	expect(count==64,"clip count")
	var mouse={"x":800.,"type":4,"surround":2,"ranged":false}
	var lance={"x":800.,"type":5,"ranged":false}
	var archer={"x":800.,"type":6,"strike":4}
	var mammoth={"x":800.,"type":9,"team":0,"strike":3}
	for test_case in [
		["hit",mouse,lance,"scurry"], ["hit",lance,mammoth,"frost_lance"],
		["arrow",archer,lance,"volley"], ["blink",mouse,lance,"shade_cut"],
		["heal",mouse,{"type":8},"lily_bloom"], ["stomp",mammoth,lance,"glacier_quake"],
		["siege",mammoth,null,"battering"],
		["festival",{"x":800.},lance,"panda_shot"],
		["beat",{"x":800.},lance,"frog_beat"],
		["chill",mouse,lance,"frost_cast"], ["frost_pool",mouse,lance,"frost_pool"],
		["thorns_burst",mouse,null,"quill_burst"], ["hit",{"type":14,"x":800.,"ranged":false},mouse,"quill_jab"],
		["summon_cast",mouse,lance,"lantern_cast"], ["summon_pop",mouse,null,"wisp_pop"],
		["ember",mouse,lance,"wisp_shot"],
		["resonate",{"x":800.},mammoth,"drum_echo"]
	]:
		var camera=mix.BATTLE.WORLD-mix.BATTLE.VIEW if test_case[0]=="siege" else 0.
		mix.battle_event(test_case[0],test_case[1],test_case[2],camera)
		expect(mix.next_allowed.has(test_case[3]),"field cue "+test_case[3])
		mix.stop_all()
	game.reset()
	game.handle("pause")
	expect(mix.frozen,"pause")
	game.handle("mute")
	expect(AudioServer.is_bus_mute(bus) and mix.next_allowed.is_empty(),"mute")
	game.handle("mute")
	game.handle("pause")
	game.handle("music_mute")
	expect(game.music.playing and not AudioServer.is_bus_mute(bus),"music opt in")
	expect(game.music.stream==game.music.SNOW,"snow score")
	game.menu("prepare")
	expect(game.music.stream==game.music.HOME,"home score")
	game.tower.level=7
	game.reset(false)
	expect(game.music.stream==game.music.GRASS,"grass score")
	await create_timer(1.).timeout
	expect(not game.music.outgoing.playing,"fade completes")
	game.tower.level=1
	game.handle("music_mute")
	game.load_audio()
	expect(game.music_mute and not game.music.playing,"music opt out")
	game.menu("title")
	await create_timer(.2).timeout
	var record=AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus,record)
	record.set_recording_active(true)
	game.route("play")
	expect(mix.next_allowed.has("click"),"ui click")
	await create_timer(.28).timeout
	game.route("climb")
	await create_timer(.32).timeout
	game.route("level_1")
	await create_timer(.32).timeout
	game.route("challenge")
	await create_timer(3.2).timeout
	expect(game.b.wave==1 and mix.next_allowed.has("start"),"countdown")
	var b=game.b
	b.rng.seed=88
	b.gold[0]=5000
	for k in b.allowed.size():
		game.choose(k,"test")
		game.release_order()
		await create_timer(.18).timeout
	expect(mix.next_allowed.has("step") and not mix.next_allowed.has("equip"),"march without spawn chime")
	game.rate=2
	await create_timer(4.6).timeout
	for t in 2:
		for i in range(b.team[t].size(),100):
			var k=b.allowed[i%b.allowed.size()] if t==0 else i%b.UNITS.size()
			b.gold[t]=600
			b.left[t]=60
			b.cooldown[t]=0.
			if t==0:b.press(k)
			else:
				b.selected[1]=k
				b.recruit(1)
		expect(b.team[t].size()==100,"full audio stress lineup")
		b.gold[t]=0
		for i in b.team[t].size():
			var unit=b.team[t][i]
			unit.x=b.WORLD*.5-unit.dir*(50+floori(i/7.)*57.)
			unit.y=450+(i%7)*40.
			unit.hp*=10.
			unit.cap=unit.hp
	b.release()
	game.set_scroll(b.WORLD*.5-800.)
	game.follow=false
	await create_timer(2.8).timeout
	print("Combat cues ",mix.next_allowed.keys())
	expect(mix.next_allowed.has("blade") or mix.next_allowed.has("arrow") or mix.next_allowed.has("bolt"),"combat")
	b.shout[0]=0.
	game.handle("act")
	expect(mix.next_allowed.has("rally"),"horn")
	await create_timer(1.9).timeout
	b.payday()
	expect(mix.next_allowed.has("pay"),"pay")
	await create_timer(1.65).timeout
	b.towers[1]=0
	await create_timer(2.85).timeout
	expect(mix.next_allowed.has("victory") and mix.next_allowed.has("break"),"victory")
	record.set_recording_active(false)
	var wav=record.get_recording()
	if wav!=null and wav.get_length()>1:
		wav.save_to_wav(ProjectSettings.globalize_path("res://../WarTests/battle-sfx.wav"))
		print("Recorded ",wav.get_length()," seconds")
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	for result in [1,2]:
		game.reset()
		game.countdown=0.
		game.b.start()
		game.b.towers[0]=0
		if result==2:game.b.towers[1]=0
		game.tick()
		expect(mix.next_allowed.has("defeat" if result==1 else "draw"),"result")
	print("Recordings ",count," errors ",errors)
	quit(errors)
