shader_type canvas_item;
render_mode unshaded;

// Reusable piercing thrust / sonic wavefront / glowing comet orb / windup charge shader.
// style 0: bifurcated sapphire frost lance + 2.5D helical slipstream wake (deer lance)
// style 1: acoustic curved sonic drum crescent wavefronts (frog beat / echo)
// style 2: multi-layered glowing orb / comet / ember projectile (owl, snowball, panda shell)
// style 3: directional windup charge vortex ring (all units' windup cues!)
// layer_mode: -1.0 back (behind target, cooler/dimmer), +1.0 front (bright in front)
// UV in [-1..1] x [-1..1]. COLOR.rgb = primary hue, COLOR.a = progress u in [0,1].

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

void fragment() {
	float u = clamp(COLOR.a, 0.0, 1.0);
	float ease = 1.0 - pow(1.0 - min(1.0, u * 2.0), 3.0);
	float fade = 1.0 - smoothstep(0.28, 0.96, u);
	float pop = 1.0 - smoothstep(0.04, 0.42, u);
	bool front_pass = layer_mode > 0.0;
	vec2 p = UV;
	float edge_fade = 1.0 - smoothstep(0.76, 0.99, max(abs(p.x), abs(p.y)));
	vec3 hue = COLOR.rgb;
	vec3 cool = mix(hue * 0.48, vec3(0.06, 0.24, 0.62), 0.42);
	vec3 base_hue = front_pass ? hue : cool;
	vec3 core = vec3(0.97, 1.0, 0.98);
	int s = int(floor(style + 0.5));
	float alpha = 0.0;
	vec3 col = base_hue;

	if (s == 0) {
		// Bifurcated piercing frost lance with 2.5D wrapped helical slipstream ring
		vec2 ep = p - vec2(mix(-0.08, 0.34, ease), 0.0);
		ep.x *= 2.65;
		float er = length(ep);
		float eang = atan(ep.y, ep.x);
		float eswirl = vnoise(vec2(eang * 3.5 + u * 8.0, er * 6.0));
		float ring_full = exp(-pow((er - mix(0.10, 0.56, ease)) / mix(0.055, 0.018, u), 2.0))
			* smoothstep(0.18 + u * 0.36, 0.72, eswirl + 0.35) * fade;
		float ring_mask = front_pass ? smoothstep(0.08, -0.06, ep.x) : smoothstep(-0.08, 0.06, ep.x);
		float helix_y = sin((p.x - ease * 0.6) * 8.5 + (front_pass ? 0.0 : 3.14159)) * 0.22;
		float helix_depth = front_pass
			? smoothstep(-0.18, 0.22, cos((p.x - ease * 0.6) * 8.5))
			: smoothstep(0.22, -0.18, cos((p.x - ease * 0.6) * 8.5));
		float helix = exp(-pow((p.y - helix_y) / 0.042, 2.0)) * smoothstep(-0.85, -0.25, p.x)
			* (1.0 - smoothstep(0.25, 0.85, p.x)) * helix_depth * fade;

		float lance = 0.0;
		float forks = 0.0;
		float flash = 0.0;
		if (front_pass) {
			float tip_x = mix(-0.18, 0.68, ease);
			float w = mix(0.095, 0.018, u) * smoothstep(-0.92, 0.2, p.x) * (1.0 - smoothstep(tip_x - 0.04, tip_x + 0.14, p.x));
			lance = exp(-pow(p.y / max(w, 0.012), 2.0)) * smoothstep(-0.95, -0.45, p.x)
				* (1.0 - smoothstep(tip_x - 0.02, tip_x + 0.16, p.x)) * fade * 1.35;
			// Bifurcated upper/lower ice blade prongs
			for (int k = -1; k <= 1; k += 2) {
				float fy = float(k) * max(0.0, (p.x + 0.22) * 0.36);
				forks += exp(-pow((p.y - fy) / 0.032, 2.0)) * smoothstep(-0.22, 0.02, p.x)
					* (1.0 - smoothstep(mix(0.22, 0.72, ease) - 0.08, mix(0.22, 0.72, ease) + 0.08, p.x)) * fade * 0.88;
			}
			flash = exp(-length(p - vec2(0.04, 0.0)) * 5.6) * pop;
		}
		float energy = clamp(max(ring_full * ring_mask, max(helix, max(lance, forks))), 0.0, 1.35);
		col = mix(base_hue, core, clamp(lance * 0.88 + flash + ring_full * ring_mask * 0.48 + forks * 0.62, 0.0, 1.0));
		alpha = clamp(max(energy, flash), 0.0, 1.0) * edge_fade;
		if (!front_pass) alpha *= 0.82;
	} else if (s == 1) {
		// Acoustic curved sonic drum crescent wavefronts
		float bands = 0.0;
		float gold_b = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float cx = 0.28 - fi * 0.28;
			vec2 sp = vec2((p.x - cx) * 1.75, p.y);
			float r = length(sp);
			float ang = atan(sp.y, sp.x);
			float arc = smoothstep(1.38, 0.45, abs(ang));
			float rad = (0.58 - fi * 0.11);
			float w = 0.085 - fi * 0.015;
			float b = exp(-pow((r - rad) / w, 2.0)) * arc * (1.0 - fi * 0.18);
			if (i == 1) gold_b = max(gold_b, b);
			bands = max(bands, b);
		}
		float glow = exp(-length(p) * 3.2) * 0.48;
		vec3 gold = vec3(1.0, 0.84, 0.34);
		col = mix(base_hue, gold, clamp(gold_b * 0.82, 0.0, 1.0));
		col = mix(col, core, clamp(bands * 0.62, 0.0, 1.0));
		alpha = clamp(max(bands, glow), 0.0, 1.0) * edge_fade;
	} else if (s == 2) {
		// Multi-layered glowing orb / comet / ember projectile
		float r = length(p);
		float n = vnoise(vec2(atan(p.y, p.x) * 3.0 + u * 10.0, r * 6.0 - u * 8.0));
		float corona = exp(-r * r * 3.4) * (0.72 + 0.28 * n);
		float body = 1.0 - smoothstep(0.32, 0.46 + 0.06 * n, r);
		float hot = 1.0 - smoothstep(0.08, 0.26, r);
		float star_r = exp(-abs(p.y) * 14.0) * exp(-abs(p.x) * 2.8) + exp(-abs(p.x) * 14.0) * exp(-abs(p.y) * 2.8);
		col = mix(base_hue * 0.72, base_hue, clamp(corona + body, 0.0, 1.0));
		col = mix(col, core, clamp(hot * 1.15 + star_r * 0.58, 0.0, 1.0));
		alpha = clamp(max(corona * 0.82, max(body, star_r * 0.65)), 0.0, 1.0) * edge_fade;
	} else {
		// Style 3: directional windup charge vortex ring
		float r = length(p);
		float ang = atan(p.y, p.x);
		float shrink = mix(0.84, 0.28, u);
		float arc = smoothstep(-0.18, 0.48, cos(ang * 3.0 + u * 8.5));
		float ring = exp(-pow((r - shrink) / 0.072, 2.0)) * arc;
		float inner = exp(-pow((r - shrink * 0.66) / 0.045, 2.0)) * smoothstep(-0.1, 0.5, cos(ang * 3.0 - u * 11.0));
		float core_g = exp(-r * r * 9.5) * smoothstep(0.05, 0.88, u);
		float charge_a = smoothstep(0.0, 0.45, u);
		col = mix(base_hue, core, clamp(core_g * 1.1 + ring * 0.45 + inner * 0.65, 0.0, 1.0));
		alpha = clamp(max(max(ring, inner * 0.85), core_g) * charge_a, 0.0, 1.0) * edge_fade;
	}

	COLOR = vec4(col, alpha);
}
