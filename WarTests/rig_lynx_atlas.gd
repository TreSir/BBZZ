extends SceneTree
# Pack the original cutout sheet without resampling the source painted shapes.
const DIR="res://art/characters/15_萤灯灵猫/"
func _initialize():
	var sheet=Image.load_from_file(ProjectSettings.globalize_path(DIR+"动画/部件.png"))
	var spells=Image.load_from_file(ProjectSettings.globalize_path(DIR+"幽晶.png"))
	assert(sheet.get_size()==Vector2i(1254,1254) and spells.get_size()==sheet.get_size())
	region(sheet,Rect2i(777,916,277,175),"晶光小偶")
	# The painted portrait is independent of the rig and must survive re-bakes.
	region(spells,Rect2i(608,628,626,626),"技能")
	quit()

func region(sheet:Image,rect:Rect2i,key:String):
	var image=sheet.get_region(rect)
	image.fix_alpha_edges()
	assert(image.save_png(ProjectSettings.globalize_path(DIR+key+".png"))==OK)
