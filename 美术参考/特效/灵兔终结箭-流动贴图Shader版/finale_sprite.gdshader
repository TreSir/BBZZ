shader_type canvas_item;
render_mode unshaded;

// Strips baked outer dark halos from painted grayscale VFX particle textures
// (`star_flare.png`, `wind_shard.png`) and maps luminance into crisp cel-shaded
// colored glow with a luminous pearl-white core. Vertex COLOR drives tint & alpha.

uniform vec4 ink_color : source_color = vec4(0.031, 0.133, 0.149, 1.0);
uniform vec4 core_color : source_color = vec4(0.984, 1.0, 0.965, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = tex.r;
	// Drop the soft black outer halo baked into the grayscale mask alpha.
	float mask = smoothstep(0.20, 0.38, lum) * tex.a;
	if (mask < 0.01) discard;
	vec3 col = mix(ink_color.rgb, COLOR.rgb, smoothstep(0.20, 0.56, lum));
	col = mix(col, core_color.rgb, smoothstep(0.68, 0.93, lum));
	COLOR = vec4(col, mask * COLOR.a);
}
