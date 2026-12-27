extends Resource
# Each frame is stored as two Rect2i values, one for sampling and one for
# positioning relative to the contact point. Empty tail frames cost no draw.
@export var frames:Dictionary
const RIG_SCALE=.45
const BEAM_LENGTH=[0.,300.,300.,720.]

func paint(canvas:CanvasItem,texture:Texture2D,key:String,at:Vector2,side:int,u:float,stretch:=Vector2.ONE,angle:=0.):
	var data:Array=frames[key]
	var i:=clampi(int(u*(data.size()>>1)),0,(data.size()>>1)-1)*2
	var src:Rect2i=data[i]
	if not src.has_area():return
	canvas.draw_set_transform(at,angle,stretch*Vector2(side,1.))
	canvas.draw_texture_rect_region(texture,data[i+1],src)
	canvas.draw_set_transform(Vector2.ZERO)
