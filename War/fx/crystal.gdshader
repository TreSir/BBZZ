shader_type canvas_item;
global uniform float battle_clock;
uniform float enemy = 0.;
uniform float hit = 0.;
uniform float discharge = 0.;
void fragment() {
	vec3 c = COLOR.rgb;
	float blue = smoothstep(.18, .52, c.b - c.r);
	float core = 1. - smoothstep(.46,.56,UV.y);
	float team_color = mix(blue, smoothstep(.04,.28,c.b-c.r),core);
	vec3 hot = vec3(c.b,c.g*.47+c.r*.43,c.r*.66+.08*c.g);
	c = mix(c, hot, enemy*team_color);
	c += mix(vec3(.08,.61,1.),vec3(1.,.19,.06),enemy)*core*(.10+.095*sin(battle_clock*2.9)+discharge);
	COLOR.rgb = mix(c,vec3(1.),hit*.68);
}
