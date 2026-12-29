extends SceneTree
# Exercise the saved rig at the exact instants used to bake the battle atlas.
const Poses=preload("res://scripts/poses.gd")
const Hare=preload("res://art/characters/06_雪兔弓手/动画/Model.tscn")
func _initialize():call_deferred("check_rig")

func check_rig():
	var actor=Hare.instantiate()
	root.add_child(actor)
	var player=actor.get_node("AnimationPlayer")
	var cord=actor.get_node("Bowstring")
	var grip=actor.get_node("Skeleton2D/Hip/Body/FarArm/FarElbow/FarHand")
	var bow=grip.get_node("Bow")
	var arrow=cord.free_string.get_parent()
	var clips=Poses.CLIPS+["special"]
	var failed=false
	for i in clips.size():
		var clip=clips[i]
		player.play(clip)
		player.pause()
		var count=Poses.START[i+1]-Poses.START[i]
		var releases=[]
		var loaded=false
		var drift=0.
		for f in count:
			player.seek(player.current_animation_length*f/count,true)
			if cord.get_point_count()!=3:
				push_error("Missing bowstring")
				quit(1)
				return
			var nock=cord.to_global(cord.points[1])
			drift=maxf(drift,bow.global_position.distance_to(grip.global_position))
			drift=maxf(drift,cord.to_global(cord.points[0]).distance_to(cord.top.global_position))
			drift=maxf(drift,cord.to_global(cord.points[2]).distance_to(cord.bottom.global_position))
			if cord.arrow.visible:
				drift=maxf(drift,nock.distance_to(cord.pull.global_position))
				drift=maxf(drift,nock.distance_to(arrow.global_position))
			elif loaded and clip in ["attack","special"]:
				releases.append(f)
				if nock.distance_to(cord.pull.global_position)<100.:
					push_error("%s frame %d: string stuck to hand"%[clip,f])
					failed=true
			loaded=cord.arrow.visible
		print(clip," drift ",drift," releases ",releases)
		if drift>1. or (clip=="special" and releases!=[13,19,25]) or (clip=="attack" and releases!=[15]):
			failed=true
	actor.free()
	quit(1 if failed else 0)
