shader_type canvas_item;
render_mode unshaded;

// Reusable directional curved slash / claw / bastion / dagger / tusk shader.
// style 0: broad ink-lacquer crescent cut (fox saber/dash, mouse club)
// style 1: triple staggered claw-rips (wolf rend / bite)
// style 2: foreshortened bastion shield shock arc + runic chevron (goat bash / parry)
// style 3: crossed ambush twin blades + flickering vertical slit eye (marten knife)
// style 4: sweeping twin tusk gore arc (mammoth tusk)
// layer_mode: -1.0 back (behind target, cooler/dimmer), 0.0 ground wake, +1.0 front
// UV in [-1..1] x [-1..1]. COLOR.rgb = accent hue, COLOR.a = progress u in [0,1].

uniform float style = 0.0;
uniform float layer_mode = 1.0;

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

float slash_band(vec2 p, float r0, float r1, float a_head, float span, float width, float u, float seed_off) {
	float r = length(p);
	float ang = atan(p.y, p.x);
	float diff = a_head - ang;
	diff = mod(diff + 3.14159265, 6.2831853) - 3.14159265;
	if (diff < 0.0) return 0.0;
	float along = diff / max(span, 0.05);
	if (along > 1.0) return 0.0;
	float taper = sin(along * 3.14159265);
	float n = vnoise(vec2(along * 8.0 + seed_off, r * 7.0 - u * 4.0));
	float target_r = mix(r0, r1, along) + (n - 0.5) * 0.03;
	float w = max(0.008, width * pow(max(0.0, taper), 0.72) * (0.45 + 0.55 * (1.0 - along)));
	float erode = smoothstep(0.08 + u * 0.55, 0.58 + u * 0.25, n + (1.0 - along) * 0.45);
	return exp(-pow((r - target_r) / w, 2.0)) * erode;
}

void fragment() {
	float u = clamp(COLOR.a, 0.0, 1.0);
	float ease = 1.0 - pow(1.0 - min(1.0, u * 1.85), 3.0);
	float fade = 1.0 - smoothstep(0.28, 0.96, u);
	float pop = 1.0 - smoothstep(0.02, 0.36, u);
	vec2 p = UV;
	float edge_fade = 1.0 - smoothstep(0.76, 0.99, max(abs(p.x), abs(p.y)));
	bool front_pass = layer_mode > 0.0;
	vec3 hue = COLOR.rgb;
	vec3 warm_core = vec3(1.0, 0.99, 0.90);
	vec3 deep_ink = mix(vec3(0.08, 0.03, 0.14), hue * 0.22, 0.45);
	vec3 back_cool = mix(hue * 0.52, vec3(0.14, 0.28, 0.52), 0.35);

	// Ground wind-scuff pass (perspective wake matching slash direction)
	if (abs(layer_mode) < 0.25) {
		vec2 gp = p - vec2(mix(-0.22, 0.18, ease), 0.0);
		float wake = exp(-pow(gp.y / max(0.12 + abs(gp.x) * 0.38, 0.08), 2.0))
			* (1.0 - smoothstep(0.25, 0.92, abs(gp.x))) * fade * 0.48;
		float gr = length(gp);
		float ring = exp(-pow((gr - mix(0.14, 0.78, ease)) / mix(0.08, 0.028, u), 2.0)) * fade * 0.55;
		float a = clamp(max(wake, ring), 0.0, 0.65) * edge_fade;
		vec3 col = mix(back_cool, hue, 0.65);
		COLOR = vec4(mix(col, warm_core, wake * 0.35), a);
	} else {
		float main_mask = 0.0;
		float core_mask = 0.0;
		float ink_mask = 0.0;
		float gold_mask = 0.0;
		int s = int(floor(style + 0.5));

		if (s == 0) {
			// Broad ink-lacquer crescent blade / club cut
			vec2 sp = vec2(p.x * 0.92, p.y * 1.15) - vec2(-0.08, 0.04);
			float a_head = -1.15 + ease * 2.55;
			float span = mix(0.75, 2.35, min(1.0, u * 2.4)) * (1.0 - 0.38 * smoothstep(0.45, 1.0, u));
			float depth = front_pass
				? smoothstep(-0.18, 0.12, p.y + p.x * 0.22)
				: smoothstep(0.18, -0.12, p.y + p.x * 0.22);
			float outer = slash_band(sp, 0.52, 0.64, a_head, span, 0.115 * fade, u, 1.7) * depth;
			float inner = slash_band(sp, 0.56, 0.67, a_head + 0.02, span * 0.88, 0.044 * fade, u, 3.1) * depth;
			float rim = slash_band(sp, 0.66, 0.78, a_head - 0.04, span * 0.92, 0.018 * fade, u, 5.4) * depth;
			float halo_k = slash_band(sp, 0.49, 0.61, a_head - 0.06, span * 1.08, 0.195 * fade, u, 1.7) * depth;
			ink_mask = max(0.0, halo_k - outer) * 0.82;
			main_mask = outer;
			core_mask = inner;
			gold_mask = rim * (front_pass ? 1.0 : 0.45);
			// Impact spark cross on front pass
			if (front_pass) {
				vec2 cp = p - vec2(0.42, 0.02);
				float burst = exp(-length(cp) * 7.0) * pop;
				float cross_x = exp(-abs(cp.y) * 32.0) * exp(-abs(cp.x) * 4.5) * pop;
				float cross_y = exp(-abs(cp.x) * 32.0) * exp(-abs(cp.y) * 5.2) * pop;
				core_mask = max(core_mask, clamp(burst + cross_x + cross_y, 0.0, 1.0));
			}
		} else if (s == 1) {
			// Triple staggered hooked wolf claw-rips
			float depth_cut = front_pass ? 1.0 : 0.55;
			for (int i = 0; i < 3; i++) {
				float fi = float(i);
				float lu = clamp((u - fi * 0.06) * 1.25, 0.0, 1.0);
				if (lu <= 0.0 || lu >= 0.99) continue;
				if (!front_pass && i == 1) continue;
				if (front_pass && i == 0 && p.x < -0.15) { /* wraps around */ }
				float le = 1.0 - pow(1.0 - min(1.0, lu * 2.2), 3.0);
				float lf = 1.0 - smoothstep(0.32, 0.98, lu);
				vec2 sp = p - vec2(-0.18 + fi * 0.16, -0.24 + fi * 0.18);
				float a_head = -0.35 + le * 1.85;
				float span = mix(0.65, 1.95, le) * (1.0 - 0.35 * smoothstep(0.5, 1.0, lu));
				float w = (i == 1 ? 0.072 : 0.052) * lf;
				float b = slash_band(sp, 0.42 + fi * 0.05, 0.58 + fi * 0.05, a_head, span, w, lu, fi * 4.1) * depth_cut;
				float c = slash_band(sp, 0.44 + fi * 0.05, 0.60 + fi * 0.05, a_head + 0.01, span * 0.85, w * 0.36, lu, fi * 4.1);
				float k = slash_band(sp, 0.42 + fi * 0.05, 0.58 + fi * 0.05, a_head - 0.02, span * 1.02, w * 1.45, lu, fi * 4.1);
				main_mask = max(main_mask, b);
				core_mask = max(core_mask, c * depth_cut);
				ink_mask = max(ink_mask, max(0.0, k - b) * 0.45);
			}
			if (front_pass) {
				float bite_flash = exp(-length(p) * 5.8) * pop;
				core_mask = max(core_mask, bite_flash * 0.9);
			}
		} else if (s == 2) {
			// Foreshortened bastion shield shock arc + runic chevron pulse
			vec2 sp = vec2(p.x * 1.68, p.y * 0.95);
			float r = length(sp);
			float ang = atan(sp.y, sp.x);
			float arc_mask = smoothstep(1.38, 0.68, abs(ang));
			float rad1 = mix(0.32, 0.88, ease);
			float ring1 = exp(-pow((r - rad1) / mix(0.075, 0.026, u), 2.0)) * arc_mask * fade;
			float rad2 = mix(0.18, 0.68, ease);
			float ring2 = exp(-pow((r - rad2) / mix(0.042, 0.015, u), 2.0)) * smoothstep(1.22, 0.45, abs(ang)) * fade * 0.82;
			float depth = front_pass ? smoothstep(-0.18, 0.08, p.x) : smoothstep(0.18, -0.08, p.x);
			// Hex/kite chevron core right on the shield face (front only)
			float chev = 0.0;
			if (front_pass) {
				vec2 cp = p - vec2(mix(-0.08, 0.24, ease), 0.0);
				float edge = abs(abs(cp.x * 1.55) + abs(cp.y) * 0.85 - mix(0.22, 0.56, ease));
				chev = exp(-pow(edge / mix(0.036, 0.014, u), 2.0)) * smoothstep(-0.15, 0.22, cp.x) * fade * 0.95;
				float flash = exp(-length(cp * vec2(1.2, 0.7)) * 6.5) * pop;
				core_mask = max(core_mask, flash);
			}
			main_mask = max(ring1, ring2) * depth;
			core_mask = max(core_mask, (ring1 * 0.68 + ring2 * 0.45) * depth);
			gold_mask = max(chev, ring2 * 0.75 * depth);
		} else if (s == 3) {
			// Crossed twin ambush daggers + vertical slit shadow eye!
			float depth_d = front_pass ? 1.0 : 0.62;
			for (int j = 0; j < 2; j++) {
				float lu = clamp((u - float(j) * 0.14) * 1.32, 0.0, 1.0);
				if (lu <= 0.0 || lu >= 0.99) continue;
				if (!front_pass && j == 1) continue;
				float le = 1.0 - pow(1.0 - min(1.0, lu * 2.5), 3.0);
				float lf = 1.0 - smoothstep(0.32, 0.98, lu);
				float tilt = (j == 0 ? 0.66 : -0.74);
				vec2 rp = vec2(p.x * cos(tilt) - p.y * sin(tilt), p.x * sin(tilt) + p.y * cos(tilt));
				rp.y *= 1.55;
				float a_head = -0.95 + le * 2.15;
				float span = mix(0.85, 2.05, le) * (1.0 - 0.3 * smoothstep(0.55, 1.0, lu));
				float b = slash_band(rp, 0.48, 0.56, a_head, span, 0.072 * lf, lu, float(j) * 6.3) * depth_d;
				float c = slash_band(rp, 0.49, 0.57, a_head, span * 0.85, 0.024 * lf, lu, float(j) * 6.3) * depth_d;
				float k = slash_band(rp, 0.47, 0.55, a_head, span * 1.05, 0.115 * lf, lu, float(j) * 6.3) * depth_d;
				main_mask = max(main_mask, b);
				core_mask = max(core_mask, c);
				ink_mask = max(ink_mask, max(0.0, k - b) * 0.62);
			}
			// Flickering vertical ambush eye on front pass
			if (front_pass) {
				float eye_open = sin(3.14159265 * smoothstep(0.08, 0.88, u));
				vec2 ep = p - vec2(0.0, -mix(0.0, 0.24, u));
				float ew = 0.27;
				float eh = max(0.01, 0.13 * eye_open * (1.0 - pow(clamp(abs(ep.x) / ew, 0.0, 1.0), 1.6)));
				float eye_in = 1.0 - smoothstep(eh - 0.015, eh + 0.015, abs(ep.y));
				eye_in *= smoothstep(ew, ew - 0.03, abs(ep.x));
				float pupil = (1.0 - smoothstep(0.016, 0.032, abs(ep.x))) * eye_in;
				float glint = exp(-length(ep - vec2(0.03, -0.025 * eye_open)) * 42.0) * eye_open;
				ink_mask = max(ink_mask, eye_in * (0.45 + 0.55 * pupil) * eye_open);
				main_mask = max(main_mask, eye_in * (1.0 - pupil) * 0.85 * eye_open);
				core_mask = max(core_mask, glint);
				gold_mask = max(gold_mask, eye_in * smoothstep(0.04, 0.01, abs(abs(ep.y) - eh)) * eye_open);
			}
		} else {
			// Style 4: mammoth heavy sweeping twin tusk gore arc
			vec2 sp = vec2(p.x * 0.96, p.y * 1.08);
			float a_head = -0.92 + ease * 1.85;
			float span = mix(0.75, 1.75, ease) * (1.0 - 0.28 * smoothstep(0.55, 1.0, u));
			float depth = front_pass ? smoothstep(-0.2, 0.15, p.y + 0.1) : smoothstep(0.2, -0.15, p.y + 0.1);
			for (int j = 0; j < 2; j++) {
				float r0 = 0.62 - float(j) * 0.20;
				float w = (j == 0 ? 0.095 : 0.068) * fade;
				float b = slash_band(sp, r0, r0 + 0.08, a_head, span, w, u, float(j) * 3.7) * depth;
				float c = slash_band(sp, r0 + 0.02, r0 + 0.09, a_head + 0.02, span * 0.85, w * 0.35, u, float(j) * 3.7) * depth;
				main_mask = max(main_mask, b);
				core_mask = max(core_mask, c);
				if (j == 1) gold_mask = max(gold_mask, b * 0.82);
			}
		}

		vec3 base_col = front_pass ? hue : back_cool;
		vec3 col = mix(base_col, deep_ink, clamp(ink_mask * (1.0 - main_mask * 0.6), 0.0, 0.88));
		vec3 gold_tint = (s == 3) ? vec3(1.0, 0.56, 1.0) : vec3(1.0, 0.85, 0.36);
		col = mix(col, gold_tint, clamp(gold_mask, 0.0, 1.0) * 0.72);
		col = mix(col, warm_core, clamp(core_mask, 0.0, 1.0) * (front_pass ? 0.96 : 0.52));
		float alpha = clamp(max(ink_mask * 0.88, max(main_mask, max(core_mask, gold_mask * 0.82))), 0.0, 1.0) * edge_fade;
		if (!front_pass) alpha *= 0.80;
		COLOR = vec4(col, alpha);
	}
}
