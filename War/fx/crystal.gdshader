shader_type canvas_item;
global uniform float battle_clock;
uniform float enemy = 0.;
uniform float hit = 0.;
uniform float discharge = 0.;
void fragment() {
	vec3 c = COLOR.rgb;
	float sky = smoothstep(.03, .32, c.b - c.r);
	float core = 1.-smoothstep(.39,.52,UV.y);
	vec3 hot = vec3(max(c.b,c.r),c.g*.48+c.r*.22,c.r*.42+.14*c.g);
	c = mix(c, hot, enemy*sky);
	c += mix(vec3(.08,.61,1.),vec3(1.,.19,.06),enemy)*core*(.14+.12*sin(battle_clock*2.9)+discharge);
	COLOR.rgb = mix(c,vec3(1.),hit*.68);
}