shader_type canvas_item;
render_mode unshaded;

// TEXTURE is the shared transparent steel rim. Paint and badges stay in color on disk.
uniform sampler2D scenes : source_color, filter_linear_mipmap;
uniform sampler2D badges : source_color, filter_linear_mipmap;
uniform int column = 0;
uniform bool locked = false;
uniform float focus = 0.0;

vec3 mode_color(vec3 rgb) {
	if (!locked) return rgb;
	float gray = dot(rgb, vec3(0.299, 0.587, 0.114));
	return vec3(gray * 0.87);
}

void fragment() {
	vec2 uv = vec2(UV.x, (UV.y - 0.055) / 0.945);
	vec4 frame = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	// The backdrop extends under the bevel but stays inside all four cut corners.
	vec2 d = abs(uv - vec2(0.5, 0.51));
	float edge = max(d.x - (uv.y > 0.73 ? 0.405 : 0.43), d.y - 0.43);
	edge = max(edge, d.x + 1.4*d.y - 0.90);
	vec2 art_uv = clamp((uv - vec2(0.09,0.075)) / vec2(0.82,0.80),vec2(0.006),vec2(0.994));
	art_uv.x = (float(column) + art_uv.x) / 3.0;
	vec3 paint = mode_color(texture(scenes, art_uv).rgb);
	paint = mix(paint, vec3(0.064,0.098,0.175), smoothstep(0.46,0.70,uv.y));
	frame.rgb *= mix(vec3(1.0),vec3(0.72,1.60,1.95),focus);
	vec4 color = vec4(mix(paint, frame.rgb, frame.a), max(frame.a,1.0-step(0.0,edge)));
	vec2 badge_uv = (UV - vec2(0.365,0.0)) / vec2(0.27,0.19);
	badge_uv = clamp(badge_uv,vec2(0.0),vec2(1.0));
	badge_uv.x = (badge_uv.x * 680.0 + float(column) * 706.0 + 38.0) / 2172.0;
	vec4 badge = texture(badges, badge_uv);
	color.rgb = mix(color.rgb, mode_color(badge.rgb), badge.a);
	color.a = max(color.a,badge.a);
	COLOR = color;
}
