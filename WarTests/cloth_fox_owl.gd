extends SceneTree
# Upgrade 01_狐面剑士 scarf (Sprite2D -> subdivided Polygon2D + cloth_wave.gdshader + AnimationPlayer tracks)
# and 02_星羽法师 Cape/Mantle (subdivided Polygon2D + cloth_wave.gdshader with live clock_weight=1.0).
# Run from War: godot --path . --headless --script ../WarTests/cloth_fox_owl.gd
const CLOTH=preload("res://fx/cloth_wave.gdshader")
const TEX_SIZE=Vector2(1536.0,1024.0)

func _initialize():
	call_deferred("run")

func build_grid_mesh(poly_box:Rect2,uv_box:Rect2,cols:int,rows:int,tex:Texture2D,clip_poly:=PackedVector2Array())->Dictionary:
	var pts=PackedVector2Array()
	var uvs=PackedVector2Array()
	var faces=[]
	for j in rows+1:
		for i in cols+1:
			var u=float(i)/cols
			var v=float(j)/rows
			pts.append(poly_box.position+poly_box.size*Vector2(u,v))
			uvs.append(uv_box.position+uv_box.size*Vector2(u,v))
	for j in rows:
		for i in cols:
			var a=j*(cols+1)+i
			var b=a+1
			var c=a+cols+2
			var d=a+cols+1
			if not clip_poly.is_empty():
				var center=(pts[a]+pts[b]+pts[c]+pts[d])*0.25
				var inside=(Geometry2D.is_point_in_polygon(center,clip_poly)
					or Geometry2D.is_point_in_polygon(pts[a],clip_poly)
					or Geometry2D.is_point_in_polygon(pts[b],clip_poly)
					or Geometry2D.is_point_in_polygon(pts[c],clip_poly)
					or Geometry2D.is_point_in_polygon(pts[d],clip_poly))
				if not inside:continue
			faces.append(PackedInt32Array([a,b,c,d]))
	return {"pts":pts,"uvs":uvs,"faces":faces,"tex":tex}

func run():
	# === 01_狐面剑士 ===
	var fox_path="res://art/characters/01_狐面剑士/动画/Fox.tscn"
	var fox=load(fox_path).instantiate()
	var scarf_bone=fox.get_node("Skeleton2D/root/hip/chest/scarf")
	var old_art=scarf_bone.get_node("Art")
	var tex:Texture2D
	var z_idx:=0
	var local_xform:=Transform2D.IDENTITY
	var uv_box:=Rect2(960,75,547,310)
	var poly_box:=Rect2(Vector2(-493,-102)*0.77,Vector2(547,310)*0.77)
	if old_art is Sprite2D:
		tex=old_art.texture
		z_idx=old_art.z_index
		uv_box=old_art.region_rect
		poly_box=Rect2(old_art.offset*old_art.scale,uv_box.size*old_art.scale)
		scarf_bone.remove_child(old_art)
		old_art.free()
	else:
		tex=old_art.texture
		z_idx=old_art.z_index
		scarf_bone.remove_child(old_art)
		old_art.free()
	var mesh=Polygon2D.new()
	mesh.name="Art"
	mesh.z_index=z_idx
	mesh.texture=tex
	var grid=build_grid_mesh(poly_box,uv_box,26,16,tex)
	mesh.polygon=grid.pts
	mesh.uv=grid.uvs
	mesh.polygons=grid.faces
	var mat=ShaderMaterial.new()
	mat.shader=CLOTH
	mat.set_shader_parameter("uv_origin",Vector2(1453.,177.)/TEX_SIZE)
	mat.set_shader_parameter("uv_span",Vector2(485.,245.)/TEX_SIZE)
	mat.set_shader_parameter("pin_axis",Vector2(-0.98,0.18))
	mat.set_shader_parameter("pin_start",0.08)
	mat.set_shader_parameter("pin_end",0.92)
	mat.set_shader_parameter("pin_power",1.28)
	mat.set_shader_parameter("fork_uv_y",232./TEX_SIZE.y)
	mat.set_shader_parameter("fork_skew",0.14)
	mat.set_shader_parameter("fork_spread",0.035)
	mat.set_shader_parameter("fork_phase",1.35)
	mat.set_shader_parameter("flow_amp",18.0)
	mat.set_shader_parameter("flutter_amp",9.0)
	mat.set_shader_parameter("wave_freq",5.8)
	mat.set_shader_parameter("flow_dir",Vector2(-0.98,0.16))
	mat.set_shader_parameter("sheen_strength",0.20)
	mat.set_shader_parameter("shadow_strength",0.15)
	mat.set_shader_parameter("sheen_color",Color(1.0,0.68,0.48,1.0))
	mesh.material=mat
	scarf_bone.add_child(mesh)
	mesh.owner=fox

	var player=fox.get_node("AnimationPlayer")
	var lib=player.get_animation_library("")
	var track_base="Skeleton2D/root/hip/chest/scarf/Art:material:shader_parameter/"
	for clip in lib.get_animation_list():
		var anim:Animation=lib.get_animation(clip)
		for ti in range(anim.get_track_count()-1,-1,-1):
			if str(anim.track_get_path(ti)).begins_with(track_base):
				anim.remove_track(ti)
		var looping=clip in ["idle","walk"]
		var count=24 if looping else 16
		var mult=2.0 if looping else 1.5
		var ct=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(ct,NodePath(track_base+"flow_phase"))
		anim.track_set_interpolation_type(ct,Animation.INTERPOLATION_LINEAR)
		var at=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(at,NodePath(track_base+"flow_amp"))
		anim.track_set_interpolation_type(at,Animation.INTERPOLATION_LINEAR)
		var pt=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(pt,NodePath(track_base+"wind_push"))
		anim.track_set_interpolation_type(pt,Animation.INTERPOLATION_LINEAR)
		for j in count+(0 if looping else 1):
			var u=float(j)/count
			var t=anim.length*u
			anim.track_insert_key(ct,t,TAU*mult*u)
			var gust=sin(PI*u) if clip in ["attack","dash"] else 0.0
			var damp=(1.0-smoothstep(0.18,0.75,u)) if clip=="fall" else 1.0
			var amp=18.0 if clip=="idle" else (28.0 if clip=="walk" else 20.0+18.0*gust)
			var push=10.0 if clip=="idle" else (34.0 if clip=="walk" else 14.0+28.0*gust)
			anim.track_insert_key(at,t,amp*damp+2.5*(1.0-damp))
			anim.track_insert_key(pt,t,push*damp)
	var packed_fox=PackedScene.new()
	assert(packed_fox.pack(fox)==OK)
	assert(ResourceSaver.save(packed_fox,fox_path)==OK)
	fox.free()
	print("Updated Fox scarf cloth mesh & tracks!")

	# === 02_星羽法师 ===
	var owl_path="res://art/characters/02_星羽法师/动画/Owl.tscn"
	var owl=load(owl_path).instantiate()
	var cape_art:Polygon2D=owl.get_node("Skeleton2D/Breast/Cape/Art")
	var cape_g=build_grid_mesh(Rect2(-529.36,-84.24,624.0,483.6),Rect2(5,535,600,465),22,18,cape_art.texture)
	cape_art.polygon=cape_g.pts
	cape_art.uv=cape_g.uvs
	cape_art.polygons=cape_g.faces
	var cm=ShaderMaterial.new()
	cm.shader=CLOTH
	cm.set_shader_parameter("clock_weight",1.0)
	cm.set_shader_parameter("clock_speed",4.6)
	cm.set_shader_parameter("uv_origin",Vector2(500.,570.)/TEX_SIZE)
	cm.set_shader_parameter("uv_span",Vector2(475.,410.)/TEX_SIZE)
	cm.set_shader_parameter("pin_axis",Vector2(-0.68,0.73))
	cm.set_shader_parameter("pin_start",0.12)
	cm.set_shader_parameter("pin_end",0.92)
	cm.set_shader_parameter("flow_amp",18.0)
	cm.set_shader_parameter("flutter_amp",8.5)
	cm.set_shader_parameter("wave_freq",5.2)
	cm.set_shader_parameter("wind_push",10.0)
	cm.set_shader_parameter("flow_dir",Vector2(-0.92,0.39))
	cm.set_shader_parameter("sheen_color",Color(0.84,0.72,1.0,1.0))
	cape_art.material=cm

	var man_art:Polygon2D=owl.get_node("Skeleton2D/Breast/Mantle/Art")
	# Exact bevel mask matching Owl.tscn's original 6-point Mantle polygon so zero hat pixels bleed
	var m_pts=PackedVector2Array()
	var m_uvs=PackedVector2Array()
	var m_faces=[]
	var m_cols=18
	var m_rows=16
	for j in m_rows+1:
		for i in m_cols+1:
			var u=float(i)/m_cols
			var v=float(j)/m_rows
			var uv_y=lerpf(78.,525.,v)
			var min_x=741. if uv_y<=310. else (lerpf(741.,686.,(uv_y-310.)/64.) if uv_y<=374. else 686.)
			var uv_x=lerpf(min_x,1223.,u)
			m_uvs.append(Vector2(uv_x,uv_y))
			m_pts.append(Vector2(uv_x-955.,uv_y-208.))
	for j in m_rows:
		for i in m_cols:
			var a=j*(m_cols+1)+i
			m_faces.append(PackedInt32Array([a,a+1,a+m_cols+2,a+m_cols+1]))
	man_art.polygon=m_pts
	man_art.uv=m_uvs
	man_art.polygons=m_faces
	var mm=ShaderMaterial.new()
	mm.shader=CLOTH
	mm.set_shader_parameter("clock_weight",1.0)
	mm.set_shader_parameter("clock_speed",4.4)
	mm.set_shader_parameter("uv_origin",Vector2(975.,125.)/TEX_SIZE)
	mm.set_shader_parameter("uv_span",Vector2(440.,385.)/TEX_SIZE)
	mm.set_shader_parameter("pin_axis",Vector2(0.0,1.0))
	mm.set_shader_parameter("pin_start",0.48)
	mm.set_shader_parameter("pin_end",0.96)
	mm.set_shader_parameter("flow_amp",8.0)
	mm.set_shader_parameter("flutter_amp",3.8)
	mm.set_shader_parameter("wave_freq",4.8)
	mm.set_shader_parameter("wind_push",3.0)
	mm.set_shader_parameter("flow_dir",Vector2(-0.96,0.28))
	mm.set_shader_parameter("sheen_strength",0.10)
	mm.set_shader_parameter("sheen_color",Color(1.0,0.88,0.52,1.0))
	man_art.material=mm

	var packed_owl=PackedScene.new()
	assert(packed_owl.pack(owl)==OK)
	assert(ResourceSaver.save(packed_owl,owl_path)==OK)
	owl.free()
	print("Updated Owl Cape/Mantle cloth meshes & shaders!")
	quit(0)
