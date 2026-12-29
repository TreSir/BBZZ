shader_type canvas_item;
render_mode unshaded;

// Reusable 2.5D elemental eruption / crystal / flame / blossom / shard shader.
// style 0: faceted crystalline ice spire (yeti frost, mammoth stomp, deer lance)
// style 1: roaring curling magma-flame plume (yeti fury)
// style 2: foreshortened ascending helix wrap (lily bloom, shield ward)
// style 3: painted 6-petal lily blossom / 3-lobed lotus crest (lily bloom, frog drummer)
// style 4: faceted soaring crystal / ember / brass debris shard
// layer_mode: -1.0 back (cooler/dimmer behind target), +1.0 front (bright in front)
// UV in [-1..1] x [-1..1]. COLOR.rgb = hue, COLOR.a = progress u in [0,1].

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
	bool front_pass = layer_mode > 0.0;
	vec2 p = UV;
	float edge_fade = 1.0 - smoothstep(0.80, 0.99, max(abs(p.x), abs(p.y)));
	vec3 hue = COLOR.rgb;
	vec3 cool_back = mix(hue * 0.56, vec3(0.08, 0.25, 0.52), 0.35);
	vec3 base_hue = front_pass ? hue : cool_back;
	vec3 core = vec3(1.0, 0.99, 0.92);
	int s = int(floor(style + 0.5));
	float alpha = 0.0;
	vec3 col = base_hue;

	if (s == 0) {
		// Faceted crystalline ice spire rising from y=+0.92 to tip y=-0.92
		float life = smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.55, 0.98, u));
		float rise = 1.0 - pow(1.0 - min(1.0, u * 4.2), 3.0);
		float h = clamp((0.88 - p.y) / max(1.68 * rise, 0.08), 0.0, 1.2);
		float width = 0.58 * sin(clamp(h, 0.0, 1.0) * 2.2) * (1.0 - smoothstep(0.52, 1.0, h));
		float jag = abs(p.x) + 0.08 * sin(h * 11.0);
		float mask = (1.0 - smoothstep(width - 0.05, width + 0.04, jag)) * step(0.0, h) * (1.0 - smoothstep(0.95, 1.02, h));
		float facet = smoothstep(-0.14, 0.14, p.x - 0.08 * sin(h * 3.0));
		float ridge = exp(-abs(p.x + 0.06 * (1.0 - h)) * 18.0) * mask;
		float rim = smoothstep(width - 0.12, width - 0.01, jag) * mask;
		float tip_glint = exp(-length(vec2(p.x, p.y - (0.88 - 1.68 * rise))) * 8.5) * life;
		vec3 dark_f = mix(vec3(0.06, 0.14, 0.42), base_hue * 0.42, 0.5);
		vec3 lit_f = mix(base_hue, vec3(0.76, 0.99, 1.0), 0.58);
		col = mix(lit_f, dark_f, facet * 0.65);
		col = mix(col, core, clamp(ridge * 0.88 + rim * 0.45 + tip_glint, 0.0, 1.0));
		alpha = clamp(max(mask * life, tip_glint * 0.85), 0.0, 1.0) * edge_fade;
		if (!front_pass) alpha *= 0.86;
	} else if (s == 1) {
		// Roaring curling magma flame plume rising from y=+0.88 to y=-0.92
		float life = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.45, 0.98, u));
		float h = clamp((0.88 - p.y) / 1.72, 0.0, 1.0);
		float sway = sin(h * 5.8 - u * 11.0) * 0.18 * h;
		float n = vnoise(vec2((p.x - sway) * 5.2, h * 4.5 - u * 7.5));
		float n2 = vnoise(vec2((p.x - sway) * 10.0, h * 9.0 - u * 12.0));
		float shape = (0.58 * (1.0 - pow(h, 1.15)) + 0.16 * (n - 0.35) + 0.08 * (n2 - 0.5)) - abs(p.x - sway);
		float body = smoothstep(-0.04, 0.07, shape);
		float hot = smoothstep(0.10, 0.34, shape) * (1.0 - h * 0.55);
		float white_core = smoothstep(0.24, 0.46, shape) * (1.0 - h * 0.72);
		vec3 deep_red = vec3(0.58, 0.05, 0.07);
		vec3 fire = mix(vec3(1.0, 0.34, 0.06), hue, 0.35);
		vec3 gold = vec3(1.0, 0.84, 0.24);
		col = mix(deep_red, fire, smoothstep(0.0, 0.18, shape));
		col = mix(col, gold, clamp(hot, 0.0, 1.0));
		col = mix(col, core, clamp(white_core, 0.0, 1.0));
		alpha = body * life * smoothstep(0.0, 0.12, h) * edge_fade;
		if (!front_pass) alpha *= 0.82;
	} else if (s == 2) {
		// Foreshortened ascending helical ribbon wrapping behind & in front of actor!
		float life = smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.56, 0.98, u));
		float y_pos = p.y - mix(0.66, -0.60, u);
		float curve = sin(p.x * 2.1 + u * 5.6) * 0.18;
		float dy = abs(y_pos - curve);
		float rx = 1.0 - smoothstep(0.58, 0.97, abs(p.x));
		float band = exp(-pow(dy / mix(0.21, 0.085, u), 2.0)) * rx * life;
		float inner = exp(-pow(dy / 0.055, 2.0)) * rx * life;
		float depth = front_pass
			? smoothstep(-0.20, 0.16, cos(p.x * 2.1 + u * 5.6))
			: smoothstep(0.20, -0.16, cos(p.x * 2.1 + u * 5.6));
		col = mix(base_hue, vec3(1.0, 0.92, 0.56), clamp(band * 0.35, 0.0, 0.5));
		col = mix(col, core, clamp(inner * 0.95, 0.0, 1.0));
		alpha = clamp(band * depth * (front_pass ? 1.08 : 0.78), 0.0, 1.0) * edge_fade;
	} else if (s == 3) {
		// Elegant pointed 6-petal pearl-ivory & jade-gold lily blossom (crisp on snow & meadow!)
		float life = smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.62, 0.99, u));
		float bloom = 0.42 + 0.58 * smoothstep(0.0, 0.40, u);
		float r = length(p) / max(bloom, 0.2);
		float ang = atan(p.y, p.x) + u * 0.65;
		// Sharper tapering lily petals instead of round clover lobes
		float lobe = pow(abs(cos(ang * 3.0)), 1.65);
		float petal = 0.18 + 0.68 * lobe;
		float body = 1.0 - smoothstep(petal - 0.05, petal + 0.03, r);
		float rim = exp(-pow((r - petal) / 0.05, 2.0)) * smoothstep(0.18, 0.42, r);
		float vein = exp(-abs(sin(ang * 3.0)) * 12.0) * (1.0 - smoothstep(0.06, petal * 0.92, r));
		float center = exp(-r * r * 26.0);
		float glow = exp(-r * r * 3.4) * 0.52;
		vec3 gold = vec3(1.0, 0.84, 0.28);
		vec3 deep_rim = base_hue * 0.45 + vec3(0.0, 0.18, 0.14);
		col = mix(base_hue, vec3(0.98, 1.0, 0.94), clamp(smoothstep(0.16, 0.62, r / max(petal, 0.2)) * 0.92 + vein * 0.65, 0.0, 1.0));
		col = mix(col, deep_rim, clamp(rim * 0.42 * (1.0 - center), 0.0, 0.45));
		col = mix(col, gold, clamp(center * 1.25 + smoothstep(0.72, 0.98, r / max(petal, 0.2)) * 0.22, 0.0, 1.0));
		alpha = clamp(max(body * 0.98, max(rim * 0.9, glow)) * life, 0.0, 1.0) * edge_fade;
	} else {
		// Style 4: soaring faceted crystal / ember / brass debris shard
		float life = smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.60, 0.99, u));
		float d = abs(p.x) * 0.92 + abs(p.y) * 1.85;
		float body = 1.0 - smoothstep(0.76, 0.88, d);
		float glow = exp(-max(0.0, d - 0.72) * 6.5) * 0.52;
		float top_lit = smoothstep(0.1, -0.3, p.y);
		col = mix(base_hue * 0.62, base_hue, smoothstep(-0.6, 0.4, p.x));
		col = mix(col, core, clamp(top_lit * 0.68 + smoothstep(0.45, 0.9, p.x) * 0.52, 0.0, 1.0));
		alpha = clamp(max(body, glow) * life, 0.0, 1.0) * edge_fade;
		if (!front_pass) alpha *= 0.80;
	}

	COLOR = vec4(col, alpha);
}
