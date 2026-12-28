shader_type canvas_item;
render_mode unshaded;

// UV.x runs from the fading end to the arrowhead. Phase comes from the
// simulation via vertex alpha so a paused volley never scrolls.
uniform float vein_width : hint_range(0.05, 0.35) = 0.16;
uniform float curl : hint_range(0.0, 0.6) = 0.32;

void fragment() {
	float t = clamp(UV.x, 0.0, 1.0);
	float y = UV.y;
	float phase = COLOR.a;
	float ripple = sin(11.0*t - phase*10.0);
	float vein = abs(y - curl*ripple*(1.0-t));
	float strand = abs(y + 0.42*cos(7.0*t+phase*8.0));
	float mist = exp(-4.6*y*y);
	float silk = 1.0 - smoothstep(0.015, vein_width, vein);
	float hair = 1.0 - smoothstep(0.015, 0.095, strand);
	float fade = smoothstep(0.0, 0.66, t);
	vec3 ink = mix(COLOR.rgb*0.54, COLOR.rgb, mist);
	ink = mix(ink, vec3(1.0,1.0,0.90), max(silk, hair*0.64));
	float alpha = fade*(0.6*mist + silk*0.94 + hair*0.78);
	COLOR = vec4(ink, min(1.0,alpha));
}
