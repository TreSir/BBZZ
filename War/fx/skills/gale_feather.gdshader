shader_type canvas_item;
render_mode unshaded;

// Original tumbling wind-blade plume shader for detached flying feathers.
// Unlike static attached wings, each quad flies independently along the gale
// wake, spinning and eroding cleanly from quill to golden tip.
//
// UV.x: 0 (quill) -> 1 (razor tip)
// UV.y: -1 .. +1 (across blade width)
// COLOR.rgb: feather base hue
// COLOR.a: local life progress in [0, 1]

uniform float sheen_power : hint_range(0.5, 4.0) = 1.8;
uniform vec4 tip_gold : source_color = vec4(1.0, 0.84, 0.30, 1.0);
uniform vec4 ink_rim : source_color = vec4(0.03, 0.20, 0.25, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float t = clamp(UV.x, 0.0, 1.0);
	float u = clamp(COLOR.a, 0.0, 1.0);

	// Sleek asymmetric crescent blade feather silhouette (sleek & aerodynamic!)
	float spine = 0.16 * sin(t * 3.14159) + 0.08 * t;
	float y = UV.y - spine;
	float hw = 0.52 * smoothstep(0.0, 0.20, t) * pow(max(0.0, 1.0 - smoothstep(0.32, 0.99, t)), 0.85);
	float slit = 0.07 * sin(t * 22.0) * smoothstep(0.25, 0.55, t) * (1.0 - smoothstep(0.75, 0.96, t));
	hw = max(0.0, hw - abs(slit) * smoothstep(0.45, 0.9, abs(y) / max(hw, 0.04)));

	float d = abs(y) - hw;
	float body = 1.0 - smoothstep(-0.04, 0.03, d);
	float rim = (1.0 - smoothstep(-0.08, 0.02, d)) * smoothstep(-0.18, -0.02, d);
	float glow = exp(-max(0.0, d) * 8.5) * smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.9, 1.0, t));

	// Glossy diagonal razor-sheen running across the feather
	float quill = (1.0 - smoothstep(0.0, mix(0.08, 0.02, t), abs(y))) * (1.0 - smoothstep(0.90, 1.0, t));
	float sweep = exp(-pow((t - (u * 1.45 - 0.15)) * 4.2, 2.0));
	float noise_e = hash(floor(vec2(t * 10.0, y * 8.0)));
	float erode = smoothstep(u * 1.25 - 0.35, u * 1.25 - 0.05, t + (noise_e - 0.5) * 0.22);
	float life = smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.68, 1.0, u));

	vec3 col = mix(COLOR.rgb * 0.52, COLOR.rgb, smoothstep(-0.45, 0.55, y));
	col = mix(col, tip_gold.rgb, smoothstep(0.55, 0.96, t) * 0.85);
	col = mix(col, vec3(1.0, 0.99, 0.86), clamp(quill * 0.88 + pow(sweep, sheen_power) * 0.72, 0.0, 1.0));
	col = mix(col, ink_rim.rgb, rim * 0.42 * (1.0 - sweep * 0.6));

	float a_body = body * erode * life;
	float a_glow = glow * 0.34 * life;
	float out_a = clamp(max(a_body, a_glow), 0.0, 1.0);
	COLOR = vec4(mix(tip_gold.rgb * 0.4 + COLOR.rgb * 0.6, col, smoothstep(0.0, 0.45, a_body)), out_a);
}
