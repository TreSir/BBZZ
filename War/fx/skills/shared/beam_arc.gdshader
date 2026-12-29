shader_type canvas_item;
render_mode unshaded;

// Reusable stretched beam / branching lightning / healing tether / ribbon trail shader.
// style 0: jagged flickering plasma lightning with animated fork filaments (owl bolt/chain)
// style 1: undulating jade-gold healing / sonic relay silk tether (lily bloom, frog resonate, wolf drain)
// style 2: blazing projectile ribbon trail (fireworks, comet, snowball, echo wake)
// style 3: sharp ink-vermilion / void speed stream (fox dash, marten blink)
// UV.x spans [0..1] start -> end, UV.y spans [-1..1] across beam width.
// COLOR.rgb = primary hue, COLOR.a = progress u in [0,1].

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
	float x = clamp(UV.x, 0.0, 1.0);
	float y = UV.y;
	float u = clamp(COLOR.a, 0.0, 1.0);
	float ends = smoothstep(0.0, 0.08, x) * (1.0 - smoothstep(0.92, 1.0, x));
	float fade = 1.0 - smoothstep(0.28, 0.98, u);
	vec3 hue = COLOR.rgb;
	vec3 core = vec3(1.0, 0.99, 0.94);
	int s = int(floor(style + 0.5));
	float alpha = 0.0;
	vec3 col = hue;

	if (s == 0) {
		// Jagged flickering plasma lightning + secondary arc filament
		float frame = floor(u * 16.0);
		float env = sin(x * 3.14159265);
		float jag = (vnoise(vec2(x * 13.0, frame * 3.7)) - 0.5) * 0.72 * env
			+ (vnoise(vec2(x * 29.0, frame * 7.1)) - 0.5) * 0.28 * env;
		float jag2 = (vnoise(vec2(x * 11.0 + 4.3, frame * 5.1)) - 0.5) * 0.92 * env;
		float d1 = abs(y - jag);
		float d2 = abs(y - jag2);
		float flicker = 0.75 + 0.25 * cos(u * 52.0);
		float corona = exp(-d1 * 4.5) * 0.55 * flicker;
		float sheath = exp(-d1 * 12.0);
		float white_c = exp(-d1 * 28.0);
		float fork = exp(-d2 * 22.0) * 0.65;
		vec3 ice = vec3(0.50, 0.96, 1.0);
		col = mix(hue, ice, clamp(fork * 0.8 + sheath * 0.35, 0.0, 1.0));
		col = mix(col, core, clamp(white_c * 1.15 + fork * 0.35, 0.0, 1.0));
		alpha = clamp(max(corona, max(sheath, fork)) * fade, 0.0, 1.0) * (1.0 - smoothstep(0.86, 1.0, abs(y)));
	} else if (s == 1) {
		// Smooth undulating silk tether (healing bloom / acoustic relay / soul drain)
		float wave = sin(x * 10.0 - u * 12.0) * 0.14 * sin(x * 3.14159265);
		float d = abs(y - wave);
		float sheath = exp(-pow(d / 0.36, 2.0)) * ends * fade;
		float inner = exp(-pow(d / 0.11, 2.0)) * ends * fade;
		float pulse = 0.55 + 0.45 * sin(x * 18.0 - u * 18.0);
		col = mix(hue, core, clamp(inner * (0.75 + 0.25 * pulse), 0.0, 1.0));
		alpha = clamp(max(sheath * 0.78, inner), 0.0, 1.0) * (1.0 - smoothstep(0.84, 1.0, abs(y)));
	} else if (s == 2) {
		// Blazing curved projectile ribbon trail (head at UV.x=1, tail fades to UV.x=0)
		float taper = pow(x, 0.65);
		float n = vnoise(vec2(x * 9.0 - u * 11.0, y * 4.5));
		float d = abs(y) / max(0.28 + 0.72 * taper, 0.2);
		float sheath = exp(-pow(d / 0.56, 2.0)) * taper * smoothstep(0.06, 0.65, n + x * 0.5);
		float inner = exp(-pow(d / 0.22, 2.0)) * taper;
		vec3 gold = vec3(1.0, 0.88, 0.38);
		col = mix(hue, gold, clamp(inner * 0.72, 0.0, 1.0));
		col = mix(col, core, clamp(pow(inner, 1.6) * 0.85, 0.0, 1.0));
		alpha = clamp(max(sheath * 0.86, inner), 0.0, 1.0) * (1.0 - smoothstep(0.86, 1.0, abs(y)));
	} else {
		// Style 3: sharp ink-vermilion / void speed stream
		float n = vnoise(vec2(x * 12.0 - u * 9.0, y * 5.0));
		float d = abs(y);
		float streak = exp(-pow(d / 0.38, 2.0)) * ends * smoothstep(0.18 + u * 0.4, 0.72, n + 0.35) * fade;
		float edge_s = exp(-pow(d / 0.12, 2.0)) * ends * fade;
		vec3 ink = hue * 0.18 + vec3(0.05, 0.02, 0.10);
		col = mix(ink, hue, smoothstep(0.2, 0.8, streak));
		col = mix(col, core, clamp(edge_s * 0.75, 0.0, 1.0));
		alpha = clamp(max(streak * 0.88, edge_s), 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, abs(y)));
	}

	COLOR = vec4(col, alpha);
}
