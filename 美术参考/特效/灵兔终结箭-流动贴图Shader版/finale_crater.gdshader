shader_type canvas_item;
render_mode unshaded;

// Phase 4 ("Frostgale Finale" — Dual-Advected Rising Fluid Plumes & Liquid Splash Bowl):
// Zero frozen vertical stickers:
//   - `plume_tex` flows CONTINUOUSLY UPWARD across two decoupled scroll phases
//     with strong curl-turbulence UV distortion so tongues actually surge, curl,
//     detach into rising wisps, and evaporate dynamically!
//   - `ring_tex` uses polar radial flow expansion + turbulent splash erosion
//     so the 2.5D bowl splashes outward like living liquid energy instead of spinning!

uniform sampler2D ring_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D plume_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D star_tex : source_color, filter_linear_mipmap, repeat_disable;

uniform float layer_mode = 1.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool use_vertex_progress = false;
uniform vec4 ink_color : source_color = vec4(0.028, 0.118, 0.135, 1.0);
uniform vec4 primary_color : source_color = vec4(0.065, 0.760, 0.635, 1.0);
uniform vec4 bright_color : source_color = vec4(0.460, 1.0, 0.880, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.855, 0.380, 1.0);
uniform vec4 core_color : source_color = vec4(0.985, 1.0, 0.965, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

vec4 advect_plume(vec2 p, float u, float phase_off, float x_shift, float flip_x) {
	float t = fract(u * 1.32 + phase_off);
	float h = clamp((0.46 - p.y) / 1.34, 0.0, 1.25);
	// Swirling upward curl distortion pushing the painted tongues sideways as they surge up!
	float curl_x = (vnoise(vec2(p.x * 4.8 + phase_off * 5.0, h * 4.5 - u * 4.6)) - 0.5) * 0.36 * smoothstep(0.0, 0.5, h);
	float wave_x = sin(h * 6.5 - u * 10.5 + phase_off * 6.28318) * 0.14 * h;
	// Continuous upward scrolling inside UV space!
	float uv_y = 1.02 - h * 0.92 + t * 0.42;
	float uv_x = ((p.x + x_shift) * flip_x + curl_x + wave_x) * mix(0.95, 0.72, h) + 0.5;
	// Dynamic flame envelope widens slightly during eruption then tapers sharply upward
	float env = smoothstep(0.0, 0.14, h) * (1.0 - smoothstep(0.56, 0.98, h)) * (1.0 - smoothstep(0.42, 0.84, abs(p.x + x_shift * 0.5)));
	float weight = sin(t * 3.14159265);
	vec2 wrapped = vec2(uv_x, clamp(uv_y, 0.02, 0.98));
	if (uv_x < 0.0 || uv_x > 1.0 || uv_y < 0.0 || uv_y > 1.0) return vec4(0.0);
	vec4 tex = texture(plume_tex, wrapped);
	return vec4(tex.rgb, tex.a * env * weight);
}

void fragment() {
	float u = clamp(use_vertex_progress ? COLOR.a : progress, 0.0, 1.0);
	float ease = 1.0 - pow(1.0 - min(1.0, u * 1.9), 3.0);
	float fade = 1.0 - smoothstep(0.36, 0.98, u);
	float flash_fade = 1.0 - smoothstep(0.03, 0.34, u);
	vec2 p = UV * 2.0 - 1.0;
	float edge_fade = 1.0 - smoothstep(0.84, 0.99, max(abs(p.x), abs(p.y)));

	// === GROUND PLANE PASS (soft scorch glow + impact dome flush at feet) ===
	if (abs(layer_mode) < 0.25) {
		float r = length(p);
		float n = vnoise(vec2(atan(p.y, p.x) * 4.0, r * 7.0 - u * 5.0));
		float dome = exp(-r * r * mix(6.2, 3.0, u)) * (1.0 - smoothstep(0.08, 0.54, u)) * 0.90;
		float scorch = exp(-r * r * mix(4.0, 2.0, ease)) * smoothstep(0.15, 0.72, n + 0.30) * fade * 0.44;
		vec3 col = mix(ink_color.rgb, primary_color.rgb, clamp(dome * 0.74, 0.0, 1.0));
		col = mix(col, bright_color.rgb, clamp(dome * 0.65, 0.0, 1.0));
		col = mix(col, core_color.rgb, clamp(dome * 0.88, 0.0, 1.0));
		COLOR = vec4(col, clamp(max(scorch, dome), 0.0, 1.0) * edge_fade);
	} else {
		bool front_pass = layer_mode > 0.0;
		vec2 cp = p - vec2(0.0, 0.34);

		// 1. Radially surging 2.5D bowl splash ring (polar UV flow expansion, NO frisbee spin!)
		vec2 ep = vec2(cp.x, cp.y * 2.75);
		float er = length(ep);
		float eang = atan(ep.y, ep.x);
		float r_n = vnoise(vec2(eang * 4.5, er * 6.5 - u * 7.5)) - 0.5;
		float r_scale = mix(0.38, 1.08, ease);
		// Warp radial sample outward like breaking liquid splash waves
		float r_warped = er / max(r_scale, 0.12) + r_n * 0.22 * u;
		vec2 ruv = vec2(cos(eang + r_n * 0.28), sin(eang + r_n * 0.28)) * r_warped * 0.5 + 0.5;
		vec4 rgt = (ruv.x >= 0.0 && ruv.x <= 1.0 && ruv.y >= 0.0 && ruv.y <= 1.0)
			? texture(ring_tex, ruv) : vec4(0.0);
		// Secondary thin trailing ripple chasing right behind the main splash
		float r_trail = exp(-pow((er - mix(0.18, 0.78, pow(ease, 0.85))) / mix(0.055, 0.018, u), 2.0))
			* smoothstep(0.18, 0.65, r_n + 0.42) * fade * 0.78;
		float crown_mask = front_pass ? smoothstep(-0.14, 0.14, cp.y) : smoothstep(0.14, -0.14, cp.y);
		float ring_erode = smoothstep(u * 1.15 - 0.38, u * 1.15 + 0.06, rgt.r + r_n * 0.34);
		float ring_a = max(rgt.a * ring_erode * (front_pass ? 1.08 : 0.90), r_trail) * crown_mask * fade;
		float ring_v = max(rgt.r, r_trail * 0.85);

		// 2. Dual-phase upward-boiling vertical spirit plumes (surges, curls, breaks into wisps!)
		float p_fade = 1.0 - smoothstep(0.42, 0.99, u);
		vec4 p1 = advect_plume(p, u, 0.0, 0.10, 1.0);
		vec4 p2 = advect_plume(p, u, 0.5, -0.14, -1.0);
		float pl_a_raw = max(p1.a, p2.a * 0.90);
		float pl_v = (p1.r * p1.a + p2.r * p2.a) / max(p1.a + p2.a, 0.001);
		float boil = vnoise(vec2(p.x * 8.5, p.y * 6.0 + u * 6.5));
		float er_p = smoothstep(u * 1.15 - 0.40, u * 1.15 + 0.10, pl_v * 0.75 + boil * 0.52);
		float pl_a = pl_a_raw * er_p * p_fade * (front_pass ? 0.34 : 1.12);

		// 3. Snappy rotating painted impact star flare (front only)
		float fl_a = 0.0;
		float fl_v = 0.0;
		if (front_pass) {
			float f_rot = u * 1.2;
			vec2 fp = (p - vec2(-0.08, 0.28)) / max(mix(0.32, 0.88, smoothstep(0.0, 0.10, u)) * mix(1.0, 0.6, u), 0.1);
			fp = vec2(fp.x * cos(f_rot) - fp.y * sin(f_rot), fp.x * sin(f_rot) + fp.y * cos(f_rot));
			vec2 suv = fp * 0.5 + 0.5;
			vec4 st = (suv.x >= 0.0 && suv.x <= 1.0 && suv.y >= 0.0 && suv.y <= 1.0) ? texture(star_tex, suv) : vec4(0.0);
			fl_a = smoothstep(0.20, 0.38, st.r) * st.a * flash_fade;
			fl_v = st.r;
		}

		float lum = max(pl_v * step(0.05, pl_a), ring_v * step(0.05, ring_a));
		vec3 base_c = front_pass ? primary_color.rgb : mix(ink_color.rgb, primary_color.rgb, 0.78);
		vec3 col = mix(ink_color.rgb, base_c, smoothstep(0.08, 0.36, lum));
		col = mix(col, bright_color.rgb, smoothstep(0.36, 0.70, lum));
		col = mix(col, core_color.rgb, smoothstep(0.72, 0.95, lum));
		if (fl_a > 0.01) {
			vec3 fc = mix(accent_color.rgb, core_color.rgb, smoothstep(0.32, 0.85, fl_v));
			col = mix(col, fc, clamp(fl_a * 0.95, 0.0, 1.0));
		}

		float out_a = clamp(max(ring_a, max(pl_a, fl_a)), 0.0, 1.0) * edge_fade;
		if (!front_pass) out_a *= 0.92;
		COLOR = vec4(col, out_a);
	}
}
