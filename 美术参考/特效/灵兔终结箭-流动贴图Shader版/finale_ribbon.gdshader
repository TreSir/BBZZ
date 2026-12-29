shader_type canvas_item;
render_mode unshaded;

// Phase 3 ("Frostgale Finale" — Fluid Whip-Warped Painted Ribbon Shader):
// Instead of sliding a flat rigid image horizontally, the ribbons physically:
//   1) Whip & coil with opposite-phase travelling sinusoidal S-wave displacement
//   2) Flow with turbulent fbm UV domain-warp at two decoupled scroll speeds
//   3) Shoot a fast specular energy pulse racing straight down the arrow wake
//   4) Pinch, break apart into drifting wisps, and evaporate dynamically after impact!

uniform sampler2D ribbon_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D shard_tex : source_color, filter_linear_mipmap, repeat_disable;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float arrow_head : hint_range(0.0, 1.2) = 0.0;
uniform float time_phase = 0.0;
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

void fragment() {
	float x = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float u = clamp(use_vertex_progress ? COLOR.a : progress, 0.0, 1.0);
	float head = use_vertex_progress ? (COLOR.r * 1.2) : arrow_head;
	float tp = use_vertex_progress ? (COLOR.g * 1.5) : time_phase;

	float edge_y = 1.0 - smoothstep(0.84, 0.99, abs(y));
	// Swept bow-shock front edge so ribbons taper backward cleanly behind the arrow tip
	// instead of terminating along a hard flat vertical wall!
	float front_edge = head - abs(y) * 0.22 - (vnoise(vec2(y * 7.0, tp * 8.0)) - 0.5) * 0.04;
	float behind = 1.0 - smoothstep(front_edge - 0.07, front_edge + 0.015, x);
	float muzzle_fade = smoothstep(0.0, 0.08, x);
	float env = 0.32 + 0.68 * sin(clamp(x, 0.0, 1.0) * 3.14159);

	// Turbulent domain warp that grows livelier as the wake unravels!
	float n_turb = vnoise(vec2(x * 8.0 - tp * 5.2, y * 4.2 + tp * 1.4)) - 0.5;
	float n_fine = vnoise(vec2(x * 18.0 - tp * 8.5, y * 7.5 - tp * 2.2)) - 0.5;
	float spread = mix(1.0, 1.45, smoothstep(0.25, 0.95, u));

	// Opposite-phase whipping S-waves physically bending both painted ribbon layers!
	float whip1 = sin(x * 12.0 - tp * 16.0) * 0.22 * env + n_turb * (0.28 + 0.35 * u);
	float whip2 = sin(x * 16.0 - tp * 21.0 + 2.6) * 0.26 * env - n_turb * (0.26 + 0.30 * u);

	// Fast UV advection with progressive vertical spreading as air disperses
	vec2 uv1 = vec2(x * 1.35 - tp * 2.85 + n_fine * 0.08, clamp((y + whip1) / (0.62 * spread) * 0.5 + 0.5, 0.0, 1.0));
	vec2 uv2 = vec2(x * 2.15 - tp * 4.10 + 0.43 - n_fine * 0.10, clamp((-y + whip2) / (0.52 * spread) * 0.5 + 0.5, 0.0, 1.0));
	vec4 rt1 = texture(ribbon_tex, uv1);
	vec4 rt2 = texture(ribbon_tex, uv2);

	// Organic dissolving breakup from muzzle toward target (wisps break apart cleanly!)
	float erode_front = smoothstep(0.14, 0.96, u) * 0.96;
	float breakup = vnoise(vec2(x * 11.0 - tp * 6.0, y * 6.0 + n_turb * 2.5));
	float wake_env = smoothstep(erode_front - 0.28, erode_front + 0.14, x + (breakup - 0.5) * 0.32)
		* (1.0 - smoothstep(0.74, 1.0, u));

	// Dynamic energy pulse racing rapidly down the ribbon wake!
	float pulse_x = fract(tp * 2.8);
	float pulse = exp(-pow((x - pulse_x) / 0.16, 2.0)) * 0.55 * (1.0 - u);

	float rib_v = max(rt1.r, rt2.r * 0.80) + pulse * 0.32;
	float rib_a = max(rt1.a, rt2.a * 0.68) * behind * muzzle_fade * wake_env
		* smoothstep(0.10 + u * 0.44, 0.58 + u * 0.22, breakup + 0.44 - u * 0.18);

	// Crisp quivering central core shaft fading quickly behind the dart
	float shaft_y = y + sin(x * 22.0 - tp * 24.0) * 0.015 * u;
	float shaft = exp(-pow(shaft_y / mix(0.036, 0.012, u), 2.0)) * behind * muzzle_fade * (1.0 - smoothstep(0.22, 0.78, u));

	// Living sleek piercing wind-shard spearhead (halo stripped + needle aspect!)
	float tip_vis = smoothstep(0.0, 0.04, head) * (1.0 - smoothstep(0.94, 1.06, head));
	float h_wob = sin(tp * 42.0) * 0.014;
	vec2 sh_uv = vec2((x - (head - 0.145)) / 0.16, (y + h_wob) * 2.15 + 0.5);
	vec4 sht = (sh_uv.x >= 0.0 && sh_uv.x <= 1.0 && sh_uv.y >= 0.0 && sh_uv.y <= 1.0)
		? texture(shard_tex, sh_uv) : vec4(0.0);
	float head_a = smoothstep(0.24, 0.42, sht.r) * sht.a * tip_vis;
	float head_v = sht.r;

	vec3 col = mix(ink_color.rgb, primary_color.rgb, smoothstep(0.08, 0.42, rib_v));
	col = mix(col, bright_color.rgb, smoothstep(0.40, 0.72, rib_v));
	col = mix(col, core_color.rgb, clamp(smoothstep(0.74, 0.94, rib_v) + shaft * 0.92, 0.0, 1.0));

	if (head_a > 0.01) {
		vec3 hcol = mix(primary_color.rgb, bright_color.rgb, smoothstep(0.26, 0.58, head_v));
		hcol = mix(hcol, accent_color.rgb, smoothstep(0.56, 0.80, head_v) * 0.50);
		hcol = mix(hcol, core_color.rgb, smoothstep(0.78, 0.96, head_v));
		col = mix(col, hcol, head_a);
	}

	float alpha = clamp(max(max(rib_a, shaft * 0.94), head_a), 0.0, 1.0) * edge_y;
	COLOR = vec4(col, alpha);
}
