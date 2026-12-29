shader_type canvas_item;
// Reusable vertex-wave + silk-sheen cloth shader for capes, ribbons, scarves,
// skirts, and banners. Driven by AnimationPlayer `flow_phase` (so offline
// baking, seeking, pause, and 0.35x/2x speed all stay frame-exact), with an
// optional `clock_weight` hook into the global `battle_clock` for live props.

global uniform float battle_clock;

uniform float flow_phase = 0.0;
uniform float clock_weight = 0.0;
uniform float clock_speed = 6.0;

// Pinning & UV coordinates in normalized texture space [0..1]
uniform vec2 uv_origin = vec2(0.637, 0.310);
uniform vec2 uv_span = vec2(0.240, 0.300);
uniform vec2 pin_axis = vec2(-0.34, 0.94);
uniform float pin_start = 0.08;
uniform float pin_end = 0.92;
uniform float pin_power = 1.35;

// Separate motion on forked tails (0.0 for single-sheet ribbons/skirts).
// When fork_uv_y >= 0.0, split across horizontal bands (two tails streaming left/right).
uniform float fork_uv_x = 0.575;
uniform float fork_uv_y = -1.0;
uniform float fork_skew = 0.25;
uniform float fork_spread = 0.05;
uniform float fork_phase = 0.0;

// Wave amplitudes & spatial frequency (local polygon pixels)
uniform float flow_amp = 15.0;
uniform float flutter_amp = 6.5;
uniform float wave_freq = 5.4;
uniform float wind_push = 0.0;
uniform float wind_lift = 0.0;
uniform vec2 flow_dir = vec2(-0.96, 0.28);

// Travelling silk highlight & trough darkening synchronized to the cloth wave
uniform float sheen_strength = 0.16;
uniform float shadow_strength = 0.14;
uniform vec4 sheen_color : source_color = vec4(0.84, 1.0, 0.72, 1.0);

varying float v_crest;
varying float v_pin;

void vertex() {
	vec2 rel = (UV - uv_origin) / max(uv_span, vec2(0.001));
	float along = max(0.0, dot(rel, normalize(pin_axis)));
	float across = dot(rel, vec2(-pin_axis.y, pin_axis.x));
	float pin = pow(smoothstep(pin_start, pin_end, along), pin_power);

	float fork_coord = (fork_uv_y >= 0.0)
		? ((UV.y - fork_uv_y) + fork_skew * (UV.x - uv_origin.x))
		: ((UV.x - fork_uv_x) + fork_skew * (UV.y - uv_origin.y));
	float fork_side = smoothstep(-fork_spread, fork_spread, fork_coord);
	float phase = flow_phase + battle_clock * clock_speed * clock_weight + fork_side * fork_phase;

	// Primary traveling billow wave + higher-frequency edge flutter
	float main_wave = sin(phase - along * wave_freq + across * 1.15);
	float sub_wave = sin(phase * 2.0 - along * (wave_freq * 1.65) - across * 1.85);
	float ripple = main_wave * flow_amp + sub_wave * flutter_amp;

	// Blend along-direction billowing and perpendicular cross-wave sway
	vec2 d_main = normalize(flow_dir);
	vec2 d_perp = vec2(-d_main.y, d_main.x);

	vec2 disp = d_perp * ripple;
	disp += d_main * (wind_push + main_wave * (flow_amp * 0.42) + sub_wave * (flutter_amp * 0.32));
	disp.y -= wind_lift * (0.55 + 0.45 * along);

	// Extra edge shear makes swallowtail tips curl organically
	disp += d_main * (across * fork_phase * 2.2 * sin(phase * 1.0 - along * 3.8));

	VERTEX += disp * pin;
	v_crest = main_wave * 0.72 + sub_wave * 0.28;
	v_pin = pin;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	float crest = smoothstep(-0.15, 0.95, v_crest) * v_pin;
	float trough = smoothstep(0.10, -0.95, v_crest) * v_pin;
	vec3 col = tex.rgb;
	col = mix(col, col * (1.0 - shadow_strength), trough);
	col += sheen_color.rgb * sheen_strength * crest * tex.a;
	COLOR = vec4(col, tex.a);
}
