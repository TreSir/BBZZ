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
	for id in Poses.COMPANY:
		var unit=Poses.COMPANY[id]
		rigs[str(id)]=[unit.folder,unit.origin,unit.scale,"special"]
	var failed=false
	for actor in rigs:
		if Array(args).any(func(arg):return rigs.has(arg)) and actor not in args:continue
		var data=rigs[actor]
		var folder="res://art/characters/"+data[0]+"/动画/"
		var company=Poses.COMPANY.get(int(actor))
		var cell=company.cell if company else Poses.CELL
		# Subpixel outlines and bowstrings need more than a single sample per pixel.
		var quality=2 if company else 1
		viewport.size=cell*quality
		var source=load(folder+("Model" if company else actor)+".tscn").instantiate()
		viewport.add_child(source)
		source.position=data[1]*quality
		source.scale=Vector2.ONE*data[2]*quality
		var player=source.get_node("AnimationPlayer")
		var cols=Poses.columns(int(actor))
		var sheet=Image.create(cell.x*cols,cell.y*Poses.ROWS,false,Image.FORMAT_RGBA8)
		var clips=Poses.CLIPS+[data[3]]
		var starts=Poses.START.duplicate()
		if actor=="9":
			clips.append("siege")
			starts.append(Poses.SIEGE_END)
		var valid=true
		var sockets={}
		for i in clips.size():
			var clip=clips[i]
			var count=starts[i+1]-starts[i]
			var bounds=Rect2i()
			# Store the weapon centre alongside each baked frame, in the same
			# 600-unit space as the rig. FX can follow it without live bones.
			var socket:Node2D
			if actor in ["13","15"] and clip in ["attack","special"]:
				socket=source.get_node("Skeleton2D/Orb" if actor=="13" else "Skeleton2D/Chain/Lamp")
				sockets[clip]=Curve2D.new()
			if not player.has_animation(clip):
				push_error("Missing animation "+actor+" "+clip)
				quit(1)
				return
			player.play(clip)
			player.pause()
			for frame in count:
				var index=starts[i]+frame
				player.seek(frame*player.current_animation_length/count,true)
				await RenderingServer.frame_post_draw
				if socket:
					var offset=Vector2.ZERO if actor=="13" else Vector2(0.,68.)
					sockets[clip].add_point(source.to_local(socket.to_global(offset)))
				var img=viewport.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				if quality>1:
					img.fix_alpha_edges()
					img.resize(cell.x,cell.y,Image.INTERPOLATE_BILINEAR)
				var area=img.get_used_rect()
				bounds=area if frame==0 else area.merge(bounds)
				var tile=Vector2i(index%cols,floori(float(index)/cols))
				sheet.blit_rect(img,Rect2i(Vector2i.ZERO,cell),tile*cell)
			print(actor," ",clip," ",bounds)
			if not Rect2i(Vector2i.ZERO,cell).grow(-2).encloses(bounds):valid=false
		if not valid:
			push_error("Clip extends beyond the atlas cell "+actor)
			failed=true
			source.free()
			continue
		for clip in sockets:
			if ResourceSaver.save(sockets[clip],folder+clip+"_socket.tres")!=OK:
				quit(1)
				return
		sheet.fix_alpha_edges()
		if sheet.save_png(ProjectSettings.globalize_path(folder+"动作帧.png"))!=OK:
			quit(1)
			return
		source.queue_free()
		await process_frame
	quit(1 if failed else 0)
