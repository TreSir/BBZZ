extends SceneTree
# Run with a rendering device, then reimport impacts.png. Always sample the
# full procedural painter, never the optimized runtime path.
const Atlas=preload("res://fx/skills/impact_atlas.gd")
const Painter=preload("res://fx/skills/warband.gd")
var melee="--melee" in OS.get_cmdline_user_args()
var root_path="res://fx/skills/melee" if melee else "res://fx/skills/impacts"
var close_art=preload("melee_art.gd").new()
const SIZE=448
const WIDTH=3072
const CENTER=Vector2i(SIZE/2,SIZE/2)
var art=Painter.new()
var fox=preload("res://fx/skills/fox_ink.gd").new()
var mage=preload("res://fx/skills/star_chain.gd").new()
var canvas=Node2D.new()
var meta=Atlas.new()
var images=[]
var key:String
var u:float

func _initialize():call_deferred("run")

func draw_frame():
	if melee:
		close_art.frame(canvas,key,u)
		return
	var p=Vector2.ZERO
	art.spring=key.ends_with("_grass")
	match key:
		"arc_beam1","arc_beam2","arc_beam3":
			var i=int(key.right(1))
			var half=Vector2(Atlas.BEAM_LENGTH[i]*.5,0)
			mage.lightning(canvas,-half,half,.57*u,i,.8 if i==3 else .91)
		"arc_cast":mage.cast(canvas,mage.FIRE+.14*u,1.-u)
		"arc_1","arc_2","arc_3":mage.impact(canvas,p,.73*u,int(key.right(1)))
		"dash_launch":fox.dust(canvas,p,u*.74,1.,.89)
		"dash_land":fox.dust(canvas,p,u*.74,-1.,.6)
		"dash_cut":fox.cut(canvas,u*.59)
		"seed","arrow","volley","gold":
			var seed=key=="seed"
			art.missile_art(canvas,p,Vector2.RIGHT,Vector2.UP,int(key!="arrow"),seed,u,
				art.GOLD if seed or key=="gold" else art.MINT,art.HONEY if key=="gold" else art.JADE)
		"club","pack":art.club(canvas,p,p,1,u,1 if key=="pack" else 0)
		"knife","cross":art.knife(canvas,p,1,u,key=="cross")
		"tusk","ram":art.paint_skill(canvas,"tusk",p,p,u,1.,1,int(key=="ram"),0.,false)
		"bud","feather":art.leaves(canvas,p,1,u,key=="bud")
		"roots","petals":art.blossom(canvas,p,p,1,u,82.,key=="roots")
		"ice_floor","ice_floor_grass","ice_front":
			art.paint_skill(canvas,"stomp",p,p,u,1.,1,0,0.,key.begins_with("ice_floor"))

func run():
	var view=SubViewport.new()
	var aa=2 if melee else 1
	view.size=Vector2i(SIZE,SIZE)*aa
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(art)
	view.add_child(fox)
	view.add_child(mage)
	view.add_child(close_art)
	fox.grip=Vector2(153,16)
	view.add_child(canvas)
	art.crowded=true
	canvas.position=CENTER*aa
	canvas.draw.connect(draw_frame)
	var counts={"club":12,"pack":12,"knife":15,"cross":15,"tusk":16,"ram":16,"bud":13,"feather":11,
		"roots":26,"petals":26,"ice_floor":22,"ice_floor_grass":22,"ice_front":22,
		"arc_beam1":26,"arc_beam2":26,"arc_beam3":26,
		"arc_cast":9,"arc_1":24,"arc_2":24,"arc_3":24,
		"dash_launch":28,"dash_land":28,"dash_cut":24,"seed":18,"arrow":1,"volley":12,"gold":12}
	if melee:counts=close_art.CLIPS
	for name in counts:
		key=name
		canvas.scale=Vector2.ONE*aa*(Atlas.RIG_SCALE if key.begins_with("dash_") or key.begins_with("arc_") else 1.)
		var frames=[]
		meta.frames[key]=frames
		for j in counts[key]:
			u=(j+.25)/counts[key]
			canvas.queue_redraw()
			await RenderingServer.frame_post_draw
			var img=view.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			if aa>1:img.resize(SIZE,SIZE,Image.INTERPOLATE_BILINEAR)
			var box=img.get_used_rect()
			frames.append(Rect2i())
			frames.append(Rect2i(box.position-CENTER,box.size))
			if not box.has_area():continue
			if not Rect2i(0,0,SIZE,SIZE).grow(-2).encloses(box):
				push_error("Clipped "+key+" "+str(box))
				quit(1)
				return
			images.append([img.get_region(box),key,j])
	pack_frames()

func pack_frames():
	images.sort_custom(func(a,b):return a[0].get_height()>b[0].get_height())
	var x=2
	var y=2
	var row=0
	for item in images:
		var size=item[0].get_size()
		if x+size.x+2>WIDTH:
			y+=row+4
			x=2
			row=0
		row=maxi(row,size.y)
		meta.frames[item[1]][item[2]*2]=Rect2i(Vector2i(x,y),size)
		x+=size.x+4
	var atlas=Image.create(WIDTH,y+row+2,false,Image.FORMAT_RGBA8)
	for item in images:
		var image:Image=item[0]
		var src:Rect2i=meta.frames[item[1]][item[2]*2]
		atlas.blit_rect(image,Rect2i(Vector2i.ZERO,src.size),src.position)
	# Transparent viewport pixels have premultiplied RGB. Restore straight alpha
	# for CanvasItem's default blend before filtering at the edges.
	var pixels=atlas.get_data()
	for i in range(3,pixels.size(),4):
		var a=pixels[i]
		if a==0 or a==255:continue
		var inv=255./a
		pixels[i-3]=mini(255,roundi(pixels[i-3]*inv))
		pixels[i-2]=mini(255,roundi(pixels[i-2]*inv))
		pixels[i-1]=mini(255,roundi(pixels[i-1]*inv))
	atlas.set_data(atlas.get_width(),atlas.get_height(),false,Image.FORMAT_RGBA8,pixels)
	atlas.fix_alpha_edges()
	print("Impacts ",images.size()," nonempty frames ",atlas.get_size())
	if atlas.save_png(root_path+".png")!=OK or ResourceSaver.save(meta,root_path+".tres")!=OK:
		quit(1)
		return
	quit()
