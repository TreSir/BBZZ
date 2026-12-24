shader_type canvas_item;
#include "res://fx/daylight.gdshaderinc"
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
	COLOR.rgb *= mix(vec3(.80,.86,.982),vec3(1.06,1.018,.982),sun);
}
