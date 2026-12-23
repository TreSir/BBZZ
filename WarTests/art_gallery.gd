extends SceneTree
# Contact sheet from the same textures used by the game, plus the archived guard.
const Art=preload("res://scripts/character_catalog.gd")
const Rules=preload("res://scripts/battle.gd")
const ARCHIVE="res://../美术参考/旧版角色/00_山羊盾卫/"
var page=Node2D.new()
var font=SystemFont.new()
var old=[]

func _initialize():call_deferred("run")

func run():
	font.font_names=["Microsoft YaHei","Noto Sans CJK SC"]
	font.font_weight=650
	for name in ["头像","立绘"]:
		var data=Image.load_from_file(ProjectSettings.globalize_path(ARCHIVE+name+".png"))
		data.generate_mipmaps()
		old.append(ImageTexture.create_from_image(data))
	var view=SubViewport.new()
	view.size=Vector2i(1680,118+308*ceili((Art.SETS.size()+1)/4.))
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	page.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	page.draw.connect(paint)
	view.add_child(page)
	await RenderingServer.frame_post_draw
	var path=ProjectSettings.globalize_path("res://../美术参考/角色总览.png")
	var result=view.get_texture().get_image().save_png(path)
	print(path," ",error_string(result))
	quit(result)

func fit(tex,rect):
	var factor=rect.size/tex.get_size()
	var size=tex.get_size()*minf(factor.x,factor.y)
	page.draw_texture_rect(tex,Rect2(rect.get_center()-size*.5,size),false)

func paint():
	page.draw_rect(Rect2(Vector2.ZERO,page.get_viewport_rect().size),Color("0e1929"))
	page.draw_string(font,Vector2(36,64),"暴兵战争   /   角色美术总览",0,-1,34,Color("fff1d5"))
	page.draw_string(font,Vector2(1024,61),"头像     ·     技能图标     ·     立绘",HORIZONTAL_ALIGNMENT_RIGHT,620,21,Color("a2c4df"))
	for i in Art.SETS.size()+1:
		var archived=i==Art.SETS.size()
		var id=0 if archived else i
		var item=Art.SETS[id]
		var p=Vector2(32+i%4*408,98+floori(i/4.)*308)
		var accent=Color("ffbc83") if archived else Color("81d6ec")
		page.draw_rect(Rect2(p,Vector2(392,291)),Color("332930" if archived else "1c2c42"))
		page.draw_rect(Rect2(p,Vector2(392,3)),accent)
		var title="旧版" if archived else "%02d"%id
		page.draw_string(font,p+Vector2(18,39),title,0,-1,20,accent)
		page.draw_string(font,p+Vector2(80,40),Rules.UNITS[id].name,0,-1,24,Color("fff1d5"))
		fit(old[0] if archived else item.portrait,Rect2(p+Vector2(18,66),Vector2(100,100)))
		fit(item.skill,Rect2(p+Vector2(28,185),Vector2(80,80)))
		fit(old[1] if archived else item.illustration,Rect2(p+Vector2(128,51),Vector2(253,231)))
