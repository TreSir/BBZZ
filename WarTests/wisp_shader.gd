extends SceneTree
# Freeze the actual pooled sprite transforms and exercise only the shader clock.
const Actor=preload("res://scripts/soldier.gd")
const Battle=preload("res://scripts/battle.gd")
var errors=0

func _initialize():call_deferred("run")

func sample(t:float):
	RenderingServer.global_shader_parameter_set("battle_clock",t)
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if "--capture" in OS.get_cmdline_user_args():
		img.save_png(OS.get_environment("TEMP")+"/bb-wisp-%d.png"%roundi(t*100.))
	return img.get_data()

func expect(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1

func run():
	var back=TextureRect.new()
	back.texture=preload("res://art/ui/modes/valley.png")
	back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	back.size=Vector2(1600,900)
	back.modulate=Color(.68,.71,.82)
	root.add_child(back)
	var actors=[]
	var b=Battle.new()
	for team in 2:
		var owner=Battle.Soldier.new()
		owner.type=Battle.LYNX
		owner.team=team
		owner.dir=1-2*team
		owner.x=700.
		owner.y=500.
		b.summon(owner)
		var pet=b.team[team].back()
		pet.x=435.+team*730.
		pet.y=660.
		pet.age=1.
		var actor=Actor.new()
		root.add_child(actor)
		actor.setup(pet)
		actor.scale=Vector2.ONE*8.
		actor.art.rotation=0.
		actor.art.position=Vector2(0,-25.)
		actors.append(actor)
		expect(actor.art.material.shader==Actor.WISP_SHADER,"shader")
	await create_timer(.25).timeout
	var first=await sample(2.)
	var held=await sample(2.)
	expect(first==held,"frozen on pause")
	var moving=await sample(2.24)
	expect(first!=moving,"advances with battle clock")
	for actor in actors:
		var pet=actor.s
		actor.recycle()
		pet.id+=10
		actor.reuse(pet)
		expect(is_equal_approx(actor.art.material.get_shader_parameter("offset"),pet.id*.63),"reset phase on reuse")
	print("Wisp shader errors ",errors)
	quit(errors)
