shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
global uniform float battle_clock;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D flow : repeat_enable, filter_linear;
uniform float tint = 0.;
uniform float offset = 0.;
#include "res://fx/impact.gdshaderinc"
uniform float flash = 0.;
uniform float boost = 0.;
uniform float crowd = 0.;
uniform float ripple : hint_range(0.,2.) = 1.;
uniform float sway : hint_range(0.,2.) = 1.;
uniform float swoop : hint_range(0.,1.) = 0.;
uniform float current : hint_range(0.,2.) = 1.;
varying float opacity;
const vec2 PAD=vec2(1.65,1.84);

void vertex(){
	// Room for a trailing wake and the refractive field outside the cutout.
	VERTEX*=PAD;
	opacity=COLOR.a;
}

float inside_art(vec2 p){
	vec2 d=min(p,1.-p);
	return smoothstep(0.,.035,min(d.x,d.y));
}

void fragment(){
	vec2 p=(UV-.5)*PAD+.5;
	float t=battle_clock+offset;
	float pulse=.5+.5*sin(5.*t);
	float quiet=1.-.52*crowd;
	// Two currents moving along different axes break up the vapour.
	vec2 a=texture(flow,p*.54+vec2(.27*t,.06*t)).rg*2.-1.;
	vec2 b=texture(flow,p.yx*.33+vec2(.12*t,-.18*t)).gr*2.-1.;
	vec2 eddy=a*.66+b*.34;
	vec2 q=(p-vec2(.74,.61))*vec2(1.,.632);
	float radius=length(q);
	float tail=1.-smoothstep(.10,.57,p.x);
	float wave=sin(10.*p.x+7.5*t)+.44*sin(18.*p.x+11.2*t);
	vec2 uv=p;
	uv.x+=.15*swoop*tail;
	uv.y+=tail*sway*(.138*wave+.07*eddy.y);
	uv.x+=tail*(.08*sin(t*5.6+p.y*5.)+.095*eddy.x)+.006*eddy.x;
	vec4 body=texture(TEXTURE,clamp(uv,vec2(.001),vec2(.999)));
	body.a*=inside_art(uv);
	// Suppress the stray corner of the neighbouring atlas piece below the cheek.
	body.a*=1.-smoothstep(.90,.95,uv.x)*smoothstep(.77,.85,uv.y);
	// A second, delayed stream peels off at the tail and thins to a point.
	vec2 wake=p+vec2(.17+.055*pulse+.07*swoop,.13*sin(8.*p.x+6.*t)+.075);
	wake+=eddy*.13;
	float veil=texture(TEXTURE,clamp(wake,vec2(.001),vec2(.999))).a*inside_art(wake);
	veil*=1.-smoothstep(.24,.52,wake.x);
	float streak=.5+.5*sin(20.*p.x+10.*t+eddy.y*3.+p.y*3.);
	float heat=smoothstep(.80,.995,streak);
	vec3 edge=mix(vec3(.11,.84,1.),vec3(1.,.21,.45),tint);
	vec3 glint=mix(vec3(.69,1.,1.),vec3(1.,.82,.93),tint);
	vec3 paint=mix(body.rgb,body.bgr*vec3(1.,.69,1.)+vec3(.04,.0,.19),tint*.82);
	float eye=smoothstep(.68,.97,body.g)*smoothstep(.57,.69,p.x);
	paint=mix(paint,glint,eye*.9);
	float border=1.-min(texture(TEXTURE,uv+vec2(.024,.038)).a,texture(TEXTURE,uv-vec2(.024,.038)).a);
	float sheen=pow(max(0.,cos(13.*p.x+9.*p.y+4.*t)),12.);
	paint+=edge*(.50*border+.14*pulse)+glint*current*(heat*.45*tail+.35*sheen*(1.-tail)+eye*.42);
	paint+=swoop*(glint*eye*.48+edge*(.24*border+.34*heat));
	paint+=boost*vec3(.22,.13,.0);
	paint=impact_color(paint,body.g,1.-p.y,border,flash,crowd,t);
	// Thin lens follows the head and oscillates in the wake, in screen pixels.
	float field=1.-smoothstep(.19,.49,radius+.05*eddy.y);
	float lens=quiet*clamp(field*.67+veil*.36,0.,.85);
	vec2 bend=eddy*3.8+q*(6.*sin(radius*25.-t*8.));
	vec2 shift=SCREEN_PIXEL_SIZE*bend*ripple*lens;
	vec3 back=texture(scene,SCREEN_UV+shift).rgb;
	float alpha=body.a*mix(.97,.68+.24*streak,tail);
	vec3 glow=edge*quiet*(.24*field*field+(.59+.65*swoop)*veil*(.6+heat));
	vec3 rgb=paint*alpha+(1.-alpha)*(back*lens+glow);
	COLOR=vec4(rgb,alpha+(1.-alpha)*lens)*opacity;
}
