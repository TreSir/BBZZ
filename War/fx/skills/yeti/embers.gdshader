shader_type canvas_item;
render_mode unshaded;
#include "res://fx/skills/yeti/plasma.gdshaderinc"
uniform int layer;
uniform float clock;
void fragment(){
	vec2 q=UV*2.-1.;
	float t=clock;
	float ignite=smoothstep(1.16,1.31,t);
	if(layer==2){
		float spark=exp(-abs(t-1.315)*10.);
		float line=exp(-abs(q.y+q.x*.08)*24.-abs(q.x)*2.4);
		float glint=min(length((q-vec2(-.19,-.042))*vec2(2.7,1.)),length((q-vec2(.19,.044))*vec2(3.5,1.)));
		float fire=exp(-glint*3.7)*(.81+.18*sin(t*16.));
		float f=fire+line*(.8+spark);
		COLOR=vec4(mix(vec3(1.,.112,.009),vec3(1.,1.,.72),smoothstep(.48,.99,f)),min(1.,f)*ignite);
	}else{
		COLOR=plasma(q*vec2(2.09,2.33),t,layer==0?1.:-1.);
		COLOR.a*=ignite;
	}
}
