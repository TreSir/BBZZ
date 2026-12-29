extends Node2D
class_name HareFinaleFX
# Standalone 4-phase bow-finisher VFX prototype ("Frostgale Finale" — Painted Texture + Shader + Particles!).
# Combines 4 custom GLSL shaders sampling hand-painted grayscale-alpha textures
# + 5 CPUParticles2D emitters using painted sprite cutouts (smoke puffs, 4-pt star glints, wind shards).
# NOT wired into existing animations yet.
#
# Timeline (total duration = 1.48s):
#   0.00..0.48s : Phase 1 — Painted star snap, V-chevron crest, contracting ring, string snap
#   0.46..0.98s : Phase 2 — Painted conical wind-blast shell with perspective Mach rings + apex star flash
#   0.47..1.20s : Phase 3 — Scrolling painted intertwined silk wind ribbons + crystal wind-shard arrow head
#   0.76..1.48s : Phase 4 — 2.5D wrap-around painted burst ring + twin rising curling spirit plumes + shards

const T_FIRE := 0.47
const T_HIT := 0.77
const DURATION := 1.48

const TEX_CONE := preload("res://fx/skills/hare_finale/textures/wind_cone.png")
const TEX_RIBBON := preload("res://fx/skills/hare_finale/textures/wind_ribbon.png")
const TEX_PLUME := preload("res://fx/skills/hare_finale/textures/vertical_plume.png")
const TEX_SMOKE := preload("res://fx/skills/hare_finale/textures/smoke_puff.png")
const TEX_STAR := preload("res://fx/skills/hare_finale/textures/star_flare.png")
const TEX_SHARD := preload("res://fx/skills/hare_finale/textures/wind_shard.png")
const TEX_RING := preload("res://fx/skills/hare_finale/textures/ring_burst.png")

@export var distance: float = 520.0
@export var facing: float = 1.0
@export var ink_color: Color = Color("082226")
@export var primary_color: Color = Color("12b89a")
@export var bright_color: Color = Color("6dffdc")
@export var accent_color: Color = Color("ffd85e")
@export var core_color: Color = Color("fbfff6")
@export var dust_color: Color = Color("71989a")

var back_layer := Node2D.new()
var target_slot := Node2D.new() # place preview dummy/actor here so back/front wrap around it!
var front_layer := Node2D.new()

var charge_rect := ColorRect.new()
var blast_rect := ColorRect.new()
var ribbon_rect := ColorRect.new()
var crater_ground := ColorRect.new()
var crater_back := ColorRect.new()
var crater_front := ColorRect.new()

var dust_particles := CPUParticles2D.new()
var charge_sparks := CPUParticles2D.new()
var wake_motes := CPUParticles2D.new()
var impact_sparks := CPUParticles2D.new()
var impact_shards := CPUParticles2D.new()

var _mats: Array[ShaderMaterial] = []
var _clock: float = 0.0
var _fired := false
var _hit := false
var _charged := false

func _make_rect(parent: Node2D, shader_path: String, size: Vector2, uniforms: Dictionary, z := 0) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = size
	r.z_index = z
	var m := ShaderMaterial.new()
	m.shader = load(shader_path)
	for k in uniforms:
		m.set_shader_parameter(k, uniforms[k])
	r.material = m
	parent.add_child(r)
	_mats.append(m)
	return r

func _make_curve(pts: Array) -> Curve:
	var c := Curve.new()
	for pt in pts:
		c.add_point(pt)
	return c

func _build_particles():
	var puff_curve := _make_curve([Vector2(0.0, 0.32), Vector2(0.24, 1.0), Vector2(1.0, 1.55)])
	var spark_curve := _make_curve([Vector2(0.0, 0.2), Vector2(0.14, 1.0), Vector2(0.65, 0.62), Vector2(1.0, 0.0)])
	var shard_curve := _make_curve([Vector2(0.0, 1.0), Vector2(0.55, 0.88), Vector2(1.0, 0.0)])

	# 1. Painted billowing recoil smoke puff (expands softly as it drifts back!)
	dust_particles.texture = TEX_SMOKE
	dust_particles.amount = 10
	dust_particles.lifetime = 0.62
	dust_particles.one_shot = true
	dust_particles.explosiveness = 0.55
	dust_particles.position = Vector2(-34.0, 22.0)
	dust_particles.direction = Vector2(-1.0, -0.14)
	dust_particles.spread = 20.0
	dust_particles.initial_velocity_min = 120.0
	dust_particles.initial_velocity_max = 250.0
	dust_particles.damping_min = 210.0
	dust_particles.damping_max = 310.0
	dust_particles.gravity = Vector2(0.0, -24.0)
	dust_particles.angle_min = -25.0
	dust_particles.angle_max = 25.0
	dust_particles.angular_velocity_min = -75.0
	dust_particles.angular_velocity_max = 75.0
	dust_particles.scale_amount_min = 0.14
	dust_particles.scale_amount_max = 0.28
	dust_particles.scale_amount_curve = puff_curve
	var d_ramp := Gradient.new()
	d_ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	d_ramp.colors = PackedColorArray([Color(dust_color, 0.0), Color(dust_color, 0.56), Color(ink_color, 0.34), Color(ink_color, 0.0)])
	dust_particles.color_ramp = d_ramp
	dust_particles.z_index = -3
	back_layer.add_child(dust_particles)

	# 2. Painted 4-pt star sparks bursting backward off the V-chevron bow crest
	charge_sparks.texture = TEX_STAR
	charge_sparks.amount = 16
	charge_sparks.lifetime = 0.36
	charge_sparks.one_shot = true
	charge_sparks.explosiveness = 0.68
	charge_sparks.position = Vector2(18.0, 0.0)
	charge_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	charge_sparks.emission_rect_extents = Vector2(12.0, 32.0)
	charge_sparks.direction = Vector2(-1.0, -0.05)
	charge_sparks.spread = 46.0
	charge_sparks.initial_velocity_min = 95.0
	charge_sparks.initial_velocity_max = 230.0
	charge_sparks.damping_min = 260.0
	charge_sparks.damping_max = 400.0
	charge_sparks.gravity = Vector2.ZERO
	charge_sparks.scale_amount_min = 0.045
	charge_sparks.scale_amount_max = 0.105
	charge_sparks.scale_amount_curve = spark_curve
	var c_ramp := Gradient.new()
	c_ramp.offsets = PackedFloat32Array([0.0, 0.16, 0.72, 1.0])
	c_ramp.colors = PackedColorArray([core_color, bright_color, primary_color, Color(primary_color, 0.0)])
	charge_sparks.color_ramp = c_ramp
	charge_sparks.z_index = 4
	front_layer.add_child(charge_sparks)

	# 3. Drifting shimmer stars lingering along the arrow's helical slipstream
	wake_motes.texture = TEX_STAR
	wake_motes.amount = 22
	wake_motes.lifetime = 0.56
	wake_motes.one_shot = true
	wake_motes.explosiveness = 0.35
	wake_motes.position = Vector2(distance * 0.52, 0.0)
	wake_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	wake_motes.emission_rect_extents = Vector2(distance * 0.44, 24.0)
	wake_motes.direction = Vector2(-1.0, -0.22)
	wake_motes.spread = 38.0
	wake_motes.initial_velocity_min = 24.0
	wake_motes.initial_velocity_max = 95.0
	wake_motes.gravity = Vector2(0.0, -34.0)
	wake_motes.scale_amount_min = 0.032
	wake_motes.scale_amount_max = 0.085
	wake_motes.scale_amount_curve = spark_curve
	wake_motes.color_ramp = c_ramp
	wake_motes.z_index = 2
	front_layer.add_child(wake_motes)

	# 4. Impact upward-rising golden/mint 4-pt star sparks
	impact_sparks.texture = TEX_STAR
	impact_sparks.amount = 24
	impact_sparks.lifetime = 0.64
	impact_sparks.one_shot = true
	impact_sparks.explosiveness = 0.64
	impact_sparks.position = Vector2(distance, 18.0)
	impact_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	impact_sparks.emission_rect_extents = Vector2(56.0, 12.0)
	impact_sparks.direction = Vector2(0.18, -1.0)
	impact_sparks.spread = 48.0
	impact_sparks.initial_velocity_min = 120.0
	impact_sparks.initial_velocity_max = 310.0
	impact_sparks.damping_min = 160.0
	impact_sparks.damping_max = 260.0
	impact_sparks.gravity = Vector2(0.0, 95.0)
	impact_sparks.scale_amount_min = 0.045
	impact_sparks.scale_amount_max = 0.125
	impact_sparks.scale_amount_curve = spark_curve
	var i_ramp := Gradient.new()
	i_ramp.offsets = PackedFloat32Array([0.0, 0.14, 0.58, 1.0])
	i_ramp.colors = PackedColorArray([core_color, accent_color, bright_color, Color(primary_color, 0.0)])
	impact_sparks.color_ramp = i_ramp
	impact_sparks.z_index = 5
	front_layer.add_child(impact_sparks)

	# 5. Painted crystal wind-blade shards blasting out from the impact!
	impact_shards.texture = TEX_SHARD
	impact_shards.amount = 10
	impact_shards.lifetime = 0.46
	impact_shards.one_shot = true
	impact_shards.explosiveness = 0.85
	impact_shards.particle_flag_align_y = false
	impact_shards.position = Vector2(distance + 8.0, 6.0)
	impact_shards.direction = Vector2(0.75, -0.58)
	impact_shards.spread = 58.0
	impact_shards.initial_velocity_min = 220.0
	impact_shards.initial_velocity_max = 460.0
	impact_shards.damping_min = 260.0
	impact_shards.damping_max = 420.0
	impact_shards.gravity = Vector2(0.0, 260.0)
	impact_shards.angle_min = -45.0
	impact_shards.angle_max = 25.0
	impact_shards.angular_velocity_min = -180.0
	impact_shards.angular_velocity_max = 180.0
	impact_shards.scale_amount_min = 0.08
	impact_shards.scale_amount_max = 0.15
	impact_shards.scale_amount_curve = shard_curve
	impact_shards.color_ramp = i_ramp
	impact_shards.z_index = 6
	front_layer.add_child(impact_shards)

	for em in [dust_particles, charge_sparks, wake_motes, impact_sparks, impact_shards]:
		em.emitting = false

func _ready():
	back_layer.name = "BackFX"
	target_slot.name = "TargetSlot"
	front_layer.name = "FrontFX"
	add_child(back_layer)
	add_child(target_slot)
	add_child(front_layer)

	charge_rect = _make_rect(front_layer, "res://fx/skills/hare_finale/finale_charge.gdshader", Vector2(188, 188),
		{"star_tex": TEX_STAR, "ring_tex": TEX_RING}, 3)
	charge_rect.position = Vector2(-94, -94)

	blast_rect = _make_rect(front_layer, "res://fx/skills/hare_finale/finale_blast.gdshader", Vector2(336, 224),
		{"cone_tex": TEX_CONE, "star_tex": TEX_STAR}, 2)
	blast_rect.position = Vector2(-240, -112)

	ribbon_rect = _make_rect(front_layer, "res://fx/skills/hare_finale/finale_ribbon.gdshader", Vector2(distance + 38, 136),
		{"ribbon_tex": TEX_RIBBON, "shard_tex": TEX_SHARD}, 1)
	ribbon_rect.position = Vector2(0, -68)

	var crater_tex := {"ring_tex": TEX_RING, "plume_tex": TEX_PLUME, "star_tex": TEX_STAR}
	var cg := crater_tex.duplicate(); cg["layer_mode"] = 0.0
	var cb := crater_tex.duplicate(); cb["layer_mode"] = -1.0
	var cf := crater_tex.duplicate(); cf["layer_mode"] = 1.0

	crater_ground = _make_rect(back_layer, "res://fx/skills/hare_finale/finale_crater.gdshader", Vector2(280, 96), cg, -2)
	crater_ground.position = Vector2(distance - 140, -18)

	crater_back = _make_rect(back_layer, "res://fx/skills/hare_finale/finale_crater.gdshader", Vector2(276, 250), cb, -1)
	crater_back.position = Vector2(distance - 138, -138)

	crater_front = _make_rect(front_layer, "res://fx/skills/hare_finale/finale_crater.gdshader", Vector2(276, 250), cf, 3)
	crater_front.position = Vector2(distance - 138, -138)

	_build_particles()
	apply_palette()
	sample(0.0, false)

func apply_palette():
	scale.x = facing
	for m in _mats:
		m.set_shader_parameter("ink_color", ink_color)
		m.set_shader_parameter("primary_color", primary_color)
		m.set_shader_parameter("bright_color", bright_color)
		m.set_shader_parameter("accent_color", accent_color)
		m.set_shader_parameter("core_color", core_color)

func restart():
	_clock = 0.0
	_charged = false
	_fired = false
	_hit = false
	for em in [dust_particles, charge_sparks, wake_motes, impact_sparks, impact_shards]:
		em.emitting = false
	sample(0.0, true)

func advance(dt: float):
	_clock += dt
	if not _charged and _clock >= 0.05:
		_charged = true
		dust_particles.restart()
		dust_particles.emitting = true
		charge_sparks.restart()
		charge_sparks.emitting = true
	if not _fired and _clock >= T_FIRE:
		_fired = true
		wake_motes.restart()
		wake_motes.emitting = true
	if not _hit and _clock >= T_HIT:
		_hit = true
		impact_sparks.restart()
		impact_sparks.emitting = true
		impact_shards.restart()
		impact_shards.emitting = true
	sample(_clock, false)

func sample(t: float, _reset: bool = false):
	_clock = t
	var u_charge := clampf(t / 0.48, 0.0, 1.0)
	charge_rect.visible = (t >= 0.0 and t < 0.48)
	charge_rect.material.set_shader_parameter("progress", u_charge)

	var u_blast := clampf((t - 0.46) / 0.52, 0.0, 1.0)
	blast_rect.visible = (t >= 0.46 and t < 0.98)
	blast_rect.material.set_shader_parameter("progress", u_blast)

	var u_rib := clampf((t - T_FIRE) / 0.73, 0.0, 1.0)
	var head := clampf((t - T_FIRE) / (T_HIT - T_FIRE), 0.0, 1.08)
	ribbon_rect.visible = (t >= T_FIRE and t < 1.20)
	ribbon_rect.material.set_shader_parameter("progress", u_rib)
	ribbon_rect.material.set_shader_parameter("arrow_head", head)
	ribbon_rect.material.set_shader_parameter("time_phase", t)

	var u_crater := clampf((t - (T_HIT - 0.01)) / 0.72, 0.0, 1.0)
	var show_crater := (t >= T_HIT - 0.01 and t < DURATION)
	for r in [crater_ground, crater_back, crater_front]:
		r.visible = show_crater
		r.material.set_shader_parameter("progress", u_crater)
