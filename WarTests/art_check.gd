extends SceneTree

const Art=preload("res://scripts/character_catalog.gd")
const Rules=preload("res://scripts/battle.gd")
const Poses=preload("res://scripts/poses.gd")
const UI=preload("res://scripts/ui_atlas.gd")
var errors=0

func check(ok,detail):
	if not ok:
		printerr("FAIL ",detail)
		errors+=1

func _initialize():
	call_deferred("run")

func run():
	var ui=UI.new()
	check(Art.SETS.size()==Rules.UNITS.size(),"角色数量")
	for id in Art.SETS.size():
		var item=Art.SETS[id]
		var dir=item.resource_path.get_base_dir()+"/"
		check(item.resource_path.get_base_dir().get_file().begins_with("%02d_"%id),dir)
		var required=[item.portrait,item.illustration,item.skill]
		if id not in [2,10]:required.append(item.battle)
		for tex in required:
			check(tex and tex.resource_path.begins_with(dir) and tex.get_size().x>0,dir+" 图片缺失或跨角色引用")
		check(ui.textures["skill_%d"%id]==item.skill,dir+" 技能图标")
		if item.battle:
			var cell=Poses.COMPANY[id].cell if Poses.COMPANY.has(id) else Poses.CELL
			check(Vector2i(item.battle.get_size())==cell*Vector2i(Poses.columns(id),Poses.ROWS),dir+" 动作帧尺寸")
		check(item.model and item.model.resource_path.begins_with(dir),dir+" 动画场景")
		if not item.model:continue
		var actor=item.model.instantiate()
		var player=actor.get_node_or_null("AnimationPlayer")
		for clip in Poses.CLIPS+(["special"] if Poses.COMPANY.has(id) else [])+(["siege"] if id==9 else []):
			check(player and player.has_animation(clip),dir+" "+clip)
		actor.free()
	print("Character art: ",Art.SETS.size()," units, ",errors," errors")
	quit(errors)
