extends SceneTree
# Render the editable native skeletons once for shared crowd animation frames.
const Poses=preload("res://scripts/poses.gd")
func _initialize():
	call_deferred("run")

func run():
	var viewport=SubViewport.new()
	viewport.size=Poses.CELL
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var args=OS.get_cmdline_user_args()
	var rigs={
		"Goat":["00_山羊盾卫",Poses.GOAT_ORIGIN,Poses.GOAT_SCALE,"bash"],
		"Fox":["01_狐面剑士",Poses.FOX_ORIGIN,Poses.FOX_SCALE,"dash"],
		"Yeti":["03_小雪怪",Poses.YETI_ORIGIN,Poses.YETI_SCALE,"evolve"]
	}
	for actor in rigs:
		if Array(args).any(func(arg):return rigs.has(arg)) and actor not in args:continue
		var data=rigs[actor]
		var folder="res://art/characters/"+data[0]+"/动画/"
		var source=load(folder+actor+".tscn").instantiate()
		viewport.add_child(source)
		source.position=data[1]
		source.scale=Vector2.ONE*data[2]
		var player=source.get_node("AnimationPlayer")
		var sheet=Image.create(Poses.CELL.x*Poses.COLS,Poses.CELL.y*Poses.ROWS,false,Image.FORMAT_RGBA8)
		var clips=Poses.CLIPS+[data[3]]
		var valid=true
		for i in clips.size():
			var clip=clips[i]
			var count=Poses.START[i+1]-Poses.START[i]
			var bounds=Rect2i()
			if not player.has_animation(clip):
				push_error("Missing animation "+actor+" "+clip)
				quit(1)
				return
			player.play(clip)
			player.pause()
			for frame in count:
				var index=Poses.START[i]+frame
				player.seek(frame*player.current_animation_length/count,true)
				await RenderingServer.frame_post_draw
				var img=viewport.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				var area=img.get_used_rect()
				bounds=area if frame==0 else area.merge(bounds)
				var tile=Vector2i(index%Poses.COLS,floori(float(index)/Poses.COLS))
				sheet.blit_rect(img,Rect2i(Vector2i.ZERO,Poses.CELL),tile*Poses.CELL)
			print(actor," ",clip," ",bounds)
			if not Rect2i(Vector2i.ZERO,Poses.CELL).grow(-2).encloses(bounds):valid=false
		if not valid:
			push_error("Clip extends beyond the atlas cell")
			quit(1)
			return
		sheet.fix_alpha_edges()
		if sheet.save_png(ProjectSettings.globalize_path(folder+"动作帧.png"))!=OK:
			quit(1)
			return
		source.queue_free()
		await process_frame
	quit()
