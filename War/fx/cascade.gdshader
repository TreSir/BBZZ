shader_type canvas_item;
global uniform float battle_clock;

void fragment() {
	// Confine the descending glints to the turquoise waterfall below the bridge.
	vec3 c = COLOR.rgb;
	float stream = smoothstep(.13,.33,c.g-c.r)*smoothstep(.70,.78,UV.y);
	float ripples = sin(UV.y*69.0 - battle_clock*5.4 + 2.1*sin(UV.x*165.0));
	c += vec3(.13,.09,.06)*stream*pow(max(ripples,0.),3.);
	float mist = smoothstep(.58,1.,UV.y);
	COLOR.rgb = mix(c,vec3(.78,.81,1.),.09+.29*mist);
}
