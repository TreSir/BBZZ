shader_type canvas_item;
global uniform float battle_clock;

uniform bool ice_light = true;
void fragment() {
	// Confine the descending glints to the turquoise waterfall below the bridge.
	vec3 c = COLOR.rgb;
	float stream = smoothstep(.13,.33,c.g-c.r)*smoothstep(.70,.78,UV.y);
	float ripples = sin(UV.y*69.0 - battle_clock*5.4 + 2.1*sin(UV.x*165.0));
	c += vec3(.13,.09,.06)*stream*pow(max(ripples,0.),3.);
	if (ice_light && UV.y>.60) {
		// Catch the glacier and the lip of the falls, never the stonework.
		float ice=smoothstep(.055,.24,c.b-c.r)*smoothstep(.42,.83,c.g);
		float sweep=fract(UV.x*.82+UV.y*.14-battle_clock*.094);
		float streak=1.-smoothstep(.0,.096,abs(sweep-.51));
		float glint=pow(max(0.,sin(UV.x*371.+UV.y*39.+battle_clock*2.)),12.);
		float ripple=pow(max(0.,sin(287.*UV.y+4.*sin(UV.x*55.)-battle_clock*1.9)),5.);
		c+=vec3(.48,.38,.25)*ice*streak*(.29+.6*glint+ripple);
	}
	float mist = smoothstep(.58,1.,UV.y);
	c=mix(vec3(dot(c,vec3(.26,.61,.13))),c,.78);
	COLOR.rgb = mix(c,vec3(.78,.81,1.),.09+.29*mist);
}
