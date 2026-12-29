shader_type canvas_item;
render_mode unshaded;

// Reusable perspective ground-plane VFX shader (always rendered in ground_fx UNDER actors!).
// style 0: seismic radial fissures + double shock rings (yeti frost/fury, mammoth stomp)
// style 1: void phase-rift swirling portal (marten blink)
// style 2: lily-of-the-valley botanical rune circle + petal arcs (lily sheep bloom)
// style 3: concentric acoustic lotus ripples (frog drummer resonate)
// style 4: celestial star-rune sigil / firework scorch ring (owl cast, panda fireworks/bounce)
// style 5: directional frost wake / powder puff shock ring (deer lance, mouse snowball, icebreak, goat bash)
// UV in [-1..1] x [-1..1]. COLOR.rgb = primary hue, COLOR.a = progress u in [0,1].

uniform float style = 0.0;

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
	float ease = 1.0 - pow(1.0 - min(1.0, u * 1.9), 3.0);
	float fade = 1.0 - smoothstep(0.32, 0.98, u);
	float burst = 1.0 - smoothstep(0.04, 0.42, u);
	vec2 p = UV;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float edge_fade = 1.0 - smoothstep(0.76, 0.99, max(abs(p.x), abs(p.y)));
	vec3 hue = COLOR.rgb;
	vec3 deep = hue * 0.24 + vec3(0.04, 0.04, 0.12);
	vec3 core = vec3(1.0, 0.98, 0.88);
	vec3 gold = vec3(1.0, 0.83, 0.36);

	float a = 0.0;
	float rim = 0.0;
	float glow = 0.0;
	float dark = 0.0;
	int s = int(floor(style + 0.5));

	if (s == 0) {
		// Seismic ground fissures + dual expanding shock rings
		float rays = 9.0;
		float sector = ang * rays / 6.2831853 + 0.5;
		float id = floor(sector);
		float zig = sin(r * 16.0 + id * 3.7) * 0.11 + cos(r * 29.0 - id * 5.3) * 0.05;
		float crack_d = abs(fract(sector) - 0.5 + zig) / (rays / 6.2831853);
		float reach = (0.48 + 0.44 * hash21(vec2(id, 4.1))) * ease;
		float crack = exp(-pow(crack_d / max(0.022 / max(r, 0.2), 0.015), 2.0))
			* smoothstep(0.04, 0.14, r) * (1.0 - smoothstep(reach - 0.10, reach, r)) * fade;
		float crack_dark = exp(-pow(crack_d / max(0.055 / max(r, 0.2), 0.032), 2.0))
			* smoothstep(0.04, 0.14, r) * (1.0 - smoothstep(reach - 0.08, reach + 0.02, r)) * fade;
		float r1 = exp(-pow((r - mix(0.14, 0.88, ease)) / mix(0.075, 0.024, u), 2.0)) * fade;
		float u2 = clamp((u - 0.12) * 1.45, 0.0, 1.0);
		float e2 = 1.0 - pow(1.0 - u2, 3.0);
		float r2 = exp(-pow((r - mix(0.10, 0.72, e2)) / mix(0.055, 0.018, u2), 2.0)) * (1.0 - smoothstep(0.25, 0.98, u2)) * step(0.01, u2);
		float center_glow = exp(-r * r * 5.2) * burst * 0.88;
		dark = max(crack_dark * 0.72, exp(-r * r * 3.8) * fade * 0.36);
		rim = clamp(max(crack, max(r1, r2 * 0.88)), 0.0, 1.0);
		glow = clamp(center_glow + r1 * 0.55 + crack * 0.65, 0.0, 1.0);
		a = max(dark, max(rim, glow));
	} else if (s == 1) {
		// Swirling violet void phase-rift portal
		float swirl = vnoise(vec2(ang * 3.0 - u * 8.0, r * 7.5 - u * 5.0));
		float hole = exp(-r * r * 8.5) * fade;
		float ring = exp(-pow((r - mix(0.24, 0.76, ease)) / mix(0.085, 0.032, u), 2.0))
			* smoothstep(0.12, 0.78, swirl + 0.35) * fade;
		float spin_arc = sin(ang * 3.0 + r * 6.0 - u * 11.0);
		float ribbons = smoothstep(0.45, 0.92, spin_arc) * exp(-pow((r - mix(0.32, 0.68, ease)) / 0.14, 2.0)) * fade;
		dark = hole * 0.92;
		rim = clamp(max(ring, ribbons * 0.85), 0.0, 1.0);
		glow = ring * 0.55;
		a = max(dark, max(rim, glow));
	} else if (s == 2) {
		// Botanical lily-of-the-valley rune circle
		float petal = 0.58 + 0.16 * cos(ang * 6.0 + u * 2.2);
		float r_outer = exp(-pow((r - mix(0.36, 0.80, ease)) / 0.032, 2.0)) * fade;
		float r_petal = exp(-pow((r - petal * (0.45 + 0.42 * ease)) / 0.025, 2.0)) * fade;
		float r_inner = exp(-pow((r - 0.34 * (0.5 + 0.5 * ease)) / 0.024, 2.0)) * fade;
		float arc_seg = smoothstep(0.1, 0.55, cos(ang * 4.0 - u * 3.8));
		float floor_g = exp(-r * r * 3.6) * fade * 0.52;
		rim = clamp(max(r_outer * (0.55 + 0.45 * arc_seg), max(r_petal * 0.85, r_inner * 0.75)), 0.0, 1.0);
		glow = clamp(floor_g + r_petal * 0.52, 0.0, 1.0);
		a = clamp(max(rim, glow), 0.0, 0.92);
	} else if (s == 3) {
		// Concentric acoustic lotus ripples (triple wave!)
		float waves = 0.0;
		for (int i = 0; i < 3; i++) {
			float lu = clamp((u - float(i) * 0.14) * 1.32, 0.0, 1.0);
			if (lu <= 0.0 || lu >= 0.99) continue;
			float le = 1.0 - pow(1.0 - lu, 3.0);
			float lf = 1.0 - smoothstep(0.24, 0.98, lu);
			float rr = mix(0.14, 0.88, le);
			float w = mix(0.055, 0.018, lu);
			waves = max(waves, exp(-pow((r - rr) / w, 2.0)) * lf * (i == 1 ? 0.95 : 0.78));
		}
		float segs = smoothstep(-0.2, 0.55, cos(ang * 3.0 + u * 4.2));
		float center_g = exp(-r * r * 5.0) * fade * 0.46;
		rim = clamp(waves * (0.65 + 0.35 * segs), 0.0, 1.0);
		glow = clamp(center_g + waves * 0.42 * segs, 0.0, 1.0);
		a = max(rim, glow);
	} else if (s == 4) {
		// Celestial star sigil / scorch shockwave ring
		float star_r = 0.54 + 0.22 * abs(cos(ang * 3.0 + u * 1.8));
		float sigil = exp(-pow((r - star_r * mix(0.65, 1.0, ease)) / 0.024, 2.0)) * fade;
		float outer = exp(-pow((r - mix(0.18, 0.88, ease)) / mix(0.068, 0.022, u), 2.0)) * fade;
		float floor_g = exp(-r * r * 3.8) * fade * 0.58;
		float ember = vnoise(vec2(ang * 4.5 + u * 3.0, r * 6.5));
		rim = clamp(max(outer * smoothstep(0.12, 0.65, ember + 0.38), sigil * 0.82), 0.0, 1.0);
		glow = clamp(floor_g + outer * 0.5, 0.0, 1.0);
		a = max(rim, glow);
	} else {
		// Style 5: directional frost wake / powder puff / bastion floor pulse
		float n = vnoise(vec2(ang * 3.2 + u * 4.5, r * 5.5));
		float ring = exp(-pow((r - mix(0.15, 0.84, ease)) / mix(0.08, 0.025, u), 2.0))
			* smoothstep(0.18, 0.72, n + 0.38) * fade;
		float wake_x = p.x - mix(-0.3, 0.15, ease);
		float wake = exp(-pow(p.y / max(0.14 + max(0.0, wake_x) * 0.52, 0.1), 2.0))
			* smoothstep(-0.22, 0.05, wake_x) * (1.0 - smoothstep(0.28, 0.90, wake_x)) * fade * 0.52;
		float floor_g = exp(-r * r * 4.8) * burst * 0.58;
		rim = clamp(max(ring, wake), 0.0, 1.0);
		glow = clamp(floor_g + wake * 0.45, 0.0, 1.0);
		a = clamp(max(rim, glow), 0.0, 0.78);
	}

	vec3 col = mix(hue, deep, clamp(dark * (1.0 - rim * 0.75), 0.0, 0.92));
	vec3 accent = (s == 2 || s == 3 || s == 4) ? gold : core;
	col = mix(col, accent, clamp(rim * 0.52, 0.0, 0.7));
	col = mix(col, core, clamp(glow * 0.55, 0.0, 0.82));
	COLOR = vec4(col, clamp(a, 0.0, 1.0) * edge_fade);
}
