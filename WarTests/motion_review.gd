extends SceneTree
# Review the baked frames used by both teams on a common, locked baseline.
# Optional --before compares against TEMP/bbzz-oldsheet{unit}.png.
const Poses=preload("res://scripts/poses.gd")
const MAMMOTH=[["walk",[60,64,68,72,76]],["attack",[80,89,95,99,105]],["special",[134,142,147,150,155]],["siege",[160,169,176,180,185]],["fall",[118,122,126,129,133]]]
const COMPANY=[["walk",[60,64,68,72,76]],["special",[134,142,147,150,155]],["attack",[80,89,95,99,105]]]
var tmp=OS.get_environment("TEMP")+"/bbzz-"
func _initialize():
	var compare="--before" in OS.get_cmdline_user_args()
	for set in [[9],[4,5,6,7,8]]:
		var mammoth=set[0]==9
		var clips=MAMMOTH if mammoth else COMPANY
		var cell=Vector2i(320,218) if mammoth else Vector2i(242,184)
		var feet=Vector2i(148,195) if mammoth else Vector2i(119,151)
		var sheet=Image.create(cell.x*5,cell.y*(clips.size() if mammoth else set.size())*(2 if compare else 1),false,Image.FORMAT_RGBA8)
		var row=0
		for id in set:
			var spec=Poses.COMPANY[id]
			var current=Image.load_from_file(ProjectSettings.globalize_path("res://art/characters/"+spec.folder+"/动画/动作帧.png"))
			var old=Image.load_from_file(tmp+"oldsheet"+str(id)+".png") if compare else null
			for pair in clips:
				if not mammoth and pair[0]!=("walk" if "--walk" in OS.get_cmdline_user_args() else "special"):continue
				for before in ([true,false] if compare else [false]):
					var cols=10 if before else Poses.columns(id)
					var source=old if before else current
					var size=source.get_size()/Vector2i(cols,Poses.ROWS)
					var origin=Vector2i(148,184) if mammoth and before else Vector2i(spec.origin)
					var frames=[134,142,147,150,155] if pair[0]=="siege" and before else pair[1]
					for i in frames.size():
						var offset=Vector2i(i,row)*cell
						sheet.fill_rect(Rect2i(offset,cell-Vector2i.ONE),Color("263248" if before else "203c46"))
						sheet.fill_rect(Rect2i(offset+Vector2i(0,feet.y),Vector2i(cell.x-1,1)),Color("54717b"))
						var tile=Vector2i(frames[i]%cols,floori(float(frames[i])/cols))
						sheet.blend_rect(source,Rect2i(tile*size,size),offset+feet-origin)
					row+=1
		var path=tmp+("giant" if mammoth else "company")+("-compare" if compare else "")+".png"
		print(path)
		sheet.save_png(path)
	quit()
