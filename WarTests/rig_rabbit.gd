extends SceneTree
# Rebuild 06_雪兔弓手 (Snow Hare Archer) — hybrid final edition:
# - Clean island-masked meshes (zero bleed, dense subdivision on Cape/Ribbon/Skirt)
# - Heroic open-chest archery pose (elbow raised level-back like 立绘.png, chest
#   brooch clearly visible, quiver tilted -48 deg, crisp follow-through on release)
# - Reusable cloth_wave.gdshader vertex wave + silk sheen on CapeArt, RibbonArt,
#   and SkirtArt, driven directly by AnimationPlayer tracks (frame-exact in live
#   preview, slow-mo, pause, and offline atlas baking!)
# - Subtle upper-arm foreshortening (0.86..1.02) on draw — natural without bulging
# - Crisp vector closed-eye overlays (zero fur smearing)
# - Larger bow (0.84), golden sheen bowstring with forward damped twang,
#   distinct 3-angle tempest volley (level -> sky arc -> low piercing drive),
#   and grounded flat fall collapse inside the 192x176 atlas cell.
#
# Run:
#   godot --path War --headless --script ../WarTests/rig_rabbit.gd
#   godot --path War --headless --script ../WarTests/hare_rig.gd
#   godot --path War --disable-vsync --script ../WarTests/bake.gd -- 6
#   godot --path War --headless --import

const DIR="res://art/characters/06_雪兔弓手/"
const MODEL_PATH=DIR+"动画/Model.tscn"
const PARTS_PATH=DIR+"动画/部件.png"
const CLOTH_SHADER=preload("res://fx/cloth_wave.gdshader")

const STRIDE=414.0
const IDLE_LEN=3.0
const HEIGHT=82.0
const SPEED=122.0
const ATTACK_LEN=0.46
const HURT_LEN=0.32
const FALL_LEN=0.64

# Bow & arrow landmarks in 部件.png (1152x864) pixel space
const TEX_SIZE=Vector2(1152.0,864.0)
const BOW_SCALE=0.84
const BOW_PIVOT=Vector2(1072.0,290.0)
const UPPER_NOCK=Vector2(1027.0,70.0)
const LOWER_NOCK=Vector2(1033.0,478.0)
const ARROW_SHELF=Vector2(1072.0,264.0)
const ARROW_SCALE=1.08
const ARROW_NOCK=Vector2(720.0,114.0)

# Base rest anchors in actor space (0,0 = ground contact midpoint)
const WAIST=Vector2(0.0,-166.0)
const NECK_OFFSET=Vector2(9.0,-130.0)
const LEAD_FOOT_REST=Vector2(74.0,-26.0)
const REAR_FOOT_REST=Vector2(-74.0,-32.0)

var actor:Node2D
var skeleton:Skeleton2D
var texture:Texture2D
var sheet_img:Image
var library:AnimationLibrary
var bones:={}
var rest:={}
var pose:={}
var extra:={}
var feet:={}
var cloth_mats:={}
var bow_shelf_local:Vector2
var rest_chord_local:Vector2

func _initialize():
	call_deferred("build_all")

func build_all():
	texture=load(PARTS_PATH)
	sheet_img=texture.get_image()
	sheet_img.convert(Image.FORMAT_RGBA8)
	actor=Node2D.new()
	actor.name="Ranger"
	skeleton=Skeleton2D.new()
	skeleton.name="Skeleton2D"
	actor.add_child(skeleton)
	skeleton.owner=actor
	library=AnimationLibrary.new()

	bow_shelf_local=(ARROW_SHELF-BOW_PIVOT)*BOW_SCALE
	rest_chord_local=((UPPER_NOCK+LOWER_NOCK)*0.5-BOW_PIVOT)*BOW_SCALE

	assemble_skeleton()
	for clip in ["RESET","idle","walk","attack","special","hurt","fall"]:
		bake_clip(clip)

	var player=AnimationPlayer.new()
	player.name="AnimationPlayer"
	actor.add_child(player)
	player.owner=actor
	player.add_animation_library("",library)
	player.autoplay="idle"

	var packed=PackedScene.new()
	var err=packed.pack(actor)
	if err!=OK:
		push_error("pack failed: "+error_string(err))
		quit(1)
		return
	err=ResourceSaver.save(packed,MODEL_PATH)
	if err!=OK:
		push_error("save failed: "+error_string(err))
		quit(1)
		return
	print("rig_rabbit: saved ",MODEL_PATH," with ",bones.size()," bones, animations=",library.get_animation_list())
	actor.free()
	quit(0)

# Largest connected opaque island mask inside `box` (prevents neighbor bleed).
func island_mask(box:Rect2i)->Dictionary:
	var w=box.size.x
	var h=box.size.y
	var visited=PackedByteArray()
	visited.resize(w*h)
	var labels=PackedInt32Array()
	labels.resize(w*h)
	var best_label=0
	var best_count=0
	var cur=0
	var queue=PackedInt32Array()
	queue.resize(w*h)
	for sy in h:
		for sx in w:
			var idx=sy*w+sx
			if visited[idx] or sheet_img.get_pixel(box.position.x+sx,box.position.y+sy).a<0.06:continue
			cur+=1
			var head=0
			var tail=1
			queue[0]=idx
			visited[idx]=1
			labels[idx]=cur
			while head<tail:
				var p=queue[head]
				head+=1
				var px=p%w
				var py=int(p/w)
				if px>0:
					var n=p-1
					if not visited[n] and sheet_img.get_pixel(box.position.x+px-1,box.position.y+py).a>=0.06:
						visited[n]=1; labels[n]=cur; queue[tail]=n; tail+=1
				if px+1<w:
					var n=p+1
					if not visited[n] and sheet_img.get_pixel(box.position.x+px+1,box.position.y+py).a>=0.06:
						visited[n]=1; labels[n]=cur; queue[tail]=n; tail+=1
				if py>0:
					var n=p-w
					if not visited[n] and sheet_img.get_pixel(box.position.x+px,box.position.y+py-1).a>=0.06:
						visited[n]=1; labels[n]=cur; queue[tail]=n; tail+=1
				if py+1<h:
					var n=p+w
					if not visited[n] and sheet_img.get_pixel(box.position.x+px,box.position.y+py+1).a>=0.06:
						visited[n]=1; labels[n]=cur; queue[tail]=n; tail+=1
			if tail>best_count:
				best_count=tail
				best_label=cur
	return {"box":box,"w":w,"h":h,"labels":labels,"target":best_label}

func quad_has_island(mask:Dictionary,p0:Vector2,p1:Vector2)->bool:
	var box:Rect2i=mask.box
	var x0=clampi(floori(p0.x)-box.position.x-1,0,mask.w-1)
	var x1=clampi(ceili(p1.x)-box.position.x+1,0,mask.w-1)
	var y0=clampi(floori(p0.y)-box.position.y-1,0,mask.h-1)
	var y1=clampi(ceili(p1.y)-box.position.y+1,0,mask.h-1)
	var labels:PackedInt32Array=mask.labels
	var target:int=mask.target
	var w:int=mask.w
	for y in range(y0,y1+1):
		var row=y*w
		for x in range(x0,x1+1):
			if labels[row+x]==target:return true
	return false

func add_bone(key:String,world_pos:Vector2,parent:String="")->Bone2D:
	var b=Bone2D.new()
	b.name=key
	(skeleton if parent=="" else bones[parent]).add_child(b)
	b.owner=actor
	b.position=world_pos-rest.get(parent,Vector2.ZERO)
	b.rest=b.transform
	b.set_autocalculate_length_and_angle(false)
	b.length=36.0
	b.bone_angle=PI*0.5
	bones[key]=b
	rest[key]=world_pos
	return b

func add_marker(key:String,parent:String,offset:Vector2)->Marker2D:
	var m=Marker2D.new()
	m.name=key
	bones[parent].add_child(m)
	m.owner=actor
	m.position=offset
	return m

func make_cloth_material(key:String,cfg:Dictionary)->ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=CLOTH_SHADER
	for p in cfg:
		mat.set_shader_parameter(p,cfg[p])
	cloth_mats[key]=mat
	return mat

func add_part(key:String,box_arr:Array,pivot:Vector2,scale_f:float,world_pos:Vector2,z:int,
		links:Array=[],parent:String="",grid_step:float=20.0,custom_names:Array=[],tint:=Color.WHITE)->Polygon2D:
	add_bone(key,world_pos,parent)
	var names:Array=custom_names.duplicate() if not custom_names.is_empty() else [key]
	for j in links:
		add_bone(j[0],world_pos+(j[1]-pivot)*scale_f,j[4] if j.size()>4 else key)
		if custom_names.is_empty():names.append(j[0])

	var x0:int=box_arr[0]
	var y0:int=box_arr[1]
	var x1:int=box_arr[2]
	var y1:int=box_arr[3]
	var mask=island_mask(Rect2i(x0,y0,x1-x0,y1-y0))
	var cols=maxi(1,ceili(float(x1-x0)/grid_step))
	var rows=maxi(1,ceili(float(y1-y0)/grid_step))

	var grid_idx=PackedInt32Array()
	grid_idx.resize((cols+1)*(rows+1))
	grid_idx.fill(-1)

	var points=PackedVector2Array()
	var uvs=PackedVector2Array()
	var faces:Array=[]
	var masks:Array=[]
	for _n in names:masks.append(PackedFloat32Array())

	var add_vert=func(gi:int,gj:int)->int:
		var slot=gj*(cols+1)+gi
		if grid_idx[slot]>=0:return grid_idx[slot]
		var p=Vector2(lerpf(float(x0),float(x1),float(gi)/cols),lerpf(float(y0),float(y1),float(gj)/rows))
		var idx=points.size()
		grid_idx[slot]=idx
		uvs.append(p)
		points.append(world_pos+(p-pivot)*scale_f)
		if key=="Cape":
			var bend_w=smoothstep(288.0,350.0,p.y)
			var tip_w=smoothstep(388.0,468.0,p.y)
			var right_w=smoothstep(648.0,702.0,p.x+0.16*(p.y-400.0))
			masks[0].append(1.0-bend_w)
			var lw=bend_w*(1.0-right_w)
			var rw=bend_w*right_w
			masks[1].append(lw*(1.0-tip_w))
			masks[2].append(lw*tip_w)
			masks[3].append(rw*(1.0-tip_w))
			masks[4].append(rw*tip_w)
		elif key=="Bow":
			var up_w=1.0-smoothstep(195.0,256.0,p.y)
			var lo_w=smoothstep(326.0,384.0,p.y)
			masks[0].append(up_w)
			masks[1].append(maxf(0.0,1.0-up_w-lo_w))
			masks[2].append(lo_w)
		else:
			var remaining=1.0
			for q in links.size():
				var j=links[q]
				var dist=j[2].dot(p-j[1])
				var w=minf(remaining,smoothstep(-j[3],j[3],dist))
				masks[q].append(remaining-w)
				remaining=w
			masks[-1].append(remaining)
		return idx

	for gj in rows:
		for gi in cols:
			var p0=Vector2(lerpf(float(x0),float(x1),float(gi)/cols),lerpf(float(y0),float(y1),float(gj)/rows))
			var p1=Vector2(lerpf(float(x0),float(x1),float(gi+1)/cols),lerpf(float(y0),float(y1),float(gj+1)/rows))
			if not quad_has_island(mask,p0,p1):continue
			var a=add_vert.call(gi,gj)
			var b=add_vert.call(gi+1,gj)
			var c=add_vert.call(gi+1,gj+1)
			var d=add_vert.call(gi,gj+1)
			faces.append(PackedInt32Array([a,b,c,d]))

	var mesh=Polygon2D.new()
	mesh.name=key+"Art"
	mesh.z_index=z
	mesh.texture=texture
	mesh.polygon=points
	mesh.uv=uvs
	mesh.polygons=faces
	mesh.self_modulate=tint
	actor.add_child(mesh)
	mesh.owner=actor
	mesh.skeleton=mesh.get_path_to(skeleton)
	for i in names.size():
		mesh.add_bone(skeleton.get_path_to(bones[names[i]]),masks[i])
	return mesh

func build_eyelid(node_name:String,center_uv:Vector2,head_pivot:Vector2,head_scale:float,
		cover_pts:Array,lash_pts:Array,lash_width:float)->Node2D:
	var holder=Node2D.new()
	holder.name=node_name
	holder.position=(center_uv-head_pivot)*head_scale
	holder.z_as_relative=false
	holder.z_index=10
	holder.visible=false
	bones["Head"].add_child(holder)
	holder.owner=actor
	var cover=Polygon2D.new()
	cover.name="Cover"
	var cp=PackedVector2Array()
	for v in cover_pts:cp.append((v-center_uv)*head_scale)
	cover.polygon=cp
	cover.color=Color(0.972,0.922,0.918,1.0)
	holder.add_child(cover)
	cover.owner=actor
	var lash=Line2D.new()
	lash.name="Lash"
	var lp=PackedVector2Array()
	for v in lash_pts:lp.append((v-center_uv)*head_scale)
	lash.points=lp
	lash.width=lash_width
	lash.default_color=Color(0.18,0.065,0.11,1.0)
	lash.antialiased=true
	lash.begin_cap_mode=Line2D.LINE_CAP_ROUND
	lash.end_cap_mode=Line2D.LINE_CAP_ROUND
	lash.joint_mode=Line2D.LINE_JOINT_ROUND
	holder.add_child(lash)
	lash.owner=actor
	return holder

func assemble_skeleton():
	# Root hip bone (keeps exact NodePath contract with hare_rig.gd!)
	add_bone("Hip",WAIST)

	# Upper torso (chest brooch fully exposed by raised-back draw elbow!)
	add_part("Body",[36,286,254,478],Vector2(154,462),0.89,WAIST,6,[],"Hip",36.0)

	# Pleated skirt — gentle vertex breeze wave on hem!
	var skirt_mesh=add_part("Skirt",[261,303,513,499],Vector2(395,340),0.77,WAIST+Vector2(2,-12),7,
		[["Hem",Vector2(395,408),Vector2.DOWN,32.0]],"Hip",12.0)
	skirt_mesh.material=make_cloth_material("SkirtArt",{
		"uv_origin":Vector2(395.0,320.0)/TEX_SIZE,
		"uv_span":Vector2(240.0,175.0)/TEX_SIZE,
		"pin_axis":Vector2(0.0,1.0),
		"pin_start":0.30,"pin_end":0.95,"pin_power":1.6,
		"fork_phase":0.0,
		"flow_amp":3.2,"flutter_amp":1.6,"wave_freq":4.6,
		"flow_dir":Vector2(-0.92,0.38),
		"sheen_strength":0.07,"shadow_strength":0.07,
		"sheen_color":Color(0.90,1.0,0.82,1.0)
	})

	# Twin-tail emerald cape — finely subdivided (10px) for silky vertex wave!
	var cape_mesh=add_part("Cape",[529,240,803,528],Vector2(734,268),0.99,WAIST+Vector2(-52,-112),0,
		[
			["Silk",Vector2(662,348),Vector2.DOWN,28.0],
			["Tip",Vector2(585,432),Vector2.DOWN,30.0],
			["Fold",Vector2(746,352),Vector2.DOWN,28.0],
			["Tail",Vector2(756,442),Vector2.DOWN,30.0],
		],"Body",10.0)
	cape_mesh.material=make_cloth_material("CapeArt",{
		"uv_origin":Vector2(734.0,266.0)/TEX_SIZE,
		"uv_span":Vector2(210.0,256.0)/TEX_SIZE,
		"pin_axis":Vector2(-0.42,0.91),
		"pin_start":0.06,"pin_end":0.90,"pin_power":1.28,
		"fork_uv_x":675.0/TEX_SIZE.x,"fork_skew":0.22,"fork_spread":0.025,"fork_phase":1.35,
		"flow_amp":19.0,"flutter_amp":9.0,"wave_freq":5.8,
		"flow_dir":Vector2(-0.96,0.28),
		"sheen_strength":0.20,"shadow_strength":0.16,
		"sheen_color":Color(0.76,1.0,0.68,1.0)
	})

	# Quiver angled heroically at -48 deg (matching 立绘.png!)
	add_part("Quiver",[818,248,997,495],Vector2(904,370),0.77,WAIST+Vector2(-108,-88),1,[],"Body",34.0)

	# Head + clean vector eyelids
	var head_scale=1.00
	var head_pivot=Vector2(148,236)
	var head_pos=WAIST+NECK_OFFSET
	add_part("Head",[28,40,260,260],head_pivot,head_scale,head_pos,9,[],"Body",32.0)

	# Ears anchored cleanly at crown
	add_part("Ear",[268,35,441,244],Vector2(408,214),1.00,head_pos+Vector2(-46,-132),8,
		[["EarTip",Vector2(356,128),Vector2(-0.45,-0.89),42.0]],"Head",18.0)
	add_part("FarEar",[432,35,571,238],Vector2(534,210),0.97,head_pos+Vector2(18,-132),8,
		[["FarTip",Vector2(498,122),Vector2(-0.40,-0.92),42.0]],"Head",18.0,
		[],Color(0.89,0.87,0.95))

	# Teal-gold feather hair ribbon — vertex flutter shader too!
	var rib_mesh=add_part("Ribbon",[614,59,677,232],Vector2(648,108),0.82,head_pos+Vector2(-76,-162),10,
		[["RibbonTip",Vector2(644,162),Vector2.DOWN,28.0]],"Ear",10.0)
	rib_mesh.material=make_cloth_material("RibbonArt",{
		"uv_origin":Vector2(648.0,104.0)/TEX_SIZE,
		"uv_span":Vector2(60.0,126.0)/TEX_SIZE,
		"pin_axis":Vector2(-0.08,0.996),
		"pin_start":0.10,"pin_end":0.92,"pin_power":1.25,
		"fork_phase":0.0,
		"flow_amp":10.5,"flutter_amp":5.0,"wave_freq":5.2,
		"flow_dir":Vector2(-0.98,0.20),
		"sheen_strength":0.16,"shadow_strength":0.10,
		"sheen_color":Color(0.68,1.0,0.95,1.0)
	})

	# Crisp blink overlays (zero fur distortion!)
	build_eyelid("BlinkL",Vector2(144,182),head_pivot,head_scale,
		[Vector2(102,163),Vector2(138,150),Vector2(177,170),Vector2(176,202),Vector2(148,208),Vector2(114,203),Vector2(100,185)],
		[Vector2(104,179),Vector2(128,193),Vector2(154,194),Vector2(175,182)],6.0)
	build_eyelid("BlinkR",Vector2(224,180),head_pivot,head_scale,
		[Vector2(207,168),Vector2(226,155),Vector2(243,167),Vector2(240,198),Vector2(222,203),Vector2(207,194)],
		[Vector2(208,182),Vector2(224,192),Vector2(240,182)],5.2)

	# Legs: dynamic wide 3/4 archer stance matching 立绘.png / GPT energy
	var leg_defs=[
		{"k":"Rear","box":[140,684,256,832],"thigh_piv":Vector2(210,718),"thigh_end":Vector2(179,798),
		 "boot_box":[634,686,738,844],"cuff":Vector2(686,708),"ankle":Vector2(666,788),
		 "hip":WAIST+Vector2(-44,26),"foot":REAR_FOOT_REST,"tz":3,"bz":2,"tint":Color(0.86,0.84,0.93)},
		{"k":"Lead","box":[343,689,481,821],"thigh_piv":Vector2(390,716),"thigh_end":Vector2(444,788),
		 "boot_box":[839,688,970,836],"cuff":Vector2(886,708),"ankle":Vector2(894,788),
		 "hip":WAIST+Vector2(42,26),"foot":LEAD_FOOT_REST,"tz":5,"bz":4,"tint":Color.WHITE},
	]
	for d in leg_defs:
		var k:String=d.k
		var t_scale=0.80
		var b_scale=0.81
		var knee=d.hip+(d.thigh_end-d.thigh_piv)*t_scale
		add_part(k,d.box,d.thigh_piv,t_scale,d.hip,d.tz,[],"Hip",28.0,[],d.tint)
		add_part(k+"Knee",d.boot_box,d.cuff,b_scale,knee,d.bz,
			[[k+"Foot",d.ankle,Vector2.DOWN,14.0]],k,18.0,[],d.tint)
		feet[k]=d.foot

	# Far (bow) arm chain: upper sleeve -> bracer -> gripping fist -> heroic 0.84 bow
	var f_shoulder=WAIST+Vector2(58,-80)
	var f_up_scale=0.88
	var f_elbow=f_shoulder+(Vector2(676,620)-Vector2(624,562))*f_up_scale
	var f_lo_scale=0.84
	var f_grip=f_elbow+(Vector2(886,611)-Vector2(782,612))*f_lo_scale
	add_part("FarArm",[586,537,713,651],Vector2(624,562),f_up_scale,f_shoulder,3,[],"Body",26.0,[],Color(0.88,0.86,0.94))
	add_part("FarElbow",[751,573,912,654],Vector2(782,612),f_lo_scale,f_elbow,4,[],"FarArm",24.0,[],Color(0.90,0.88,0.95))
	add_part("FarHand",[964,572,1038,637],Vector2(1001,605),0.84,f_grip,12,[],"FarElbow",24.0)
	add_part("Bow",[996,24,1117,541],BOW_PIVOT,BOW_SCALE,f_grip,11,
		[
			["Upper",Vector2(1068,224),Vector2.UP,26.0,"Bow"],
			["Lower",Vector2(1066,356),Vector2.DOWN,26.0,"Bow"],
		],"FarHand",14.0,["Upper","Bow","Lower"])

	# Near (drawing) arm chain: mounted high/outer at shoulder so chest gem stays 100% OPEN!
	var n_shoulder=WAIST+Vector2(-78,-62)
	var n_up_scale=0.86
	var n_elbow=n_shoulder+(Vector2(96,620)-Vector2(148,562))*n_up_scale
	var n_lo_scale=0.84
	var n_hand=n_elbow+(Vector2(368,601)-Vector2(248,603))*n_lo_scale
	add_part("Arm",[62,530,186,651],Vector2(148,562),n_up_scale,n_shoulder,14,[],"Body",26.0)
	add_part("Elbow",[214,562,394,645],Vector2(248,603),n_lo_scale,n_elbow,15,
		[["Hand",Vector2(368,601),Vector2.RIGHT,18.0]],"Arm",18.0)

	# Arrow anchored on Hand, dynamically pointing through the bow's arrow shelf
	add_part("Arrow",[714,95,991,134],ARROW_NOCK,ARROW_SCALE,n_hand,13,[],"Hand",24.0)

	# Golden bowstring with crisp warm-white sheen core
	var string=preload("res://art/characters/06_雪兔弓手/动画/bowstring.gd").new()
	string.name="Bowstring"
	string.z_index=12
	string.width=4.0
	string.default_color=Color("ffc84d")
	string.antialiased=true
	string.begin_cap_mode=Line2D.LINE_CAP_ROUND
	string.end_cap_mode=Line2D.LINE_CAP_ROUND
	string.joint_mode=Line2D.LINE_JOINT_ROUND
	actor.add_child(string)
	string.owner=actor
	string.top=add_marker("StringTop","Upper",(UPPER_NOCK-BOW_PIVOT)*BOW_SCALE-bones["Upper"].rest.origin)
	string.bottom=add_marker("StringBottom","Lower",(LOWER_NOCK-BOW_PIVOT)*BOW_SCALE-bones["Lower"].rest.origin)
	string.pull=add_marker("StringPull","Hand",Vector2.ZERO)
	string.free_string=add_marker("Rebound","Arrow",Vector2.ZERO)
	string.arrow=actor.get_node("ArrowArt")

func pulse(t:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t))

func bend(k:String,offset:Vector2,deg:float):
	pose[k]=Transform2D(deg_to_rad(deg),bones[k].rest.origin+offset)

# Tasteful 2-bone IK: keeps rigid scale on legs/bow arm, allows subtle upper-arm
# foreshortening (only when explicitly requested) for open-chest archer draw!
func solve_ik(parent:Transform2D,key:String,joint:String,tip:String,
		start:Vector2,target:Vector2,tip_deg:float,bend_side:float,foreshorten:float=1.0)->Transform2D:
	var u_vec:Vector2=rest[joint]-rest[key]
	var l_vec:Vector2=rest[tip]-rest[joint]
	var a=u_vec.length()*foreshorten
	var b=l_vec.length()
	var delta=target-start
	var raw=delta.length()
	var min_d=maxf(6.0,absf(a-b)+4.0)
	var max_d=a+b-0.6
	var dist=clampf(raw,min_d,max_d)
	var axis=delta.normalized() if raw>0.001 else Vector2.RIGHT
	var end=start+axis*dist
	var along=clampf((dist*dist+a*a-b*b)/(2.0*dist),-a,a)
	var h=sqrt(maxf(0.0,a*a-along*along))
	var mid=start+axis*along+Vector2(-axis.y,axis.x)*h*bend_side
	# Keep subtle uniform scale strictly bounded (never ugly >1.05 bulging!)
	var us=clampf(start.distance_to(mid)/u_vec.length(),0.82,1.03)
	var ls=clampf(mid.distance_to(end)/l_vec.length(),0.95,1.03)
	var first=Transform2D(u_vec.angle_to(mid-start),Vector2.ONE*us,0.0,start)
	var second=Transform2D(l_vec.angle_to(end-mid),Vector2.ONE*ls,0.0,mid)
	var last=Transform2D(deg_to_rad(tip_deg),end)
	pose[key]=parent.affine_inverse()*first
	pose[joint]=first.affine_inverse()*second
	pose[tip]=second.affine_inverse()*last
	return last

func evaluate_pose(clip:String,t:float):
	var idle=clip=="idle"
	var run=clip=="walk"
	var atk=clip=="attack"
	var volley=clip=="special"
	var hurt=clip=="hurt"
	var fall=clip=="fall"
	var p=TAU*t

	# === IDLE ===
	var breath=sin(p*2.0) if idle else 0.0
	var sway=sin(p-0.65) if idle else 0.0
	var perk=pulse(t,0.28,0.36,0.52,0.72) if idle else 0.0
	var ear_flick=(pulse(t,0.24,0.29,0.30,0.38)-0.55*pulse(t,0.35,0.40,0.41,0.48)) if idle else 0.0
	var look_alert=pulse(t,0.34,0.44,0.54,0.70) if idle else 0.0
	var blink_on=(idle and t>=0.745 and t<=0.800)

	# === WALK ===
	var w_land=pulse(t,0.0,0.12,0.16,0.30) if run else 0.0
	var w_push=pulse(t,0.20,0.34,0.37,0.52) if run else 0.0
	var air_u=clampf((t-0.36)/0.58,0.0,1.0) if run else 0.0
	var w_leap=4.0*air_u*(1.0-air_u) if run else 0.0
	var w_wave=sin(p-0.55) if run else 0.0

	# === ATTACK & SPECIAL ===
	var brace=0.0
	var aim=0.0
	var pull=0.0
	var recoil=0.0
	var twang=0.0
	var loose=false
	var bow_pitch_deg=0.0
	var torso_pitch_add=0.0
	var hip_dx_add=0.0
	var hip_dy_add=0.0
	var gust_burst=0.0

	if atk:
		var a_rel=0.485
		brace=pulse(t,0.0,0.14,0.18,0.32)
		aim=pulse(t,0.04,0.24,0.74,0.98)
		pull=smoothstep(0.08,0.35,t) if t<a_rel else 0.0
		recoil=pulse(t,a_rel,a_rel+0.025,a_rel+0.075,0.88)
		loose=(t>=a_rel and t<0.84)
		if loose:
			var dt_rel=t-a_rel
			twang=48.0*exp(-13.0*dt_rel)*cos(dt_rel*TAU*13.0)
			gust_burst=exp(-6.0*dt_rel)
		bow_pitch_deg=-5.0*aim-5.0*recoil+4.0*brace
		torso_pitch_add=8.0*brace-10.0*aim-6.0*recoil
		hip_dx_add=10.0*brace-12.0*pull-16.0*recoil
		hip_dy_add=18.0*brace-6.0*aim+8.0*recoil

	if volley:
		brace=pulse(t,0.0,0.14,0.20,0.34)
		aim=pulse(t,0.04,0.18,0.95,1.0)
		var s1_rel=0.482
		var s2_rel=0.712
		var s3_rel=0.942
		if t<s1_rel:
			pull=smoothstep(0.06,0.36,t)
			bow_pitch_deg=3.0*aim
			torso_pitch_add=11.0*aim
			hip_dx_add=-10.0*pull
			hip_dy_add=26.0*aim
		elif t<0.595:
			loose=true
			var d1=t-s1_rel
			recoil=exp(-13.0*d1)
			gust_burst=exp(-5.0*d1)
			twang=48.0*exp(-18.0*d1)*cos(d1*TAU*18.0)
			bow_pitch_deg=3.0-14.0*smoothstep(0.02,0.095,d1)
			torso_pitch_add=9.0-9.0*recoil
			hip_dx_add=-18.0*recoil
			hip_dy_add=24.0+8.0*recoil
		elif t<s2_rel:
			var u2=(t-0.595)/(s2_rel-0.595)
			pull=smoothstep(0.0,0.72,u2)
			bow_pitch_deg=lerpf(-11.0,-29.0,smoothstep(0.0,0.65,u2))
			torso_pitch_add=lerpf(0.0,-15.0,smoothstep(0.0,0.70,u2))
			hip_dx_add=-12.0*pull
			hip_dy_add=lerpf(24.0,6.0,smoothstep(0.0,0.65,u2))
		elif t<0.825:
			loose=true
			var d2=t-s2_rel
			recoil=exp(-13.0*d2)
			gust_burst=exp(-5.0*d2)
			twang=48.0*exp(-18.0*d2)*cos(d2*TAU*18.0)
			bow_pitch_deg=-29.0+18.0*smoothstep(0.02,0.095,d2)
			torso_pitch_add=-15.0-7.0*recoil
			hip_dx_add=-16.0*recoil
			hip_dy_add=10.0+10.0*recoil
		elif t<s3_rel:
			var u3=(t-0.825)/(s3_rel-0.825)
			pull=smoothstep(0.0,0.72,u3)
			bow_pitch_deg=lerpf(-11.0,17.0,smoothstep(0.0,0.68,u3))
			torso_pitch_add=lerpf(-4.0,18.0,smoothstep(0.0,0.70,u3))
			hip_dx_add=14.0*smoothstep(0.0,0.70,u3)-10.0*pull
			hip_dy_add=lerpf(18.0,38.0,smoothstep(0.0,0.68,u3))
		else:
			loose=true
			var d3=t-s3_rel
			recoil=exp(-13.0*d3)
			gust_burst=exp(-5.0*d3)
			twang=48.0*exp(-18.0*d3)*cos(d3*TAU*18.0)
			bow_pitch_deg=17.0-4.0*recoil
			torso_pitch_add=18.0-8.0*recoil
			hip_dx_add=10.0-16.0*recoil
			hip_dy_add=36.0+6.0*recoil

	# === HURT ===
	var h_hit=pulse(t,0.0,0.16,0.28,1.0) if hurt else 0.0
	if hurt and t>=0.04 and t<=0.54:blink_on=true

	# === FALL ===
	var f_hit=pulse(t,0.0,0.13,0.18,0.40) if fall else 0.0
	var f_drop=smoothstep(0.16,0.68,t) if fall else 0.0
	var f_bounce=sin(PI*smoothstep(0.68,0.88,t)) if fall else 0.0
	if fall and t>=0.05:blink_on=true

	extra["Skeleton2D/Hip/Body/Head/BlinkL:visible"]=blink_on
	extra["Skeleton2D/Hip/Body/Head/BlinkR:visible"]=blink_on

	# === CLOTH SHADER PARAMETERS (live preview + slow-mo + pause + bake.gd!) ===
	# Seamless 2π-periodic phase for looping clips!
	var cape_phase=TAU*2.0*t if idle else (TAU*2.0*t if run else TAU*1.6*t)
	if volley:cape_phase=TAU*2.4*t
	elif hurt:cape_phase=TAU*1.2*t
	elif fall:cape_phase=TAU*1.0*t

	var cape_amp=18.0+6.0*perk
	var cape_flutter=8.5
	var cape_push=8.0+10.0*sin(p)
	var cape_lift=4.0+6.0*breath
	if run:
		cape_amp=25.0+9.0*w_leap
		cape_flutter=12.5+4.0*w_leap
		cape_push=34.0+16.0*w_leap
		cape_lift=6.0+6.0*w_leap
	elif atk:
		cape_amp=16.0+18.0*gust_burst
		cape_flutter=8.0+10.0*gust_burst
		cape_push=8.0+26.0*gust_burst-10.0*brace
		cape_lift=6.0+12.0*gust_burst
	elif volley:
		cape_amp=22.0+20.0*gust_burst
		cape_flutter=11.0+11.0*gust_burst
		cape_push=22.0+26.0*gust_burst
		cape_lift=12.0+14.0*gust_burst
	elif hurt:
		cape_amp=22.0*h_hit+12.0
		cape_flutter=11.0
		cape_push=-22.0*h_hit+6.0
		cape_lift=18.0*h_hit
	elif fall:
		cape_amp=lerpf(22.0,3.2,f_drop)
		cape_flutter=lerpf(10.0,1.4,f_drop)
		cape_push=lerpf(10.0,4.0,f_drop)
		cape_lift=lerpf(14.0,0.0,f_drop)

	extra["CapeArt:material:shader_parameter/flow_phase"]=cape_phase
	extra["CapeArt:material:shader_parameter/flow_amp"]=cape_amp
	extra["CapeArt:material:shader_parameter/flutter_amp"]=cape_flutter
	extra["CapeArt:material:shader_parameter/wind_push"]=cape_push
	extra["CapeArt:material:shader_parameter/wind_lift"]=cape_lift

	var rib_phase=cape_phase-0.55
	var rib_amp=10.0 if idle else (17.0 if run else (12.0+9.0*gust_burst if (atk or volley) else (15.0 if hurt else lerpf(12.0,2.5,f_drop))))
	extra["RibbonArt:material:shader_parameter/flow_phase"]=rib_phase
	extra["RibbonArt:material:shader_parameter/flow_amp"]=rib_amp
	extra["RibbonArt:material:shader_parameter/wind_push"]=cape_push*0.45

	extra["SkirtArt:material:shader_parameter/flow_phase"]=cape_phase-0.4
	extra["SkirtArt:material:shader_parameter/flow_amp"]=3.0+4.5*w_leap+2.5*gust_burst
	extra["SkirtArt:material:shader_parameter/wind_push"]=cape_push*0.18

	# === PELVIS & TORSO ===
	var body_lean=(
		2.0*sway - 4.0*perk
		+ (19.0+6.0*w_push-8.0*w_leap if run else 0.0)
		+ torso_pitch_add
		- 19.0*h_hit
		- 14.0*f_hit
	)
	var pelvis_dx=(
		4.0*sway + 6.0*look_alert
		+ (10.0*w_wave if run else 0.0)
		+ hip_dx_add
		- 48.0*h_hit
		- 34.0*f_hit
	)
	var pelvis_dy=(
		8.0*breath - 8.0*perk
		+ (34.0*w_land - 90.0*w_leap + 10.0*w_push if run else 0.0)
		+ hip_dy_add
		+ 18.0*h_hit
		- 12.0*f_hit + 34.0*f_drop - 10.0*f_bounce
	)

	var hip_angle=deg_to_rad(body_lean*0.32)
	var hip_origin=WAIST+Vector2(pelvis_dx,pelvis_dy)
	pose["Hip"]=Transform2D(hip_angle,hip_origin)
	var torso_world=Transform2D(deg_to_rad(body_lean),hip_origin)
	pose["Body"]=pose["Hip"].affine_inverse()*torso_world
	var attach=func(k:String)->Vector2:return torso_world*(rest[k]-WAIST)

	# Skirt flares naturally
	bend("Skirt",Vector2.ZERO,3.0*sway+(12.0*w_wave-8.0*w_leap if run else 0.0)-10.0*h_hit+14.0*f_drop)
	bend("Hem",Vector2.ZERO,10.0*sway+(22.0*w_leap-12.0*w_push if run else 0.0)-10.0*recoil+14.0*h_hit+16.0*f_drop)

	# Head tracks horizon / volley angle
	var head_deg=(
		2.0*breath - 6.0*perk + 4.5*look_alert
		+ (5.0*w_land - 8.0*w_leap if run else 0.0)
		+ (bow_pitch_deg*0.40 if (atk or volley) else 0.0)
		- 15.0*h_hit - 10.0*f_hit + 18.0*f_drop
	)
	var head_world=Transform2D(deg_to_rad(head_deg),attach.call("Head")+Vector2(4.0*look_alert,3.0*breath))
	pose["Head"]=torso_world.affine_inverse()*head_world

	# Sleek ears angled dynamically backward
	var ear_base=(
		-12.0 + 5.0*sway + 26.0*ear_flick + 15.0*perk
		+ (-32.0-12.0*w_leap+14.0*w_land if run else 0.0)
		- 10.0*aim + 14.0*recoil
		- 26.0*h_hit - 22.0*f_drop
	)
	bend("Ear",Vector2.ZERO,ear_base)
	bend("FarEar",Vector2.ZERO,12.0+ear_base*0.76+16.0*look_alert-6.0*ear_flick)
	bend("EarTip",Vector2.ZERO,-10.0*ear_flick+6.0*breath+(-16.0*w_leap+10.0*w_land if run else 0.0)-14.0*recoil-18.0*h_hit-14.0*f_drop)
	bend("FarTip",Vector2.ZERO,7.0*sway+8.0*ear_flick+(-12.0*w_leap+8.0*w_land if run else 0.0)+10.0*recoil-12.0*f_drop)

	# Ribbon sweeps cheerfully behind ear
	bend("Ribbon",Vector2.ZERO,34.0+12.0*sway+(36.0+14.0*w_leap if run else 0.0)-18.0*ear_flick+18.0*gust_burst+22.0*h_hit+18.0*f_drop)
	bend("RibbonTip",Vector2.ZERO,14.0*sin(cape_phase-0.9)+(20.0*w_wave if run else 0.0)-14.0*recoil+18.0*h_hit)

	# Twin-tail cape macro swing (paired with cloth_wave.gdshader micro billowing!)
	var cp_phase=cape_phase
	var cape_deg=(
		18.0 + 9.0*sin(cp_phase) + 9.0*perk
		+ (28.0+12.0*w_leap-8.0*w_land if run else 0.0)
		+ 24.0*gust_burst - 6.0*brace
		- 22.0*h_hit + 58.0*f_drop
	)
	bend("Cape",Vector2.ZERO,cape_deg-body_lean*0.52)
	# Phased out-of-sync tail ripple between outer left fork (Silk/Tip) & inner right fork (Fold/Tail)!
	bend("Silk",Vector2.ZERO,11.0*sin(cp_phase-0.8)+(16.0*w_leap-6.0*w_land if run else 0.0)+14.0*gust_burst-12.0*h_hit)
	bend("Tip",Vector2.ZERO,14.0*sin(cp_phase-1.7)+(-14.0*w_wave if run else 0.0)-12.0*recoil+16.0*h_hit)
	bend("Fold",Vector2.ZERO,10.0*sin(cp_phase-0.3)+(13.0*w_leap if run else 0.0)+14.0*gust_burst)
	bend("Tail",Vector2.ZERO,13.0*sin(cp_phase-1.25)+(-16.0*w_wave if run else 0.0)-10.0*recoil)

	# Quiver angled heroically at -48 deg (matching 立绘.png & GPT silhouette!)
	bend("Quiver",Vector2.ZERO,-48.0-body_lean*0.35+(10.0*w_leap-6.0*w_land if run else 0.0)+9.0*recoil-10.0*h_hit)

	# === LEGS ===
	for k in ["Rear","Lead"]:
		var lead=(k=="Lead")
		var h_pos=pose["Hip"]*bones[k].rest.origin
		var foot=feet[k]
		var toe=0.0
		if run:
			var contact_end=0.30
			var u=fposmod(t-(0.0 if lead else 0.075),1.0)
			if u<contact_end:
				var c=u/contact_end
				foot.x=(118.0 if lead else 22.0)-STRIDE*contact_end*c
				foot.y=-24.0 if lead else -28.0
				toe=lerpf(-12.0,28.0,c)
			else:
				var sw=(u-contact_end)/(1.0-contact_end)
				var arc=sin(PI*sw)
				var start_x=(118.0 if lead else 22.0)-STRIDE*contact_end
				var end_x=118.0 if lead else 22.0
				if lead:
					foot.x=lerpf(start_x,end_x,smoothstep(0.04,0.88,sw))+60.0*arc
					foot.y=-24.0-118.0*arc
					toe=lerpf(30.0,-24.0,sw)
				else:
					foot.x=lerpf(start_x,end_x,smoothstep(0.22,0.96,sw))-94.0*arc
					foot.y=-28.0-72.0*arc
					toe=lerpf(48.0,-14.0,sw)
		elif fall:
			foot.x+=(24.0 if lead else -26.0)*f_drop
			foot.y=(-24.0 if lead else -28.0)
			toe=(20.0 if lead else 26.0)*f_drop
		else:
			var stance_shift=(18.0 if lead else -14.0)*(aim+brace)
			foot.x+=stance_shift+(-18.0 if lead else -8.0)*h_hit
			foot.y-=(12.0 if lead else 0.0)*h_hit
			toe=(-6.0 if lead else 8.0)*h_hit
			if volley and bow_pitch_deg<-15.0 and lead:
				foot.y-=14.0*smoothstep(-15.0,-28.0,bow_pitch_deg)
				toe=18.0

		h_pos.x+=clampf((foot.x-h_pos.x)*0.22,-32.0,32.0)
		solve_ik(pose["Hip"],k,k+"Knee",k+"Foot",h_pos,foot,toe,-1.0,1.0)

	# === BOW ARM, BOW & HEROIC OPEN-CHEST ARROW DRAW ===
	var bow_angle_deg=(
		4.0 + 2.2*sway - 3.0*perk
		+ (8.0*w_leap-4.0*w_land if run else 0.0)
		+ bow_pitch_deg
		- 18.0*h_hit + 36.0*f_drop
	)
	var bow_rad=deg_to_rad(bow_angle_deg)
	# Keep bow held cleanly forward & open at lower-jaw / upper-chest height!
	var bow_reach=Vector2(182.0,-10.0).rotated(bow_rad*0.72)
	if idle:bow_reach+=Vector2(0.0,6.0*breath-5.0*perk)
	elif run:bow_reach+=Vector2(10.0,-6.0*w_leap+10.0*w_land)
	elif atk or volley:bow_reach+=Vector2(16.0*aim-8.0*recoil,lerpf(-8.0,-18.0,clampf(-bow_pitch_deg/28.0,0.0,1.0))*aim)
	elif hurt:bow_reach+=Vector2(-36.0*h_hit,24.0*h_hit)
	elif fall:bow_reach+=Vector2(-12.0*f_drop,28.0*f_drop)

	var far_shoulder=attach.call("FarArm")
	var grip_target=far_shoulder+bow_reach
	var far_hold=solve_ik(torso_world,"FarArm","FarElbow","FarHand",
		far_shoulder,grip_target,bow_angle_deg*0.35,1.0,1.0)
	pose["Bow"]=far_hold.affine_inverse()*Transform2D(bow_rad,far_hold.origin)

	# Unmistakable bow limb flex!
	var flex_deg=15.0*pull-4.0*recoil+0.08*twang
	bend("Upper",Vector2.ZERO,-flex_deg)
	bend("Lower",Vector2.ZERO,flex_deg)

	# Arrow shelf and rest chord midpoint in actor space
	var bow_world=Transform2D(bow_rad,far_hold.origin)
	var shelf_world=bow_world*bow_shelf_local
	var chord_world=bow_world*(rest_chord_local+Vector2(twang,0.0))

	# Pull cleanly back at CHIN height with elbow raised horizontally back (-1.0)
	# -> keeps chest brooch 100% OPEN, eyes 100% CLEAR, and snaps arm BACK on release!
	var pull_dist=132.0+4.0*sway
	if run:pull_dist=118.0+12.0*w_leap
	elif atk or volley:pull_dist=120.0+106.0*pull
	elif hurt:pull_dist=96.0
	elif fall:pull_dist=78.0

	var aim_dir=Vector2.from_angle(bow_rad)
	var nock_world=shelf_world-aim_dir*pull_dist
	if loose:
		# Classic heroic archery follow-through: drawing hand kicks cleanly BACK past cheek!
		nock_world=shelf_world-aim_dir*(246.0+18.0*recoil)

	var near_shoulder=attach.call("Arm")+Vector2(-6.0*pull-8.0*recoil,-4.0*aim)
	# Subtle upper-arm foreshortening (0.86..1.0) only when pulled back past the shoulder!
	var foreshort=1.0-0.14*clampf(pull+recoil,0.0,1.0)
	var hand_world=solve_ik(torso_world,"Arm","Elbow","Hand",
		near_shoulder,nock_world,bow_angle_deg*0.75-8.0*recoil,-1.0,foreshort)

	# Arrow points cleanly from drawing hand straight through the bow's arrow shelf
	var arrow_visible=(not loose and not fall) or (fall and t<0.145)
	extra["ArrowArt:visible"]=arrow_visible
	if arrow_visible:
		var exact_dir=shelf_world-hand_world.origin
		var arr_angle=exact_dir.angle() if exact_dir.length()>10.0 else bow_rad
		pose["Arrow"]=hand_world.affine_inverse()*Transform2D(arr_angle,hand_world.origin)
	else:
		# Snap invisible Arrow bone (= Rebound marker!) straight onto bow's rest chord + forward twang
		pose["Arrow"]=hand_world.affine_inverse()*Transform2D(bow_rad,chord_world)

	# Grounded final collapse: rotates backward gently so body & cape lie flat ON y=0
	if fall and f_drop>0.0:
		var roll_ang=-1.30*f_drop+0.07*f_bounce
		var pivot_floor=Vector2(18.0,-24.0)
		var floor_shift=Vector2(20.0*f_drop,-70.0*f_drop-10.0*f_bounce)
		var around=Transform2D(0.0,pivot_floor+floor_shift)*Transform2D(roll_ang,Vector2.ZERO)*Transform2D(0.0,-pivot_floor)
		pose["Hip"]=around*pose["Hip"]
		bend("Cape",Vector2.ZERO,108.0*f_drop)
		bend("Silk",Vector2.ZERO,16.0*f_drop)
		bend("Fold",Vector2.ZERO,18.0*f_drop)
		bend("Ear",Vector2.ZERO,-48.0*f_drop)
		bend("FarEar",Vector2.ZERO,-40.0*f_drop)

func bake_clip(clip:String):
	var anim=Animation.new()
	anim.resource_name=clip
	var walk_len=STRIDE*HEIGHT/600.0/SPEED
	anim.length={
		"idle":IDLE_LEN,"walk":walk_len,"attack":ATTACK_LEN,"special":ATTACK_LEN,
		"hurt":HURT_LEN,"fall":FALL_LEN,"RESET":0.001
	}[clip]
	var looping=clip in ["idle","walk"]
	anim.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var count={"idle":60,"walk":32,"attack":92,"special":92,"hurt":24,"fall":32,"RESET":1}[clip]

	var frames=[]
	var extras=[]
	for j in range(count+(0 if looping else 1)):
		pose={}
		extra={}
		for k in bones:pose[k]=bones[k].rest
		evaluate_pose(clip,float(j)/count)
		frames.append(pose)
		extras.append(extra)

	for k in bones:
		var bone_path="Skeleton2D/"+str(skeleton.get_path_to(bones[k]))
		var is_snap=(k=="Arrow")
		var props=["position","rotation","scale"] if k in ["Arm","Elbow","Hand"] else ["position","rotation"]
		for prop in props:
			var vals=[]
			for f in frames:
				var xf:Transform2D=f[k]
				vals.append(xf.origin if prop=="position" else (xf.get_scale() if prop=="scale" else xf.get_rotation()))
			var unchanged=true
			for v in vals:
				if prop=="position" or prop=="scale":
					if v.distance_to(vals[0])>0.002: unchanged=false; break
				else:
					if absf(wrapf(v-vals[0],-PI,PI))>0.0005: unchanged=false; break
			var track=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath(bone_path+":"+prop))
			if is_snap:
				anim.track_set_interpolation_type(track,Animation.INTERPOLATION_NEAREST)
				anim.value_track_set_update_mode(track,Animation.UPDATE_DISCRETE)
			else:
				anim.track_set_interpolation_type(track,
					Animation.INTERPOLATION_CUBIC_ANGLE if prop=="rotation" else Animation.INTERPOLATION_CUBIC)
			var n=1 if unchanged else vals.size()
			for j in n:
				anim.track_insert_key(track,anim.length*j/count,vals[j])

	for key in extras[0]:
		var track=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track,NodePath(key))
		var is_vis=key.ends_with(":visible")
		if is_vis:
			anim.track_set_interpolation_type(track,Animation.INTERPOLATION_NEAREST)
			anim.value_track_set_update_mode(track,Animation.UPDATE_DISCRETE)
		else:
			anim.track_set_interpolation_type(track,Animation.INTERPOLATION_LINEAR)
		for j in extras.size():
			if j>0 and is_vis and extras[j][key]==extras[j-1][key]:continue
			anim.track_insert_key(track,anim.length*j/count,extras[j][key])

	library.add_animation(clip,anim)
