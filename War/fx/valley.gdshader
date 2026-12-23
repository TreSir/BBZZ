shader_type canvas_item;
global uniform float battle_clock;
uniform float afternoon = 0.0;
uniform bool orchard = false;
void fragment() {
	vec2 pos = UV;
	float t = battle_clock;
	float water = smoothstep(.676,.70,pos.y)*(1.-smoothstep(.725,.744,pos.y));
	float ripple = sin(pos.y*397.+t*1.6+sin(pos.x*41.+t)) + sin(pos.x*62.+pos.y*147.-t);
	pos.x += water*.002*ripple;
	vec3 c = texture(TEXTURE,pos).rgb;
	if (orchard && pos.x > .746 && pos.x < .882 && pos.y > .303 && pos.y < .64) {
		float falls = smoothstep(.08,.38,c.b-c.r) * smoothstep(.52,.81,c.g);
		float streak = sin(pos.y*155. - t*7. + sin(pos.x*270.)*3.);
		c += vec3(.107,.078,.06) * falls * streak;
	}
	c += vec3(.26,.22,.14)*water*smoothstep(1.35,1.92,ripple);
	c = mix(c,vec3(.85,.935,1.),.085);
	c = mix(c, c*vec3(1.06,.91,.88)+vec3(.055,.006,.034),afternoon);
	COLOR = vec4(c,1.);
}
