shader_type canvas_item;
render_mode blend_mix;
global uniform float battle_clock;
uniform float cold=0.;
uniform float shift=0.;
float hash(float n){return fract(sin(n*123.5)*4531.3);}
void fragment(){
	vec2 p=UV*2.-1.;
	float t=battle_clock*3.+shift;
	float x=p.x+.06*sin(6.*p.y+t);
	float d=length(vec2(x,p.y+.15));
	float a=smoothstep(.36,.77,d)*(1.-smoothstep(.72,1.04,d));
	float spike=.18*sin(x*19.+t*1.8)+.12*sin(x*38.-t*1.5)+.11*cos(x*29.+p.y*7.+t);
	float plume=smoothstep(-1.,-.19,p.y+spike+.28)*(1.-smoothstep(.05,.8,p.y))*(1.-smoothstep(.58,1.,abs(x)));
	vec3 col=mix(vec3(1.,.24,.015),vec3(.06,.68,1.),cold);
	float mask=(1.-smoothstep(.73,1.,abs(p.y)))*(1.-smoothstep(.73,1.,abs(p.x)));
	COLOR=vec4(col,(a*.28+plume*.54)*mask);
}