shader_type canvas_item;
render_mode unshaded;

// Phase 1 ("Frostgale Finale" — Fluid Advected Painted-Brush Shader):
// Eliminates static-sticker feel via radial/polar UV advection, swirl domain-warp,
// staggered dual-phase pulse, and sharp sweeping sheen across the painted masks.

uniform sampler2D star_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ring_tex : source_color, filter_linear_mipmap, repeat_disable;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool use_vertex_progress = false;
uniform vec4 ink_color : source_color = vec4(0.031, 0.133, 0.149, 1.0);
uniform vec4 primary_color : source_color = vec4(0.071, 0.722, 0.604, 1.0);
uniform vec4 bright_color : source_color = vec4(0.427, 1.0, 0.863, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.847, 0.369, 1.0);
uniform vec4 core_color : source_color = vec4(0.984, 1.0, 0.965, 1.0);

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

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	float u = clamp(use_vertex_progress ? COLOR.a : progress, 0.0, 1.0);
	vec2 p = UV * 2.0 - 1.0;
	float edge_fade = 1.0 - smoothstep(0.84, 0.99, max(abs(p.x), abs(p.y)));
	float r = length(p);
	float ang = atan(p.y, p.x);

	// 1. Snappy star flash with subtle rotational whip + breathing rays (0.00..0.34)
	float star_life = smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.14, 0.34, u));
	float star_s = mix(0.24, 1.15, pow(smoothstep(0.0, 0.13, u), 0.7)) * mix(1.0, 0.45, smoothstep(0.13, 0.34, u));
	float s_rot = u * 1.4;
	vec2 sp = vec2(p.x * cos(s_rot) - p.y * sin(s_rot), p.x * sin(s_rot) + p.y * cos(s_rot));
	vec2 suv = (sp / max(star_s * 1.18, 0.1)) * 0.5 + 0.5;
	vec4 st_tex = (suv.x >= 0.0 && suv.x <= 1.0 && suv.y >= 0.0 && suv.y <= 1.0)
		? texture(star_tex, suv) : vec4(0.0);
	float st_mask = smoothstep(0.20, 0.38, st_tex.r) * st_tex.a * star_life;
	float star_v = st_tex.r * st_mask;

	// 2. Whipping V-chevron bow crest (>) with trailing turbulent fade (0.14..0.60)
	float chev_u = clamp((u - 0.14) / 0.46, 0.0, 1.0);
	float chev_life = smoothstep(0.0, 0.12, chev_u) * (1.0 - smoothstep(0.48, 0.98, chev_u));
	float chev_open = mix(0.12, 0.68, 1.0 - pow(1.0 - chev_u, 2.8));
	float chev_apex = mix(-0.04, 0.36, 1.0 - pow(1.0 - chev_u, 2.2));
	float warp_y = (vnoise(vec2(abs(p.y) * 9.0, chev_u * 10.0)) - 0.5) * 0.09 * chev_u;
	float d_v = min(
		seg_dist(p + vec2(warp_y, 0.0), vec2(chev_apex, 0.0), vec2(chev_apex - chev_open * 0.72, -chev_open)),
		seg_dist(p + vec2(warp_y, 0.0), vec2(chev_apex, 0.0), vec2(chev_apex - chev_open * 0.72, chev_open))
	);
	float chev_w = mix(0.075, 0.018, chev_u);
	float chev_erode = smoothstep(chev_u * 0.85 - 0.25, chev_u * 0.85 + 0.15, vnoise(vec2(p.y * 8.0, chev_u * 9.0)) + 0.32 * (1.0 - abs(p.y)));
	float chev_body = exp(-pow(d_v / chev_w, 2.0)) * chev_life * chev_erode;
	float chev_core = exp(-pow(d_v / (chev_w * 0.34), 2.0)) * chev_life * chev_erode;
	float chev_ink = exp(-pow((d_v - chev_w * 0.9) / (chev_w * 0.75), 2.0)) * chev_life * chev_erode * 0.55;

	// 3. Swirling inward-advected energy vortex (dual-phase polar warp on ring_tex!) (0.38..0.92)
	float ring_u = clamp((u - 0.38) / 0.54, 0.0, 1.0);
	float ring_life = smoothstep(0.0, 0.14, ring_u) * (1.0 - smoothstep(0.76, 1.0, ring_u));
	// Spiraling contraction pulls brushstrokes inward along vortex arms instead of rigid spin!
	float swirl_a = ang + (1.0 - r) * 2.2 - ring_u * 6.5;
	float n_flow = vnoise(vec2(swirl_a * 3.0, r * 6.0 + ring_u * 7.5)) - 0.5;
	float r_pull1 = mix(1.12, 0.24, pow(ring_u, 1.25));
	float r_pull2 = mix(0.86, 0.16, pow(clamp(ring_u + 0.14, 0.0, 1.0), 1.35));
	vec2 rp1 = vec2(cos(swirl_a + n_flow * 0.45), sin(swirl_a + n_flow * 0.45)) * (r / max(r_pull1, 0.12));
	vec2 rp2 = vec2(cos(swirl_a * 1.0 - 1.2), sin(swirl_a * 1.0 - 1.2)) * (r / max(r_pull2, 0.12));
	vec2 ruv1 = rp1 * 0.5 + 0.5;
	vec2 ruv2 = rp2 * 0.5 + 0.5;
	vec4 rg1 = (ruv1.x >= 0.0 && ruv1.x <= 1.0 && ruv1.y >= 0.0 && ruv1.y <= 1.0) ? texture(ring_tex, ruv1) : vec4(0.0);
	vec4 rg2 = (ruv2.x >= 0.0 && ruv2.x <= 1.0 && ruv2.y >= 0.0 && ruv2.y <= 1.0) ? texture(ring_tex, ruv2) : vec4(0.0);
	float vortex_a = max(rg1.a, rg2.a * 0.65) * ring_life * smoothstep(0.1, 0.7, vnoise(vec2(swirl_a * 4.0, r * 5.0 + ring_u * 6.0)) + 0.45);
	float vortex_v = max(rg1.r, rg2.r * 0.78);
	// Gathering bright core orb pulsing stronger right before firing
	float orb = exp(-r * r * mix(12.0, 26.0, ring_u)) * smoothstep(0.08, 0.90, ring_u) * ring_life * 1.15;

	// 4. Snappy cross-flash right before launch (0.76..1.00)
	float snap_u = clamp((u - 0.76) / 0.24, 0.0, 1.0);
	float snap_life = smoothstep(0.0, 0.18, snap_u) * (1.0 - smoothstep(0.55, 1.0, snap_u));
	float sn_rot = -0.35 + snap_u * 1.2;
	vec2 sp2 = vec2(p.x * cos(sn_rot) - p.y * sin(sn_rot), p.x * sin(sn_rot) + p.y * cos(sn_rot)) / 0.76 * 0.5 + 0.5;
	vec4 st2 = (sp2.x >= 0.0 && sp2.x <= 1.0 && sp2.y >= 0.0 && sp2.y <= 1.0) ? texture(star_tex, sp2) : vec4(0.0);
	float st2_mask = smoothstep(0.20, 0.38, st2.r) * st2.a * snap_life;
	float snap_v = st2.r * st2_mask * 1.2;

	float lum = clamp(max(star_v, max(chev_body * 0.95, max(vortex_v, max(orb, snap_v)))), 0.0, 1.0);
	float a_tot = clamp(max(st_mask, max(chev_body, max(chev_ink, max(vortex_a, max(orb * 0.85, st2_mask))))), 0.0, 1.0) * edge_fade;

	vec3 col = mix(ink_color.rgb, primary_color.rgb, smoothstep(0.08, 0.40, lum));
	col = mix(col, bright_color.rgb, smoothstep(0.38, 0.72, lum));
	col = mix(col, accent_color.rgb, smoothstep(0.58, 0.86, lum) * 0.42);
	col = mix(col, core_color.rgb, clamp(smoothstep(0.76, 0.98, lum) + chev_core * 0.95 + orb * 0.8, 0.0, 1.0));
	COLOR = vec4(col, a_tot);
}
