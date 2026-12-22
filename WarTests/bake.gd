extends SceneTree
# Render the editable native skeletons once for shared crowd animation frames.
func _initialize():
	call_deferred("run")
func run():
	var viewport=SubViewport.new()
	viewport.size=Vector2i(320,256)
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for actor in ["Fox","Yeti"]:
		var source=load("res://"+actor+".tscn").instantiate()
		viewport.add_child(source)
		source.position=Vector2(118 if actor=="Fox" else 151,205)
		source.scale=Vector2.ONE*(.18 if actor=="Yeti" else .2)
		var hair=source.get_node_or_null("Skeleton2D/root/head/Art")
		if not hair and actor=="Yeti":
			for spr in source.find_children("*","Sprite2D",true,false):
				if spr.get_parent().name=="head":hair=spr
		var player=source.get_node("AnimationPlayer")
		var sheet=Image.create(3200,256*11,false,Image.FORMAT_RGBA8)
		var index=0
		var bounds=Rect2i()
		for clip in ["idle","walk","attack"]:
			var count={"idle":60,"walk":20,"attack":30}[clip]
			var track=clip if player.has_animation(clip) else "idle"
			player.play(track)
			player.pause()
			for frame in count:
				player.seek(frame/25.,true)
				if hair and actor=="Yeti":
					hair.rotation=.022*sin(frame*TAU*2./count)
				await RenderingServer.frame_post_draw
				var img=viewport.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				var area=img.get_used_rect()
				bounds=area if index==0 else area.merge(bounds)
				sheet.blit_rect(img,Rect2i(0,0,320,256),Vector2i(320*(index%10),256*int(index/10)))
				index+=1
		print(actor," bounds ",bounds," frames ",index)
		sheet.fix_alpha_edges()
		print(sheet.save_png(ProjectSettings.globalize_path("res://art/"+actor+"_poses.png")))
		source.queue_free()
		await process_frame
	quit()