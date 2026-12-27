shader_type canvas_item;
#include "res://fx/daylight.gdshaderinc"
#include "res://fx/foundation.gdshaderinc"
varying vec2 ground;
void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy + vec2(battle_pan,0.);
}
void fragment(){
	float bank = .045 + .012*sin(UV.x*29.) + .008*cos(UV.x*81.);
	float y = UV.y - bank;
	COLOR.a *= smoothstep(-.024,.055,y);
	COLOR.rgb = mix(COLOR.rgb,vec3(1.,.97,1.),.19 + .3*(1.-smoothstep(.02,.16,y)));
	float sun = sunlight(ground);
	vec2 foot = foot_coords(ground);
	if (foot.x < 180. && abs(foot.y) < 38.) {
		float lip = snow_lip(ground);
		float coverage = (1.-smoothstep(125.,158.,foot.x))*(1.-smoothstep(1.,15.,abs(lip-3.)));
		vec3 fresh = mix(vec3(.99,.968,1.),vec3(.67,.75,.93),smoothstep(1.,10.,lip));
		COLOR.rgb = mix(COLOR.rgb,fresh,coverage*.86);
		COLOR.rgb *= 1.-vec3(.30,.24,.09)*footing(foot)*smoothstep(3.,11.,lip);
	}
	COLOR.rgb *= mix(vec3(.80,.86,.982),vec3(1.02,.999,.976),sun);
	COLOR.rgb=pigment(COLOR.rgb,.88);
}
