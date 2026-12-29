shader_type canvas_item;
render_mode unshaded;

// Reusable radiant burst / chrysanthemum firework / 3-beat drum burst / dust cloud shader.
// style 0: sharp directional spark fan + crisp diamond cross-glint (universal hit flash!)
// style 1: grand red-gold-teal chrysanthemum firework bloom (red panda fireworks / pop)
// style 2: 3-beat jade-gold-pearl acoustic drum burst (frog drummer beat_hit / echo_hit)
// style 3: stylized soft dust / snow / ink cloud puff (snow, soil, fox dash dust)
// layer_mode: -1.0 back (cooler/dimmer), +1.0 front (bright in front)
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
	float ease = 1.0 - pow(1.0 - min(1.0, u * 1.85), 3.0);
	float fade = 1.0 - smoothstep(0.24, 0.96, u);
	float pop = 1.0 - smoothstep(0.03, 0.42, u);
	bool front_pass = layer_mode > 0.0;
	vec2 p = UV;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float edge_fade = 1.0 - smoothstep(0.76, 0.99, max(abs(p.x), abs(p.y)));
	vec3 hue = COLOR.rgb;
	vec3 core = vec3(1.0, 0.99, 0.90);
	vec3 gold = vec3(1.0, 0.84, 0.34);
	vec3 teal = vec3(0.36, 1.0, 0.88);
	int s = int(floor(style + 0.5));
	float alpha = 0.0;
	vec3 col = hue;

	if (s == 0) {
		// Sharp diamond cross-glint + soft radial halo (never a blurry square!)
		float ax = abs(p.x);
		float ay = abs(p.y);
		float arm_x = exp(-ay * (18.0 + ax * 22.0)) * (1.0 - smoothstep(0.18, 0.88, ax));
		float arm_y = exp(-ax * (18.0 + ay * 22.0)) * (1.0 - smoothstep(0.18, 0.88, ay));
		float glow = exp(-r * r * 7.8) * 0.65;
		float glint = clamp(arm_x + arm_y, 0.0, 1.2);
		float a = max(glint * fade, glow * pop);
		col = mix(hue, core, clamp(glint * 0.72 + exp(-r * r * 26.0) * 0.9, 0.0, 1.0));
		alpha = clamp(a, 0.0, 1.0) * edge_fade;
		if (!front_pass) alpha *= 0.70;
	} else if (s == 1) {
		// Grand twin-crown red-gold-teal chrysanthemum firework bloom!
		// Crisp bold spokes & bright pearl tips so rays pop cleanly on sunlit meadow!
		float droop = u * u * 0.28;
		vec2 fp = p - vec2(0.0, droop);
		float fr = length(fp);
		float fa = atan(fp.y, fp.x);
		// Outer 14-ray vermilion-gold crown
		float spoke1 = abs(sin(fa * 7.0));
		float head1 = mix(0.14, 0.86, ease);
		float tail1 = max(0.0, head1 - 0.44 * (1.0 - u * 0.35));
		float ray1 = exp(-pow(spoke1 * max(fr, 0.14) * 11.5, 2.0))
			* smoothstep(tail1, head1, fr) * (1.0 - smoothstep(head1, head1 + 0.06, fr));
		float tip1 = exp(-pow(spoke1 * max(fr, 0.14) * 9.0, 2.0)) * exp(-pow((fr - head1) / 0.072, 2.0));
		float ray1_rim = exp(-pow(spoke1 * max(fr, 0.14) * 7.2, 2.0))
			* smoothstep(tail1, head1, fr) * (1.0 - smoothstep(head1 + 0.02, head1 + 0.09, fr));
		// Inner 10-ray turquoise crown (offset phase)
		float spoke2 = abs(sin(fa * 5.0 + 0.58));
		float head2 = mix(0.08, 0.62, ease);
		float tail2 = max(0.0, head2 - 0.34 * (1.0 - u * 0.35));
		float ray2 = exp(-pow(spoke2 * max(fr, 0.14) * 10.5, 2.0))
			* smoothstep(tail2, head2, fr) * (1.0 - smoothstep(head2, head2 + 0.055, fr));
		float tip2 = exp(-pow(spoke2 * max(fr, 0.14) * 8.5, 2.0)) * exp(-pow((fr - head2) / 0.068, 2.0));
		// Tight snappy core flash that clears rapidly (never a muddy orange haze!)
		float flash = exp(-r * r * 11.0) * pop * pop;
		float shock = exp(-pow((r - mix(0.18, 0.78, ease)) / 0.032, 2.0)) * pop * 0.85;
		float crown1 = clamp(ray1 + tip1 * 1.25, 0.0, 1.3) * fade;
		float crown2 = clamp(ray2 + tip2 * 1.20, 0.0, 1.3) * fade;
		float deep_halo = max(0.0, ray1_rim - ray1) * fade * 0.72;
		vec3 dark_red = vec3(0.45, 0.05, 0.12);
		col = mix(dark_red, hue, smoothstep(0.0, 0.4, crown1 + shock));
		col = mix(col, gold, clamp(crown1 * 0.85 + shock * 0.9, 0.0, 1.0));
		col = mix(col, teal, clamp(crown2 * 0.95, 0.0, 1.0));
		col = mix(col, core, clamp(flash * 1.2 + tip1 * fade * 0.78 + tip2 * fade * 0.65, 0.0, 1.0));
		alpha = clamp(max(deep_halo, max(max(crown1, crown2), max(flash, shock))), 0.0, 1.0) * edge_fade;
		if (!front_pass) alpha *= 0.74;
	} else if (s == 2) {
		// Three-beat concentric jade-gold-pearl acoustic burst
		float rr = mix(0.18, 0.82, ease);
		float segs = smoothstep(-0.15, 0.52, cos(ang * 3.0 + u * 5.2));
		float arc = exp(-pow((r - rr) / mix(0.085, 0.025, u), 2.0)) * segs * fade;
		float arc_in = exp(-pow((r - rr * 0.72) / mix(0.055, 0.018, u), 2.0)) * smoothstep(-0.15, 0.55, cos(ang * 3.0 - u * 4.5)) * fade;
		float flash = exp(-r * r * 7.2) * pop;
		col = mix(hue, gold, clamp(arc_in * 0.82, 0.0, 1.0));
		col = mix(col, core, clamp(flash * 0.92 + arc * 0.45, 0.0, 1.0));
		alpha = clamp(max(max(arc, arc_in * 0.9), flash), 0.0, 1.0) * edge_fade;
		if (!front_pass) alpha *= 0.72;
	} else {
		// Style 3: stylized soft dust / snow / ink puff cloud
		float n = vnoise(p * 3.8 + vec2(u * 1.8, -u * 2.2));
		float n2 = vnoise(p * 7.5 - vec2(u * 2.5, u * 1.4));
		float puff = (0.72 + 0.28 * n - 0.14 * n2) - r * mix(1.55, 0.98, ease);
		float body = smoothstep(-0.08, 0.18, puff) * (1.0 - smoothstep(0.32, 0.96, u));
		float top_lit = smoothstep(0.45, -0.45, p.y);
		col = mix(hue * 0.62, hue, top_lit * 0.65 + 0.35);
		col = mix(col, core, clamp(top_lit * 0.28, 0.0, 0.45));
		alpha = body * 0.78 * edge_fade;
	}

	COLOR = vec4(col, alpha);
}
