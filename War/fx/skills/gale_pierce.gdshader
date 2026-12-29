shader_type canvas_item;
render_mode unshaded;

// Original directional "Frostgale Pierce" shader with true 2.5D depth layering:
//   layer_mode = -1.0 : BEHIND actor (far half of exit ring & cone, cooler/dimmer)
//   layer_mode = +1.0 : IN FRONT of actor (near half of ring, lance core, shear arcs)
//   layer_mode =  0.0 : GROUND plane perspective wake projected at the target's feet
//
// UV spans [-1..1] x [-1..1], oriented so +X is the arrow's travel direction.
// COLOR.rgb: primary wind hue. COLOR.a: exact simulation progress u in [0, 1].

uniform float layer_mode = 1.0;
uniform float cone_angle : hint_range(0.25, 0.95) = 0.60;
uniform float pierce_stretch : hint_range(0.8, 2.2) = 1.55;
uniform float wind_speed : hint_range(2.0, 16.0) = 11.0;
uniform float ink_contrast : hint_range(0.0, 0.7) = 0.34;
uniform vec4 hot_core : source_color = vec4(0.96, 1.0, 0.96, 1.0);
uniform vec4 accent_gold : source_color = vec4(1.0, 0.84, 0.36, 1.0);
uniform vec4 back_cool : source_color = vec4(0.08, 0.42, 0.52, 1.0);
uniform vec4 edge_ink : source_color = vec4(0.02, 0.22, 0.30, 1.0);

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

void fragment() {
	float u = clamp(COLOR.a, 0.0, 1.0);
	float ease = 1.0 - pow(1.0 - min(1.0, u * 1.65), 3.0);
	float fast_ease = 1.0 - pow(1.0 - min(1.0, u * 2.6), 3.0);
	float burst_fade = 1.0 - smoothstep(0.06, 0.44, u);
	float mid_fade = 1.0 - smoothstep(0.32, 0.88, u);
	float late_fade = 1.0 - smoothstep(0.45, 0.97, u);
	vec2 p = UV;
	float edge_fade = 1.0 - smoothstep(0.76, 0.99, max(abs(p.x), abs(p.y)));

	vec3 base_cyan = mix(COLOR.rgb, vec3(0.45, 0.98, 1.0), 0.35);

	// === GROUND PLANE PERSPECTIVE SHOCKWAVE (anchors the hit to the floor!) ===
	if (abs(layer_mode) < 0.25) {
		// Squashed perspective shock ring + wind scuff racing along +X on the floor
		vec2 gp = p - vec2(mix(-0.08, 0.26, ease), 0.0);
		float gr = length(gp);
		float gang = atan(gp.y, gp.x);
		float gnoise = vnoise(vec2(gang * 3.0 + u * 6.0, gr * 6.0));
		float target_r = mix(0.14, 0.86, ease);
		float ring_g = exp(-pow((gr - target_r) / mix(0.09, 0.032, u), 2.0))
			* smoothstep(0.15 + u * 0.42, 0.72 + u * 0.20, gnoise + 0.38)
			* late_fade;
		// Directional scuff wake cone projected forward across the stones/snow
		float wake_x = p.x - mix(-0.32, 0.16, ease);
		float wake_cone = exp(-pow(p.y / max(0.10 + max(0.0, wake_x) * 0.55, 0.08), 2.0))
			* smoothstep(-0.18, 0.08, wake_x) * (1.0 - smoothstep(0.28, 0.92, wake_x))
			* mid_fade * 0.52;
		// Floor glow under the piercing flash
		float floor_glow = exp(-dot(gp * vec2(0.85, 1.35), gp * vec2(0.85, 1.35)) * 7.5) * burst_fade * 0.55;
		float a_g = clamp(max(ring_g * 0.65, max(wake_cone, floor_glow)), 0.0, 0.72) * edge_fade;
		vec3 col_g = mix(back_cool.rgb, base_cyan, 0.58 + 0.32 * ring_g);
		col_g = mix(col_g, hot_core.rgb, floor_glow * 0.65);
		COLOR = vec4(col_g, a_g);
	} else {
		bool front_pass = layer_mode > 0.0;

		// Soft side-clip plane splits rings and cones cleanly AROUND the character body:
		// Left/near arc (x <= 0 in local ring space) renders IN FRONT;
		// Right/far arc (x >= 0 in local ring space) renders BEHIND the actor!
		// === 1. Perspective Exit Ring (wraps around target's torso/back!) ===
		vec2 ep = p - vec2(mix(0.12, 0.42, ease), 0.0);
		ep.x *= 2.55; // foreshortened ring facing slightly toward camera
		float er = length(ep);
		float eang = atan(ep.y, ep.x);
		float er_target = mix(0.09, 0.48, ease);
		float eswirl = vnoise(vec2(eang * 3.6 + u * 7.5, er * 6.0));
		float ring_full = exp(-pow((er - er_target) / mix(0.048, 0.015, u), 2.0))
			* smoothstep(0.22 + u * 0.40, 0.72 + u * 0.20, eswirl + 0.36)
			* smoothstep(0.03, 0.14, u) * late_fade;
		// Near half sits slightly thicker & brighter in front; far half wraps cleanly behind!
		float ring_mask = front_pass
			? smoothstep(0.08, -0.06, ep.x)
			: smoothstep(-0.08, 0.06, ep.x);
		float exit_ring = ring_full * ring_mask * (front_pass ? 1.05 : 0.78);

		// === 2. Double Supersonic Mach Cone (upper/back half goes behind; lower/near half in front!) ===
		float head_x = mix(0.08, 0.62, ease);
		float dx = head_x - p.x;
		float cone_a = 0.0;
		float cone_b = 0.0;
		float cone_ink = 0.0;
		if (dx > -0.04) {
			float ndx = max(0.0, dx);
			float streak = vnoise(vec2(ndx * 7.5 - u * wind_speed, abs(p.y) * 12.0));
			float cone_r = ndx * cone_angle;
			float dy = abs(abs(p.y) - cone_r);
			float falloff = smoothstep(-0.02, 0.07, dx) * (1.0 - smoothstep(0.26, 0.84, ndx));
			float erode = smoothstep(0.18 + u * 0.48, 0.68 + u * 0.22, streak + 0.36);
			// Tilt perspective: upper rim of cone sweeps behind the antlers/cape, lower rim cuts in front!
			float cone_depth = front_pass
				? smoothstep(-0.10, 0.10, p.y + (dx - 0.18) * 0.35)
				: smoothstep(0.10, -0.10, p.y + (dx - 0.18) * 0.35);
			cone_a = exp(-pow(dy / mix(0.044, 0.016, u), 2.0)) * falloff * erode * mid_fade * cone_depth;
			float cone_r2 = max(0.0, (ndx - 0.15) * (cone_angle * 0.70));
			cone_b = exp(-pow(abs(abs(p.y) - cone_r2) / 0.020, 2.0))
				* smoothstep(0.12, 0.22, ndx) * (1.0 - smoothstep(0.30, 0.72, ndx)) * mid_fade * 0.68 * cone_depth;
			cone_ink = exp(-pow(abs(abs(p.y) - cone_r - 0.018) / 0.036, 2.0)) * falloff * erode * mid_fade * 0.28 * cone_depth;
		}

		// === 3. Secondary body-wrapping slipstream ring at entry point (splits front/back!) ===
		vec2 ip = p - vec2(mix(-0.16, 0.02, ease), 0.0);
		ip.x *= 2.85;
		float ir = length(ip);
		float ir_target = mix(0.06, 0.36, ease);
		float entry_full = exp(-pow((ir - ir_target) / mix(0.036, 0.012, u), 2.0)) * mid_fade * 0.85;
		float entry_mask = front_pass ? smoothstep(0.06, -0.06, ip.x) : smoothstep(-0.06, 0.06, ip.x);
		float entry_ring = entry_full * entry_mask * (front_pass ? 1.0 : 0.72);

		// === 4. Front-only piercing lance flash & cross-cut ===
		float lance = 0.0;
		float cut_y = 0.0;
		float slash = 0.0;
		float needles = 0.0;
		if (front_pass) {
			float lance_x = p.x - mix(-0.14, 0.28, fast_ease);
			float lance_len = mix(0.46, 0.98, fast_ease) * pierce_stretch;
			float lance_mask = exp(-abs(lance_x) * (2.5 / max(lance_len, 0.2)));
			float lance_w = mix(0.052, 0.011, u) * (0.35 + 0.65 * smoothstep(-0.85, 0.15, p.x));
			lance = exp(-pow(p.y / max(lance_w, 0.007), 2.0)) * lance_mask * burst_fade * 1.45;
			cut_y = exp(-abs(p.y) * 6.8) * exp(-pow((p.x + 0.06) / 0.028, 2.0)) * (1.0 - smoothstep(0.03, 0.22, u));
			// Front-facing lower slash arc
			vec2 cp = p - vec2(mix(-0.04, 0.28, ease), mix(0.04, 0.16, ease));
			float ca = 0.30;
			vec2 rp = vec2(cp.x * cos(ca) - cp.y * sin(ca), cp.x * sin(ca) + cp.y * cos(ca));
			float r = length(rp * vec2(0.85, 1.48));
			float a = atan(rp.y * 1.48, rp.x * 0.85);
			slash = exp(-pow((r - mix(0.15, 0.56, ease)) / mix(0.026, 0.010, u), 2.0))
				* smoothstep(0.88, 0.08, abs(a - (0.52 - 0.36 * ease))) * mid_fade * 0.82;
			for (int j = 0; j < 2; j++) {
				float fy = float(j == 0 ? 1 : 0) * mix(0.12, 0.24, ease);
				float fx = mix(0.06, 0.78 + float(j == 1 ? 0.12 : 0.0), ease);
				float seg = smoothstep(fx - 0.36 * (1.0 - 0.4 * u), fx, p.x) * (1.0 - smoothstep(fx, fx + 0.03, p.x));
				needles += exp(-pow((p.y - fy) / 0.009, 2.0)) * seg * mid_fade * 0.80;
			}
		} else {
			// Far-side upper slash arc & exit stream passing BEHIND target!
			vec2 cp = p - vec2(mix(-0.04, 0.28, ease), -mix(0.04, 0.16, ease));
			float ca = -0.34;
			vec2 rp = vec2(cp.x * cos(ca) - cp.y * sin(ca), cp.x * sin(ca) + cp.y * cos(ca));
			float r = length(rp * vec2(0.85, 1.48));
			float a = atan(rp.y * 1.48, rp.x * 0.85);
			slash = exp(-pow((r - mix(0.15, 0.56, ease)) / mix(0.028, 0.012, u), 2.0))
				* smoothstep(0.88, 0.08, abs(a - (-0.52 + 0.36 * ease))) * mid_fade * 0.74;
			float fy = -mix(0.14, 0.26, ease);
			float fx = mix(0.08, 0.82, ease);
			float seg = smoothstep(fx - 0.34 * (1.0 - 0.4 * u), fx, p.x) * (1.0 - smoothstep(fx, fx + 0.03, p.x));
			needles = exp(-pow((p.y - fy) / 0.010, 2.0)) * seg * mid_fade * 0.68;
		}

		// Atmospheric depth grading: BACK pass shifts cooler/deeper teal so the wrap reads instantly as 3D!
		float dark_mask = cone_ink * ink_contrast * (1.0 - clamp(cone_a + lance + cut_y + exit_ring + entry_ring, 0.0, 1.0));
		float cyan_layer = clamp(cone_a + cone_b + exit_ring + entry_ring + slash + needles * 0.85, 0.0, 1.25);
		float gold_layer = front_pass ? clamp(smoothstep(0.28, 0.88, lance * 0.95 + cut_y * 0.85), 0.0, 1.0) : 0.0;
		float hot_layer = front_pass
			? clamp(smoothstep(0.45, 1.15, lance * 1.1 + cut_y * 0.95 + cone_a * 0.65 + exit_ring * 0.58 + needles * 0.72), 0.0, 1.0)
			: clamp(smoothstep(0.65, 1.25, cone_a * 0.55 + exit_ring * 0.45), 0.0, 0.55);

		vec3 layer_hue = front_pass ? base_cyan : mix(back_cool.rgb, base_cyan, 0.62);
		vec3 col = mix(layer_hue, edge_ink.rgb, dark_mask);
		col = mix(col, accent_gold.rgb, gold_layer * 0.58);
		col = mix(col, hot_core.rgb, hot_layer);

		float alpha = clamp(max(dark_mask * 0.85, max(cyan_layer, max(lance, cut_y))), 0.0, 1.0) * edge_fade;
		if (!front_pass) alpha *= 0.86;
		COLOR = vec4(col, alpha);
	}
}
