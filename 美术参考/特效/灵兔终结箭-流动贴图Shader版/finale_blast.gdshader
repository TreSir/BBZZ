shader_type canvas_item;
render_mode unshaded;

// Phase 2 ("Frostgale Finale" — Dual-Phase UV Flow-Advected Blast Shader):
// Instead of scaling a static cone image, we:
//   1) Advect `cone_tex` UVs continuously backward (-X) across TWO staggered phases
//      (classic flow-map crossfade so smoke boils & blasts outward relentlessly!)
//   2) Curl-warp the texture horizontally & vertically with travelling wave turbulence
//   3) Drive 3 separate expanding Mach slipstream rings racing backward off the muzzle!
//   4) Layer crisp painted brushstroke value grading + dynamic eroding wisps.

uniform sampler2D cone_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D star_tex : source_color, filter_linear_mipmap, repeat_disable;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float layer_mode = 0.0; // 0.0 = combined, -1.0 = back cone behind archer, +1.0 = front muzzle flare & Mach ring
uniform bool use_vertex_progress = false;
uniform vec4 ink_color : source_color = vec4(0.028, 0.118, 0.135, 1.0);
uniform vec4 mid_smoke : source_color = vec4(0.105, 0.340, 0.355, 1.0);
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

vec4 sample_advected_cone(vec2 p, float anchor_x, float u, float phase_off) {
	float t = fract(u * 1.45 + phase_off);
	float ease = 1.0 - pow(1.0 - min(1.0, t * 1.8), 2.4);
	// Flow pushes textures continuously backward (-X) from muzzle mouth!
	float dist_x = max(0.0, anchor_x - p.x);
	float swirl = (vnoise(vec2(dist_x * 5.2 + u * 8.5, p.y * 5.8 + phase_off * 7.0)) - 0.5) * 0.24;
	float whip = sin(dist_x * 9.5 - u * 18.0 + phase_off * 6.28318) * 0.09 * smoothstep(0.0, 0.45, dist_x);
	float stretch_x = mix(0.68, 1.24, ease);
	float stretch_y = mix(0.56, 1.18, ease);
	vec2 cuv = vec2(
		(p.x - anchor_x) / max(stretch_x, 0.1) * 0.68 + 0.88 + t * 0.24,
		(p.y + swirl * smoothstep(0.0, 0.4, dist_x) + whip) / max(stretch_y, 0.1) * 0.54 + 0.5
	);
	if (cuv.x < 0.0 || cuv.x > 1.0 || cuv.y < 0.0 || cuv.y > 1.0) return vec4(0.0);
	float weight = sin(t * 3.14159265);
	vec4 c = texture(cone_tex, cuv);
	return vec4(c.rgb, c.a * weight);
}

void fragment() {
	float u = clamp(use_vertex_progress ? COLOR.a : progress, 0.0, 1.0);
	float ease = 1.0 - pow(1.0 - min(1.0, u * 2.2), 3.0);
	float blast_fade = 1.0 - smoothstep(0.32, 0.98, u);
	float flash_fade = 1.0 - smoothstep(0.03, 0.40, u);
	vec2 p = UV * 2.0 - 1.0;

	bool draw_cone = layer_mode <= 0.25;
	bool draw_front = layer_mode >= -0.25;
	float anchor_x = draw_front && !draw_cone ? mix(0.42, 0.30, ease) : mix(0.84, 0.72, ease);

	// Dual-phase flow-advected painted cone blast (zero frozen sticker look!)
	float cone_a = 0.0;
	float cone_v = 0.0;
	float en = vnoise(vec2(p.x * 7.5 + u * 11.0, p.y * 8.5 + sin(u * 9.0) * 1.5));
	float en2 = vnoise(vec2(p.x * 16.0 + u * 18.0, p.y * 14.0));
	if (draw_cone) {
		vec4 c1 = sample_advected_cone(p, anchor_x, u, 0.0);
		vec4 c2 = sample_advected_cone(p, anchor_x, u, 0.5);
		float cone_raw_a = max(c1.a, c2.a);
		cone_v = (c1.r * c1.a + c2.r * c2.a) / max(c1.a + c2.a, 0.001);
		float tail_dist = clamp((anchor_x - p.x) * 0.65, 0.0, 1.0);
		float erode = smoothstep(u * 1.18 - 0.35, u * 1.18 + 0.14, (1.0 - tail_dist * 0.85) + (en * 0.65 + en2 * 0.35 - 0.5) * 0.58);
		cone_a = cone_raw_a * erode * blast_fade * 1.22;
	}

	// 3 independent expanding Mach slipstream rings racing backward off the muzzle!
	float mach = 0.0;
	if (draw_front) {
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float lu = clamp((u - fi * 0.075) * 1.38, 0.0, 1.0);
			if (lu <= 0.0 || lu >= 0.99) continue;
			float le = 1.0 - pow(1.0 - lu, 2.6);
			float rx = anchor_x - mix(0.06, 0.72 + fi * 0.14, le);
			float rad = mix(0.14, 0.42 + fi * 0.08, le);
			vec2 ep = vec2((p.x - rx) * 3.8, p.y);
			float er = length(ep);
			float ring_b = exp(-pow((er - rad) / mix(0.036, 0.012, lu), 2.0))
				* (1.0 - smoothstep(0.26, 0.96, lu))
				* smoothstep(0.18, 0.65, en + 0.32);
			mach = max(mach, ring_b);
		}
	}

	// Dynamic star muzzle flash spinning subtly as it shrinks away (halo stripped!)
	float st_mask = 0.0;
	float flash_v = 0.0;
	vec4 st = vec4(0.0);
	if (draw_front) {
		float f_rot = u * 1.8;
		vec2 mp = (p - vec2(anchor_x + 0.02, 0.0)) / max(mix(0.32, 0.92, smoothstep(0.0, 0.10, u)) * mix(1.0, 0.56, u), 0.1);
		mp = vec2(mp.x * cos(f_rot) - mp.y * sin(f_rot), mp.x * sin(f_rot) + mp.y * cos(f_rot));
		vec2 suv = mp * 0.5 + 0.5;
		st = (suv.x >= 0.0 && suv.x <= 1.0 && suv.y >= 0.0 && suv.y <= 1.0) ? texture(star_tex, suv) : vec4(0.0);
		st_mask = smoothstep(0.20, 0.38, st.r) * st.a * flash_fade;
		flash_v = st.r * st_mask * 1.35;
	}

	// Value-mapped palette
	vec3 col = mix(ink_color.rgb, mid_smoke.rgb, smoothstep(0.08, 0.32, cone_v));
	col = mix(col, primary_color.rgb, smoothstep(0.30, 0.56, cone_v));
	col = mix(col, bright_color.rgb, smoothstep(0.54, 0.80, cone_v));
	col = mix(col, core_color.rgb, smoothstep(0.78, 0.95, cone_v));
	col = mix(col, mix(bright_color.rgb, core_color.rgb, 0.72), clamp(mach * 0.92, 0.0, 1.0));

	if (st_mask > 0.01) {
		vec3 fcol = mix(accent_color.rgb, core_color.rgb, smoothstep(0.36, 0.86, st.r));
		col = mix(col, fcol, clamp(flash_v * 0.95, 0.0, 1.0));
	}

	float edge_fade = 1.0 - smoothstep(0.86, 0.99, max(abs(p.x), abs(p.y)));
	float alpha = clamp(max(max(cone_a, mach * 0.88), st_mask), 0.0, 1.0) * edge_fade;
	COLOR = vec4(col, alpha);
}
