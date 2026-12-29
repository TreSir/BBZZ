extends SceneTree
# Optional first import of the blue-backed 3x3 component atlas, before rig_porcupine.gd.
# The runtime uses the finished transparent PNGs in res://art/characters.
const PATH="res://art/characters/14_棘刺豪猪/"
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Pass the original 1024px blue-key atlas path")
		quit(1)
		return
	var sheet=Image.load_from_file(ProjectSettings.globalize_path(args[0]))
	assert(sheet.get_size()==Vector2i(1024,1024))
	sheet.convert(Image.FORMAT_RGBA8)
	var skill=sheet.get_region(Rect2i(724,724,260,260))
	skill.save_png(ProjectSettings.globalize_path(PATH+"技能.png"))
	# JPEG 4:2:0 expands the backing blue by ~1px at silhouettes. Use
	# chroma distance for coverage and suppress only spill-dominant pixels.
	for y in sheet.get_height():
		for x in sheet.get_width():
			var c=sheet.get_pixel(x,y)
			var blue=c.b-maxf(c.r,c.g)
			var coverage=1.-smoothstep(.22,.84,blue)
			if blue>.045:c.b=minf(c.b,maxf(c.r,c.g)+.065)
			c.a=coverage
			sheet.set_pixel(x,y,c)
	sheet.fix_alpha_edges()
	sheet.save_png(ProjectSettings.globalize_path(PATH+"动画/部件.png"))
	var illustration=Image.load_from_file(ProjectSettings.globalize_path(PATH+"立绘.png"))
	var icon=illustration.get_region(Rect2i(468,103,755,755))
	icon.resize(512,512,Image.INTERPOLATE_LANCZOS)
	icon.save_png(ProjectSettings.globalize_path(PATH+"头像.png"))
	quit()
