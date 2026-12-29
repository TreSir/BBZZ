extends Node2D

const Rules=preload("res://scripts/battle.gd")
const TTL=9.
const CAPACITY=2048
var marks=PackedVector4Array()
var cursor=0
var count=0
var now=0.
var strides={}
var sole:Texture2D

func _ready():
	marks.resize(CAPACITY)
	# Bake one soft compressed pad and its raised, sunlit snow lip.
	var imprint=Image.create(64,36,false,Image.FORMAT_RGBA8)
	for y in 36:
		for x in 64:
			var p=Vector2((x-25.)/18.,(y-17.)/11.)
			var d=p.length()+.065*sin(8.*p.x+3.*p.y)+.045*cos(12.*p.y)
			for toe in [Vector2(1.06,-.74),Vector2(1.45,0),Vector2(1.06,.74)]:
				d=minf(d,p.distance_to(toe)*2.4)
			var lip=smoothstep(.82,1.22,d+.21*p.y)
			var color=Color("445c99").lerp(Color("a2b9eb"),smoothstep(-.68,.46,p.y))
			color=color.lerp(Color.WHITE,lip)
			color.a=(1.-smoothstep(.83,1.46,d))*(.61+.08*lip)
			imprint.set_pixel(x,y,color)
	sole=ImageTexture.create_from_image(imprint)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func clear():
	strides.clear()
	count=0
	cursor=0
	now=0.
	queue_redraw()

func advance(b,clock):
	now=clock
	for line in b.team:
		for s:Rules.Soldier in line:
			# The hovering mage doesn't touch the snow.
			if not s.walk or s.summoned or s.dead or s.type==2:continue
			var scale_factor=clampf(Rules.UNITS[s.type].size/85.,.72,1.6)
			var stride=clampf(24.*scale_factor,19.,34.)
			var step=floori(s.step/(stride*.057))
			if strides.get(s.id,-1)==step:continue
			strides[s.id]=step
			var side=1. if step%2 else -1.
			var drift=sin(step*2.41+s.id*5.13)
			marks[cursor]=Vector4(s.x-s.dir*6.+drift*2.,s.y+side*5.*scale_factor+drift*1.7,now,s.dir*scale_factor)
			cursor=(cursor+1)%CAPACITY
			count=mini(count+1,CAPACITY)
	if count>0:queue_redraw()

func _draw():
	var left=-global_position.x
	for i in count:
		var p=marks[(cursor-1-i+CAPACITY)%CAPACITY]
		var age=now-p.z
		if age>=TTL:
			count=i
			break
		if p.x < left-50. or p.x > left+1650.:continue
		var q=Vector2(p.x,p.y)
		var size=Vector2(23,12)*absf(p.w)
		var fade=1.-smoothstep(1.,TTL,age)
		var extent=Vector2(-size.x if p.w<0. else size.x,size.y)
		draw_texture_rect(sole,Rect2(q-size*.5,extent),false,Color(1,1,1,fade*.76))
		if age<.32:
			var t=age/.32
			for j in 3:
				var push=Vector2(-p.w*t*(12.+j*8.),-sin(PI*t)*(4.+j*3.))
				draw_circle(q+push,(2.9-t)*absf(p.w),Color(1,1,1,.85*(1.-t)))
