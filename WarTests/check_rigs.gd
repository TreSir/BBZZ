extends SceneTree
func _initialize():call_deferred("run")
func run():
	var viewport=SubViewport.new()
	viewport.size=Vector2i(410,330)
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for id in OS.get_cmdline_user_args():
		var folder="res://art/characters/"+["04_雪球鼠","05_冰角鹿枪兵","06_雪兔弓手","07_暗影鼬","08_铃兰灵羊","09_冰川巨象"][int(id)-4]+"/动画/"
		var source=load(folder+"Model.tscn").instantiate()
		viewport.add_child(source)
		source.position=Vector2(188,258)
		source.scale=Vector2.ONE*.316
		var player=source.get_node("AnimationPlayer")
		var sheet=Image.create(410*3,330*3,false,Image.FORMAT_RGBA8)
		var j=0
		for data in [["idle",.1],["walk",.18],["walk",.63],["special",.32],["special",.5],["special",.66],["attack",.5],["hurt",.3],["fall",.91]]:
			player.play(data[0])
			player.pause()
			player.seek(data[1]*player.current_animation_length,true)
			await RenderingServer.frame_post_draw
			var img=viewport.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img,Rect2i(Vector2i.ZERO,viewport.size),Vector2i(j%3,floori(j/3.))*viewport.size)
			j+=1
		sheet.save_png(OS.get_environment("TEMP")+"/bbzz-roster"+id+".png")
		source.free()
	quit()
