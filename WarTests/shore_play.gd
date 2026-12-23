extends SceneTree
func _initialize():call_deferred("run")
func run():
	var game=load("res://Battle.tscn").instantiate()
	root.add_child(game)
	game.tower.save_path="user://shore_trial.cfg"
	game.audio_path="user://shore_audio.cfg"
	game.tower.level=7
	game.tower.page=1
	game.tower.unlocked=7
	game.tower.roster=game.Tower.DEFAULT.duplicate()
	game.reset(false)
	game.follow=false
	game.set_scroll(1040.)
	root.title="暴兵战争 · 新芽哨站"
