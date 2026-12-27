shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
void fragment(){
	// Wisps of sunlit spindrift crossing the pass and catching the light.
	vec2 p=UV;
	float k=p.x*11.-seconds*.37;
	float w=p.y+.015*sin(k+2.*p.y)+.015*sin(.7*k-12.*p.y)+.076*(p.x-.5);
	float vapor=.5+.5*sin(127.*w+.8*cos(k));
	float haze=exp(-abs(w-.635)*18.)*(.45+.55*vapor)*smoothstep(.35,.52,p.x);
	COLOR.rgb=mix(COLOR.rgb,vec3(.91,.98,1.),.25*haze);
	float corner=smoothstep(.55,.97,p.y)*(1.-smoothstep(.02,.49,p.x));
	COLOR.rgb*=1.-.22*corner;
}
