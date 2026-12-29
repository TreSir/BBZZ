extends SceneTree
const Penguin=preload("res://fx/skills/penguin.gd")
const Art=preload("res://art/characters/13_凝霜企鹅/资源.tres")
const Brush=preload("res://fx/skills/warband.gd")
const Arena=preload("res://scripts/landscape.gd")
const Mouse=preload("res://art/characters/04_雪球鼠/资源.tres")
var b=Brush.new()
var front=Node2D.new()
var rear=Node2D.new()
var stage=Node2D.new()
var clock=0.
var compact=false
const ORIGIN=Vector2(-127,0)
const TARGET=Vector2(120,0)
const FLIGHT=11./30.
const LAND=.28+FLIGHT

func _initialize():call_deferred("run")
func run():
	var land=Arena.new()
	root.add_child(land)
	land.z_index=-2000
	land.pan(1040.)
	land.reset_field(1)
	root.add_child(b)
	root.add_child(stage)
	stage.position=Vector2(766,555)
	stage.scale=Vector2.ONE*3.23
	var pool=Penguin.make_pool()
	pool.position=TARGET
	stage.add_child(pool)
	stage.add_child(rear)
	var actor=Art.model.instantiate()
	stage.add_child(actor)
	actor.position=ORIGIN
	actor.scale=Vector2.ONE*76./600.
	var player=actor.get_node("AnimationPlayer")
	var target=Mouse.model.instantiate()
	stage.add_child(target)
	target.position=TARGET
	target.scale=Vector2(-1.,1.)*56./600.
	stage.add_child(front)
	front.z_index=20
	rear.z_index=-10
	pool.z_index=-15
	front.draw.connect(draw.bind(front,false))
	rear.draw.connect(draw.bind(rear,true))
	assert(Art.battle.get_size()==Vector2(2240,2816))
	for side in 2:
		compact=side==1
		stage.scale.x=-3.23 if compact else 3.23
		for j in 119:
			clock=j/30.
			player.play(("attack" if compact else "special") if clock<.56 else "idle")
			player.pause()
			player.seek(clock if clock<.56 else clock-.56,true)
			var u=(clock-LAND)/3.
			pool.visible=u>=0. and u<1. and not compact
			Penguin.sample_pool(pool,u)
			rear.queue_redraw()
			front.queue_redraw()
			await RenderingServer.frame_post_draw
			if j in [6,12,24,42,101] and not compact:root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/peng-fx"+str(j)+".png")
	print("Penguin rig and shader samples complete")
	quit()

func draw(c,ground):
	if ground:
		b.vfx.clear_back()
		for pos in [ORIGIN,TARGET]:b.halo(c,pos,Vector2(44.,10.),Color("241541ad"))
	else:b.vfx.clear_front()
	var aim=TARGET-Vector2(0.,26.) if compact else TARGET
	if clock<.28:Penguin.paint(b,c,"chill_wind" if compact else "pool_wind",ORIGIN,ORIGIN,1,clock/.28,ground,compact)
	elif clock<LAND:Penguin.paint(b,c,"chill" if compact else "pool_ball",ORIGIN,aim,1,(clock-.28)/FLIGHT,ground,compact)
	elif compact:
		if clock<LAND+.32:Penguin.paint(b,c,"chill_hit",ORIGIN,aim,1,(clock-LAND)/.32,ground,true)
	elif clock<LAND+3.:
		Penguin.paint(b,c,"frost_pool",ORIGIN,TARGET,1,(clock-LAND)/3.,ground,false)
		Penguin.paint(b,c,"frost_ring",ORIGIN,TARGET,1,(clock-LAND)/3.,ground,false)
