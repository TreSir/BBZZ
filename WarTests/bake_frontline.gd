extends SceneTree
# Bake an additive pass on the existing native skeletons. Original atlases stay unchanged.
const Poses=preload("res://scripts/poses.gd")
var joints={}
var player:AnimationPlayer

func _initialize():call_deferred("run")

func pose(clip,t):
	player.play(clip)
	player.pause()
	player.seek(t*player.current_animation_length,true)

func move(key,x,y,degrees):
	var joint=joints[key]
	joint.position+=Vector2(x,y)
	joint.rotation+=deg_to_rad(degrees)

func shield(frame:int):
	var marching=frame>=16
	var t=(frame-16)/20. if marching else frame/15.
	pose("walk" if marching else "idle",t)
	var lift=1. if marching else smoothstep(0.,.65,t)+.13*sin(smoothstep(.2,1.,t)*PI)
	var thump=sin(smoothstep(.45,1.,t)*PI) if not marching else 0.
	move("Wall",45.*lift,-83.*lift-24.*thump,-9.*lift)
	move("Glove",35.*lift,-78.*lift,-12.*lift)
	move("Shoulder",17.*lift,-16.*lift,-7.*lift)
	move("Head",12.*lift,23.*lift+16.*thump,2.*lift)
	move("Body",9.*lift,13.*lift,2.*lift)
	move("Mantle",0.,0.,6.*lift+8.*thump)
	move("Beard",0.,0.,-10.*thump)

func toss(t):
	# A crouch and a rising scoop with the club, releasing at frame 12.
	pose("special",t*.83 if t<.5 else .415+(t-.5)*1.17)
	var wind=sin(PI*smoothstep(.0,.51,t))
	var flick=smoothstep(.29,.5,t)*(1.-smoothstep(.51,.91,t))
	var land=sin(PI*smoothstep(.55,.90,t))
	move("Head",-10.*wind,-5.*flick,-11.*wind-7.*flick+6.*land)
	move("ClubArm",24.*flick,-43.*flick,18.*wind+36.*flick)
	move("Club",0.,0.,-13.*wind+18.*flick)
	move("Shield",-12.*wind,22.*wind+14.*flick,12.*wind)
	move("Ear",0.,0.,-18.*flick+13.*land)
	move("Silk",0.,0.,-21.*flick+16.*land)
	move("Tip",0.,0.,-20.*wind+13.*flick)

func rush(t):
	# Load against planted heels. Drive the tusks forward with the front stride.
	var run=smoothstep(.40,.667,t)
	var impact=sin(PI*smoothstep(.615,.8,t))
	var settle=smoothstep(.667,1.,t)
	var load_up=smoothstep(.0,.33,t)*(1.-run)
	pose("siege",.28*smoothstep(0.,.4,t)+.22*run+.5*settle)
	move("Head",15.*load_up,31.*load_up,7.*load_up-7.*impact)
	move("Trunk",0.,0.,-29.*load_up-13.*impact)
	move("Snout",0.,0.,-17.*load_up+12.*impact)
	move("Tip",0.,0.,-12.*load_up+16.*impact)
	move("Ear",0.,0.,-13.*load_up+10.*impact)
	move("Castle",0.,0.,-3.*load_up+6.*impact)
	move("Cloth",0.,0.,-23.*load_up+21.*impact)
	move("Tail",0.,0.,8.*load_up-12.*impact)
	for key in ["Hind","FarHind"]:
		var step=sin(PI*smoothstep(.36 if key=="Hind" else .51,.83,t))
		move(key,0.,0.,-16.*step)
		move(key+"Paw",0.,-19.*step,22.*step)

func run():
	var viewport=SubViewport.new()
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var valid=true
	for id in [0,4,9]:
		var data=Poses.COMPANY.get(id,{"cell":Poses.CELL,"folder":"00_山羊盾卫","origin":Poses.GOAT_ORIGIN,"scale":Poses.GOAT_SCALE})
		var folder="res://art/characters/"+data.folder+"/动画/"
		var cell=data.cell
		viewport.size=cell*2
		var source=load(folder+("Goat" if id==0 else "Model")+".tscn").instantiate()
		viewport.add_child(source)
		source.position=data.origin*2
		source.scale=Vector2.ONE*data.scale*2
		player=source.get_node("AnimationPlayer")
		joints.clear()
		for bone in source.find_children("*","Bone2D"):joints[bone.name]=bone
		var rows=4 if id==4 else 6
		var sheet=Image.create(cell.x*6,cell.y*rows,false,Image.FORMAT_RGBA8)
		var bounds=Rect2i()
		for frame in rows*6:
			match id:
				0:shield(frame)
				4:toss(frame/24.)
				9:rush(frame/36.)
			await RenderingServer.frame_post_draw
			var img=viewport.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.fix_alpha_edges()
			img.resize(cell.x,cell.y,Image.INTERPOLATE_BILINEAR)
			var area=img.get_used_rect()
			bounds=area if frame==0 else bounds.merge(area)
			sheet.blit_rect(img,Rect2i(Vector2i.ZERO,cell),Vector2i(frame%6,floori(frame/6.))*cell)
		print(id," ",bounds)
		if not Rect2i(Vector2i.ZERO,cell).grow(-2).encloses(bounds) or not bounds.has_area():
			push_error("Out of bounds: "+data.folder)
			valid=false
		elif sheet.save_png(ProjectSettings.globalize_path(folder+"战技.png"))!=OK:valid=false
		source.free()
	quit(0 if valid else 1)
