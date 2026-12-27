shader_type canvas_item;
render_mode unshaded;

uniform float side = 1.0;

varying vec4 tint;
void vertex(){ tint=COLOR; }
void fragment() {
	// Atlas UVs. Anchor the wood at the edge and let the tips lag behind.
	vec2 q = vec2(side>0.0 ? UV.x : 1.0-UV.x, UV.y);
	float t = TIME*1.63 - side*3.7*q.x - q.y*4.1;
	float gust = sin(t) + .38*sin(t*1.67+side) + .16*sin(3.5*t+q.x*28.);
	float reach = smoothstep(.03,.42,q.y);
	vec2 v = UV + vec2(.0056*gust*reach,.0034*side*(gust+.4*cos(t*1.2))*(q.x+reach));
	v = clamp(v,vec2(side>0.0 ? .001:.501,.001),vec2(side>0.0 ? .499:.999,.568));
	COLOR = texture(TEXTURE,v)*tint;
}
