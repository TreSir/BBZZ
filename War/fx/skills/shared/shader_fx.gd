extends RefCounted
# Shared RenderingServer 2.5D quad/beam batcher for shader-driven skill VFX.
# Mirrors wind_feather.gd's architecture: progress `u` rides inside COLOR.a,
# tint/variant rides inside COLOR.rgb, and layer_mode separates back/ground/front
# passes so effects wrap cleanly around characters in depth with zero uniform
# contention across pooled instances. Safe for pause, slow-mo, 2x, and scrubbing.

const SHADERS = {
	"mammoth": preload("res://fx/skills/mammoth.gdshader"),
	"porcupine": preload("res://fx/skills/porcupine.gdshader"),
	"ice_rush": preload("res://fx/skills/yeti/ice_rush.gdshader"),
	"ice_chips": preload("res://fx/skills/yeti/ice_chips.gdshader"),
	"ice_lens": preload("res://fx/skills/yeti/ice_lens.gdshader"),
	"yeti_matter": preload("res://fx/skills/yeti/yeti_matter.gdshader"),
	"yeti_pressure": preload("res://fx/skills/yeti/yeti_pressure.gdshader"),
	"slash": preload("res://fx/skills/shared/slash_arc.gdshader"),
	"quake": preload("res://fx/skills/shared/quake_ground.gdshader"),
	"spire": preload("res://fx/skills/shared/element_spire.gdshader"),
	"lance": preload("res://fx/skills/shared/pierce_lance.gdshader"),
	"beam": preload("res://fx/skills/shared/beam_arc.gdshader"),
	"burst": preload("res://fx/skills/shared/burst_bloom.gdshader"),
}

var back_parent: RID
var front_parent: RID
var mats: Dictionary = {}
var back_items: Dictionary = {}
var front_items: Dictionary = {}
var quad_idx := PackedInt32Array([0, 1, 2, 2, 1, 3])
var ribbon_idx_cache: Dictionary = {}

func clear():
	clear_back()
	clear_front()

func clear_back():
	for item in back_items.values():
		if item.is_valid():
			RenderingServer.canvas_item_clear(item)

func clear_front():
	for item in front_items.values():
		if item.is_valid():
			RenderingServer.canvas_item_clear(item)

func release():
	for item in back_items.values():
		if item.is_valid():
			RenderingServer.free_rid(item)
	for item in front_items.values():
		if item.is_valid():
			RenderingServer.free_rid(item)
	back_items.clear()
	front_items.clear()
	back_parent = RID()
	front_parent = RID()

func _ensure_parent(parent_ci: RID, front: bool):
	if front:
		if parent_ci == front_parent:
			return
		front_parent = parent_ci
		for item in front_items.values():
			if item.is_valid():
				RenderingServer.canvas_item_set_parent(item, front_parent)
	else:
		if parent_ci == back_parent:
			return
		back_parent = parent_ci
		for item in back_items.values():
			if item.is_valid():
				RenderingServer.canvas_item_set_parent(item, back_parent)

func _material(shader_key: String, style: int, layer_mode: float) -> ShaderMaterial:
	var key := "%s_%d_%.1f" % [shader_key, style, layer_mode]
	if mats.has(key):
		return mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADERS[shader_key]
	if shader_key not in ["ice_lens","ice_chips"]:
		mat.set_shader_parameter("style", float(style))
	if shader_key in ["ice_rush","ice_lens"]:
		mat.set_shader_parameter("flow", preload("res://fx/skills/yeti/ice_flow.tres"))
	if shader_key in ["ice_rush","ice_chips","mammoth"]:
		mat.set_shader_parameter("density", preload("res://fx/skills/yeti/ice_density.tres"))
	if shader_key in ["ice_rush","ice_chips"]:
		mat.set_shader_parameter("layer_mode", layer_mode)
	if shader_key in ["mammoth", "yeti_matter", "yeti_pressure"]:
		mat.set_shader_parameter("atlas", preload("res://fx/skills/yeti/yeti_elements.jpg"))
	if shader_key=="yeti_matter":
		mat.set_shader_parameter("sweep", preload("res://fx/skills/yeti/yeti_sweep.png"))
	if shader_key in ["yeti_pressure", "slash", "spire", "lance", "burst"]:
		mat.set_shader_parameter("layer_mode", layer_mode)
	mats[key] = mat
	return mat

# Obtain (or lazily allocate) a pooled RenderingServer canvas item parented to `c`.
func item_for(c: CanvasItem, front: bool, shader_key: String, style: int, layer_mode: float, z: int = 0) -> RID:
	var parent_ci := c.get_canvas_item()
	_ensure_parent(parent_ci, front)
	var key := "%s_%d_%.1f_%d" % [shader_key, style, layer_mode, z]
	var bucket: Dictionary = front_items if front else back_items
	if bucket.has(key):
		return bucket[key]
	var ci := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_z_index(ci, z)
	RenderingServer.canvas_item_set_material(ci, _material(shader_key, style, layer_mode).get_rid())
	RenderingServer.canvas_item_set_parent(ci, parent_ci)
	bucket[key] = ci
	return ci

# Add a centered UV[-1..1] quad oriented by `angle` and optional facing/flip.
func quad(target: RID, center: Vector2, half_w: float, half_h: float, col: Color, u: float,
		angle: float = 0.0, flip_x: float = 1.0, flip_y: float = 1.0):
	if half_w < 0.25 or half_h < 0.25:
		return
	var rx := Vector2.from_angle(angle) * half_w
	var ry := Vector2.from_angle(angle + PI * 0.5) * half_h
	var pts := PackedVector2Array([
		center - rx - ry,
		center + rx - ry,
		center - rx + ry,
		center + rx + ry,
	])
	var uvs := PackedVector2Array([
		Vector2(-flip_x, -flip_y),
		Vector2(flip_x, -flip_y),
		Vector2(-flip_x, flip_y),
		Vector2(flip_x, flip_y),
	])
	var vcol := Color(col.r, col.g, col.b, clampf(u, 0.001, 0.999))
	RenderingServer.canvas_item_add_triangle_array(
		target, quad_idx, pts, PackedColorArray([vcol, vcol, vcol, vcol]), uvs
	)

# Add an oriented beam quad spanning p0 (UV.x = 0) -> p1 (UV.x = 1), UV.y in [-1..1].
func beam(target: RID, p0: Vector2, p1: Vector2, half_w: float, col: Color, u: float, flip_y: float = 1.0):
	var span := p1 - p0
	if span.length_squared() < 1.0 or half_w < 0.25:
		return
	var n := span.normalized().orthogonal() * half_w
	var pts := PackedVector2Array([p0 - n, p0 + n, p1 - n, p1 + n])
	var uvs := PackedVector2Array([
		Vector2(0.0, -flip_y),
		Vector2(0.0, flip_y),
		Vector2(1.0, -flip_y),
		Vector2(1.0, flip_y),
	])
	var vcol := Color(col.r, col.g, col.b, clampf(u, 0.001, 0.999))
	RenderingServer.canvas_item_add_triangle_array(
		target, quad_idx, pts, PackedColorArray([vcol, vcol, vcol, vcol]), uvs
	)

# Add a smooth curved shader ribbon sampled along `spine` (UV.x 0->1, UV.y -1..1).
func ribbon(target: RID, spine: PackedVector2Array, half_width: float, col: Color, u: float, taper_pow: float = 0.7):
	var count := spine.size()
	if count < 2 or half_width < 0.25:
		return
	var segs := count - 1
	var indices: PackedInt32Array
	if ribbon_idx_cache.has(segs):
		indices = ribbon_idx_cache[segs]
	else:
		indices = PackedInt32Array()
		for i in segs:
			var j := i * 2
			indices.append_array(PackedInt32Array([j, j + 1, j + 2, j + 2, j + 1, j + 3]))
		ribbon_idx_cache[segs] = indices
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	pts.resize(count * 2)
	uvs.resize(count * 2)
	colors.resize(count * 2)
	var vcol := Color(col.r, col.g, col.b, clampf(u, 0.001, 0.999))
	for i in count:
		var t := float(i) / float(segs)
		var dir: Vector2
		if i == 0:
			dir = spine[1] - spine[0]
		elif i == segs:
			dir = spine[segs] - spine[segs - 1]
		else:
			dir = spine[i + 1] - spine[i - 1]
		var n := dir.normalized().orthogonal() if dir.length_squared() > 0.0001 else Vector2.UP
		var w := half_width * maxf(0.18, pow(t, taper_pow))
		pts[2 * i] = spine[i] - n * w
		pts[2 * i + 1] = spine[i] + n * w
		uvs[2 * i] = Vector2(t, -1.0)
		uvs[2 * i + 1] = Vector2(t, 1.0)
		colors[2 * i] = vcol
		colors[2 * i + 1] = vcol
	RenderingServer.canvas_item_add_triangle_array(target, indices, pts, colors, uvs)

# Convenience: draw a single crisp oriented glow/spark burst directly.
func spark(c: CanvasItem, front: bool, center: Vector2, radius: float, col: Color, u: float,
		angle: float = 0.0, sx: float = 1.0, sy: float = 1.0, z: int = 2):
	var ci := item_for(c, front, "burst", 0, 1.0 if front else -1.0, z)
	quad(ci, center, radius * sx, radius * sy, col, u, angle)

# Convenience: draw a single 2.5D faceted shard/petal quad.
func shard(c: CanvasItem, front: bool, center: Vector2, length: float, half_w: float, col: Color, u: float,
		angle: float = 0.0, z: int = 1):
	var ci := item_for(c, front, "spire", 4, 1.0 if front else -1.0, z)
	quad(ci, center, length * 0.5, half_w, col, u, angle)
