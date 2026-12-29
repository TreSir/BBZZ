shader_type canvas_item;
render_mode unshaded;
// 0 = contact decal, 1 = wrapped knuckle charge, 2 = compression flash,
// 3 = vortex. UV spans -1..1. All motion follows battle time via vertex alpha.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float style;
uniform float layer_mode;

float sat(float x){return clamp(x,0.,1.);}
float breakup(vec2 p){
	vec2 st=fract(p)*.86+.07;
	return texture(atlas,vec2(.0,.5)+st*.5).g;
}
void fragment(){
	float t=COLOR.a;
	vec2 p=UV;
	bool hot=COLOR.r>.5;
	vec3 base=hot?vec3(.93,.113,.014):vec3(.055,.32,.91);
	vec3 lit=hot?vec3(1.,.64,.045):vec3(.06,.92,1.);
	vec3 core=hot?vec3(1.,1.,.74):vec3(.89,1.,1.);
	float r=length(p);
	float feather=1.-smoothstep(.83,1.,r);
	float alpha;
	vec3 rgb;
	if(style<.5){
		// Foreshorten the far edge and illuminate both lips of the fissure.
		vec2 plane=p/(1.+p.y*.135);
		float radius=length(plane);
		float wave=.03+.92*(1.-pow(1.-sat(t*1.64),3.));
		float q=wave-radius;
		vec2 uv=clamp(plane*vec2(.25,.26)+vec2(.75),vec2(.51),vec2(.99));
		vec3 stone=texture(atlas,uv).rgb;
		float cracks=smoothstep(.09,.67,stone.b)*smoothstep(-.09,.075,q);
		float groove=texture(atlas,uv+vec2(.002,.008)).b;
		float frost=smoothstep(-.1,.04,q)*(.26+stone.b*.44)*(1.-smoothstep(.1,.8,radius));
		float scar=smoothstep(.0,.5,groove)*smoothstep(-.05,.02,q);
		float spray=breakup(plane*.52+vec2(.52,.76));
		float crest=exp(-abs(q+.04*spray)*20.)*(.46+.83*spray)*(1.-smoothstep(.18,.62,t));
		float pulse=exp(-4.*t-radius*2.4);
		float light=sat(cracks+crest+.7*pulse);
		rgb=mix(vec3(.045,.045,.135),base,sat(.22+frost+light*.62-scar*.57));
		rgb=mix(rgb,lit,sat(light*1.32));
		rgb=mix(rgb,core,sat(cracks+1.3*crest)*(.43+.55*exp(-t*4.)));
		alpha=sat(.70*scar+light+frost+.37*pulse)*feather*(1.-smoothstep(.44,1.,t));
	}else if(style<1.5){
		float flow=breakup(p*.41+vec2(.47,.71+t*.19));
		float skin=abs(r-.47-.055*flow-.03*sin(7.*p.x+9.*t));
		float heat=exp(-skin*14.)*(.33+.9*flow);
		float charge=smoothstep(.025,.64,t);
		float glimmer=pow(1.-sat(r),2.)*(.54+.35*t);
		rgb=mix(base,lit,sat(heat*1.3+glimmer*.81));
		rgb=mix(rgb,core,sat(heat*charge));
		alpha=sat(heat+glimmer)*charge*feather;
	}else if(style<2.5){
		vec2 flow=vec2(p.x*.44+.4,p.y*.43+.68+t*.2);
		float powder=breakup(flow);
		float flare=exp(-r*4.)+exp(-length(p*vec2(2.25,13.)))+.24*powder;
		float rim=exp(-abs(r-.09-.78*sqrt(t)-powder*.09)*26.);
		float power=sat(flare*1.41+rim*.73);
		rgb=mix(base,lit,sat(power*1.8));
		rgb=mix(rgb,core,smoothstep(.41,.91,power));
		alpha=sat(power*1.22)*feather*(1.-smoothstep(.0,.91,t));
	}else{
		// A pressure roll wraps behind the torso and spills over the feet.
		float phase=atan(p.y,p.x+.00001)+3.141593;
		float turns=phase*.159155;
		float strand=.44+.13*sin(phase*2.+t*12.)+.21*(1.-t);
		float drift=breakup(vec2(turns-t*1.65, .82-r*.4));
		float delta=r-strand-.075*drift;
		float sweep=.5+.5*sin(phase*3.+t*15.);
		float mask=exp(-abs(delta)*(13.+18.*sweep));
		float back=layer_mode<0.?1.-smoothstep(-.07,.07,p.y):smoothstep(-.07,.07,p.y);
		rgb=mix(base,lit,sat(mask+drift));
		rgb=mix(rgb,core,mask*sweep);
		alpha=(mask*(.19+.85*sweep)+.46*drift*exp(-abs(delta)*5.))*back*feather;
	}
	COLOR=vec4(rgb,sat(alpha*COLOR.g));
}
