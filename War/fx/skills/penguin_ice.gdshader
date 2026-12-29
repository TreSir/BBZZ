shader_type canvas_item;
render_mode unshaded;

// The texture is a painted sheet. Reconstruct radial coordinates around the
// original pool in pixel space before the world-space perspective squash.
uniform float phase : hint_range(0.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.60;
uniform float freeze_time : hint_range(0.02, 0.3) = 0.105;
uniform vec4 frost_color : source_color = vec4(0.48,0.94,1.0,1.0);

void fragment() {
	vec2 p = (UV/TEXTURE_PIXEL_SIZE-vec2(316.0,300.0))/vec2(244.0,237.0);
	float rad = length(p);
	vec4 art = texture(TEXTURE,UV);
	float shard = smoothstep(0.53,0.94,art.g);
	float radius = (1.0-pow(1.0-smoothstep(-0.01,freeze_time,phase),2.0))*1.28;
	float ice = rad-0.072*shard+0.012*sin(27.0*p.x-19.0*p.y);
	float edge = 1.0 - smoothstep(0.0,0.13,abs(radius-ice));
	float coverage = 1.0 - smoothstep(radius-0.086,radius,ice);
	float thaw = smoothstep(0.84,1.0,phase);
	coverage *= 1.0-smoothstep(0.0,0.15,thaw*1.18-rad+0.038*shard);
	float rim = smoothstep(0.74,1.0,rad);
	float sweep = 1.0-smoothstep(0.02,0.29,abs(sin(2.5*p.x+1.2*p.y-phase*12.0)));
	vec3 color = art.rgb+frost_color.rgb*(edge*0.85+shard*sweep*0.9+rim*0.23);
	float alpha = clamp(opacity+rim*0.22+shard*0.18+edge*0.36,0.0,1.0)*coverage;
	COLOR = vec4(color,art.a*alpha);
}
