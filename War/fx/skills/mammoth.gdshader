shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://fx/daylight.gdshaderinc"

// R selects a variant, G is opacity, B is a stable per-burst seed. All
// motion, even the small eddies, is driven by the battle clock in COLOR.a.
uniform float style;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D density : filter_linear_mipmap, repeat_enable;
varying vec2 world;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy+vec2(battle_pan,0.);
}

float noise_at(vec2 st){return texture(density,st).r;}
float bell(float x){return exp2(-x*x);}
vec3 art(vec2 st,vec2 tile){return texture(atlas,.5*(tile+clamp(st,.01,.99))).rgb;}

void fragment(){
	vec2 p=UV;
	float u=COLOR.a;
	float seed=COLOR.b;
	float opacity=COLOR.g;
	float variety=COLOR.r;
	float edge=1.-smoothstep(.82,1.,max(abs(p.x),abs(p.y)));
	float day=.78+.22*sunlight(world);
	vec3 shade=vec3(.19,.30,.51);
	vec3 powder=vec3(.91,.98,1.);
	if(realm_light>1.5){
		shade=vec3(.29,.28,.41);
		powder=vec3(.88,.81,.74);
	}else if(realm_light>.5){
		shade=vec3(.17,.115,.15);
		powder=vec3(.91,.48,.23);
	}else if(meadow_phase>=0.){
		shade=vec3(.33,.23,.13);
		powder=vec3(.99,.84,.47);
	}
	vec3 rgb=vec3(0.);
	vec3 glow=vec3(0.);
	float alpha=0.;
	if(style<.5){
		// Contact shadow and a pressure front cutting through the terrain.
		// Cracks stay in place as the leading edge travels past them.
		vec2 g=vec2(p.x-.18,p.y);
		float grain=noise_at(p*vec2(.76,.38)+seed);
		vec2 fault=g+vec2(grain-.5,noise_at(p*.94-seed)-.5)*.13;
		float r=length(fault);
		float reach=.05+.99*(1.-pow(1.-u,6.));
		float hit=1.-smoothstep(.32,.98,u);
		float cut=art(.5+.52*vec2(fault.x+fault.y*.5,fault.y),vec2(1.,1.)).g;
		float crack=smoothstep(.04,.43,cut)*(1.-smoothstep(reach-.14,reach,r))*variety;
		float ridge=bell((r-reach)*16.)*(1.-smoothstep(.06,.43,u))*smoothstep(.2,.79,grain);
		float shadow=bell(r*1.96)*(.38+.28*grain);
		alpha=(shadow+crack*.55+ridge*.3)*hit;
		rgb=mix(shade*.52,vec3(.05,.16,.31),crack);
		glow=vec3(.26,.85,1.)*(ridge*.64+crack*(.22+.59*bell((r-reach+.22)*6.))*hit);
	}else if(style<1.5){
		// Dense low rolling dust. Lift differently sized curls off a painted
		// powder texture, then eat away the mass instead of fading a stamp.
		vec2 st=p*.5+.5;
		vec2 flow=vec2(st.x+.33*u+seed,st.y+.38*u);
		float n=noise_at(flow*.63);
		float detail=noise_at(flow*1.5+vec2(.13*n,u*.19));
		st+=(vec2(n,detail)-.5)*(.065+.16*u);
		st.x+=.11*(1.-st.y)*sin(seed*17.+u*3.);
		float paint=art(st,vec2(0.,1.)).g;
		float vapor=bell(length(p*vec2(1.45,1.7)-vec2(.0,.25))*1.12);
		float mass=paint*.66+vapor*(n*.77+detail*.34);
		alpha=smoothstep(.09+u*u*.36,.95+u*.21,mass)*(1.-smoothstep(.34,1.,u));
		vec3 dust=mix(shade,powder,smoothstep(.12,.96,mass+.27-.24*p.y));
		rgb=mix(dust,mix(vec3(.12,.43,.66),vec3(.86,1.,1.),mass),variety)*day;
	}else if(style<2.5){
		// Slabs break obliquely, anchored at their buried heel. Faces catch
		// the skylight at different times, then erode into smaller pieces.
		vec2 st=p*.5+.5;
		float h=1.-st.y;
		float grain=noise_at(st*.56+seed);
		st.x+=h*(seed-.5)*.34+.034*(grain-.5);
		st.y+=.08*(seed-.5)*p.x;
		vec3 ice=art(st,vec2(0.));
		float melt=smoothstep(.41,.98,u);
		float lighting=smoothstep(.2,.81,h+.04)*.36+.64;
		float rim=bell((h-u*2.8+.22*p.x)*12.);
		float chipped=grain*.38+.18*ice.g+.77-h*.42;
		alpha=smoothstep(.12,.45,ice.b)*smoothstep(.03,.21,h)*(1.-smoothstep(chipped-.17,chipped,melt));
		rgb=mix(ice*vec3(.68,1.16,1.33),vec3(.63,.88,1.),.19*variety)*lighting*day;
		rgb+=vec3(.0,.13,.21)*h;
		glow=vec3(.43,.88,1.)*alpha*(rim*.92+.27*bell((chipped-melt)*13.));
	}else{
		// Compression on the moving tusk and a spray of fine streaks on hit.
		float r=length(p*vec2(1.,1.22));
		float grit=noise_at(vec2(p.x*.38-u*.64,p.y*1.8+seed));
		float filament=bell((p.y+.14*p.x*p.x+.12*(grit-.5))*12.);
		float frost=bell(r*2.5)*(.31+.78*grit)+filament*bell(p.x*1.71);
		glow=mix(vec3(.17,.71,1.),vec3(1.,.54,.18),variety)*frost+vec3(.92,.99,1.)*bell(r*6.);
	}
	COLOR=vec4(rgb*alpha+glow,clamp(alpha,0.,1.))*edge*opacity;
}
