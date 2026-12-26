extends "res://scripts/unit_art.gd"
const RAIL=Rect2(44,753,1512,31)
var buttons={}
func at(pt):
	for key in buttons:
		if buttons[key].has_point(pt):return key
	return ""

func keycap(key,r,msg,active=false,skill=-1):
	buttons[key]=r
	var hot=r.has_point(get_local_mouse_position())
	art("teal" if active else "steel",r,Color(1.2,1.2,1.2) if hot else Color.WHITE)
	if skill>=0:art("skill_"+str(skill),Rect2(r.position+Vector2(11,3),Vector2(68,68)))
	label(r.get_center().x+(33 if skill>=0 else 0),r.get_center().y+8,msg,23,PEARL if active else LIGHT,true,true,4)

func _draw():
	var stage=get_parent()
	art("deck",Rect2(-6,740,1612,170))
	var p=Vector2(44,769)
	var q=p+Vector2(1512,0)
	var knob=p.lerp(q,stage.elapsed/stage.DURATIONS[stage.mode])
	draw_line(p,q,Color("0b1121"),9.)
	draw_line(p,knob,AQUA,4.)
	jewel(knob,12.,PEARL)
	keycap("chain",Rect2(24,794,304,76),"星羽法师 · 连锁闪电",stage.mode==0,2)
	keycap("rage",Rect2(332,794,304,76),"小雪怪 · 狂暴进化",stage.mode==1,3)
	keycap("dash",Rect2(640,794,304,76),"狐面剑士 · 影袭",stage.mode==2,1)
	keycap("season",Rect2(964,799,103,66),"春野" if stage.spring else "雪岭")
	keycap("cycle",Rect2(1071,799,150,66),"自动轮播" if stage.cycle else "单招循环",stage.cycle)
	keycap("speed",Rect2(1225,799,110,66),"0.35×" if stage.slow else "1×",stage.slow)
	keycap("pause",Rect2(1339,799,107,66),"继续" if stage.paused else "暂停",stage.paused)
	keycap("replay",Rect2(1450,799,126,66),"重播")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if at(get_local_mouse_position())!="" or RAIL.has_point(get_local_mouse_position()) else Input.CURSOR_ARROW)