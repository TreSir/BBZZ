shader_type canvas_item;
render_mode unshaded, skip_vertex_transform;
#include "res://fx/daylight.gdshaderinc"
uniform float softness = 1.;
varying float height;
varying float sun;
varying float opacity;

void vertex() {
	vec2 foot = MODEL_MATRIX[3].xy;
	vec2 p = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
	opacity = COLOR.a;
	height = foot.y - p.y;
	VERTEX = vec2(p.x,foot.y) + height * cast_direction();
	sun = sunlight(foot + vec2(battle_pan,0.));
}

void fragment() {
	// Penumbra grows with distance from the feet. Sample inside the source frame.
	float penumbra = smoothstep(0.,105.,height);
	vec2 dx = dFdx(UV)*softness*(.88+penumbra*1.84);
	vec2 dy = dFdy(UV)*softness*(.48+penumbra*.68);
	float mask = texture(TEXTURE,UV).a*.24 + .19*(
		texture(TEXTURE,UV+dx).a+texture(TEXTURE,UV-dx).a+
		texture(TEXTURE,UV+dy).a+texture(TEXTURE,UV-dy).a);
	vec3 ink = meadow_phase < 0. ? vec3(.116,.174,.45) : vec3(.032,.102,.125);
	if(realm_light>.5) ink=realm_light>1.5 ? vec3(.17,.22,.41) : vec3(.101,.038,.096);
	COLOR = vec4(ink, opacity * mask * (.14+.235*sun) * (1.-penumbra*.29));
}
