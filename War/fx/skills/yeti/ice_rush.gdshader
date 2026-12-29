shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://fx/daylight.gdshaderinc"

// No painted silhouettes. A shared velocity field carries two noise scales.
// Separate extinction (how much of the scene is obscured) from emitted light.
uniform sampler2D flow : repeat_enable, filter_linear_mipmap;
uniform sampler2D density : repeat_enable, filter_linear_mipmap;
uniform float style;
uniform float layer_mode;
varying vec2 world;

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy+vec2(battle_pan,0.);
}
float sat(float x){return clamp(x,0.,1.);}
float n(vec2 p){return texture(density,p).r;}
vec2 curl(vec2 p){return texture(flow,p).rg*2.-1.;}
float falloff(float x){return exp2(-x*x);}
float fade(float r){return 1.-smoothstep(.72,1.,r);}

// Air shears toward the outside of the moving fist. The core travels faster
// than the fine spray, leaving an intermittent trace as it catches the light.
vec3 wake(vec2 p,float t,float seed){
	float x=p.x;
	float run=x-.73*t;
	vec2 q=vec2(.45*run+seed,.19*p.y+.4);
	vec2 drift=curl(q*.73+vec2(.24*t,seed));
	float wobble=n(q+drift*.027)-.5;
	float y=p.y+(.25*wobble+.077*drift.x+.16*sin(7.*x-5.*t+seed*8.))*(1.08-.68*x);
	float taper=.48+.5*sin(x*2.72)+t*.38;
	y/=taper;
	float air=n(vec2(run*.33,y*.4)+.035*drift);
	float threads=n(vec2(x*.32-t*.42+seed,1.63*y+.08*drift.y));
	float speed=n(vec2(.53*run+.07,y*.29-t*.15));
	float pulse=smoothstep(.21,.79,speed*.66+threads*.45);
	float core=falloff(13.*(y+.11*wobble))*(.25+.61*pulse);
	float side=falloff(19.*(y-.22*sin(5.*x-4.*t)-.13*air))*(.25+.43*speed);
	float lace=smoothstep(.46,.81,threads)*falloff(y*3.2);
	float edge=fade(abs(p.y))*smoothstep(.0,.28,x)*(1.-smoothstep(.91,1.,x));
	float wash=smoothstep(-.26,.17,x+.08-t*1.16+.35*(air-.5));
	float body=falloff(2.45*y)*smoothstep(.18,.77,air);
	return vec3(body*.64+lace*.52+core*.3,core+.43*lace+side,.06*body+.15*core)*wash*edge;
}

// A compressed cold front turns into a directional spray. Its bright center
// lasts only through first contact. No fixed rays or uniform circular flash.
vec3 impact(vec2 p,float t,float seed){
	vec2 v=curl(p*.19+vec2(seed,-.21*t));
	vec2 uv=p+v*.052;
	float r=length(uv);
	float air=n(uv*vec2(.35,.53)+seed+v*.08);
	float front=(.09+.62*(1.-pow(1.-t,3.)));
	float arc=length((uv-vec2(.13*t,0.))*vec2(1.34,.88))+.22*(air-.51);
	float wave=falloff((arc-front)*(12.-7.*t))*smoothstep(.23,.81,air);
	float spray=n(vec2(p.x*.24-t*.29,p.y*.79)+.063*v+seed);
	float plume=exp2(-r*4.3)*(.51+air)*smoothstep(.1,.76,spray);
	float glow=exp2(-r*6.1)*(1.-smoothstep(.03,.64,t));
	float flash=exp2(-length(p*vec2(6.1,12.)))*(1.-smoothstep(.07,.46,t));
	float light=.38*wave+.58*plume+1.08*flash;
	return vec3(.51*wave+plume,light,.61*glow+.11*wave)*fade(r)*(1.-smoothstep(.25,1.,t));
}

// Turbulent ice spray with slower dense water at its base. Bright crests
// travel up the jet, breaking into cold vapour instead of scaling an outline.
vec3 jet(vec2 p,float t,float seed){
	float h=.5-.5*p.y;
	vec2 st=vec2(p.x,h);
	vec2 v=curl(st*.37+vec2(seed,-t*.52));
	float x=p.x+.10*v.x+.15*h*sin(5.*seed+3.*h-4.*t);
	vec2 adv=vec2(x,.47*h-.79*t);
	float cloud=n(adv*.51+seed+.06*v);
	float ridges=n(adv*vec2(1.45,.53)+seed+.08*v);
	float filaments=n(adv*vec2(2.9,.63)+.28*seed+.027*v);
	float height=.52+.29*ridges+.47*(cloud-.46)+.29*(filaments-.51)-.50*abs(x);
	float lip=height-h-.39*smoothstep(.35,1.,t);
	float base=fade(abs(p.x))*fade(abs(p.y))*smoothstep(.06,.22,h);
	float beam=falloff(x*(2.9-1.25*h));
	float veil=beam*(.3+cloud)*smoothstep(-.23,.08,lip);
	float ice=smoothstep(.32,.76,ridges*.67+filaments*.43)*smoothstep(-.03,.12,lip);
	float glint=falloff(16.*(lip-.075))*.55+falloff(9.*(h-2.3*t+.13*v.y))*.31;
	float light=ice*(.28+.69*glint+.25*filaments)+.26*veil;
	return vec3(.41*veil+.60*ice,light,.074*veil)*base*(1.-smoothstep(.42,.97,t));
}

// Facets live in spray-local space. Keep the planes stable while the glint
// travels up the spine and the tips erode back into drifting powder.
vec4 prism(vec2 p,float t,float seed,vec3 grain,float sun){
	float h=p.y;
	float ridge=.14*sin(17.*seed);
	float shoulder=.47+.1*seed;
	float width=min(.68+.56*h,(1.-h)/(1.-shoulder));
	float x=p.x+.045*(grain.y-.5);
	float sd=width-abs(x);
	float aa=clamp(fwidth(sd)*.66,.016,.24);
	float edge=smoothstep(-aa,aa,sd);
	float frost=grain.x*.55+grain.z*.45;
	float ice=edge*smoothstep(.0,.28,h)*smoothstep(.032,.17,t);
	ice*=1.-smoothstep(.54,.84,t+.21*h+.22*(.53-frost));
	float fold=x-ridge*width-.11*(1.-h);
	float bright=smoothstep(-aa,aa,fold);
	float cap=smoothstep(-aa*.46,aa*.46,h-shoulder+.24*fold);
	float lip=1.-smoothstep(.0,.085+aa,sd);
	float spine=1.-smoothstep(.0,.047+aa,abs(fold));
	float vein=1.-smoothstep(.0,.033+aa*.1,abs(h+.21*x-.34-.35*grain.x));
	float glint=falloff((h-3.3*t+.12*x+.18)*8.);
	vec3 glass=mix(vec3(.045,.26,.52),vec3(.18,.70,.91),bright);
	glass=mix(glass,vec3(.54,.87,1.),.42*cap+.18*h);
	glass*=.73+.26*sun+.30*(grain.y-.33);
	float reflectance=(layer_mode<0. && meadow_phase<0.) ? .73 : 1.;
	glass+=vec3(.62,.86,1.)*(.64*spine+.56*lip+.21*vein+.31*glint)*reflectance;
	float alpha=ice*(.74+.18*cap+.08*spine);
	return vec4(glass*alpha,alpha);
}

vec4 crystals(vec2 uv,float t,float seed,float sun){
	vec2 p=vec2(uv.x,.435-.5*uv.y);
	vec2 q=p*vec2(.67,.38)+seed;
	// Coordinate variation gives each strike different inclusions, never a
	// scrolling pattern on a rigid ice face. Use the existing noise fields.
	vec3 grain=vec3(n(q),n(q*vec2(3.7,1.3)),n(q*2.4));
	float lean=.12*(seed-.5);
	vec4 main_ice=prism(vec2((p.x+.055-lean*p.y)/.208,p.y/.82),t,seed,grain,sun);
	if(layer_mode==0.) return main_ice;
	vec4 left=prism(vec2((p.x+.19+.73*p.y)/.149,p.y/.54),t-.033,.83,grain.zxy,sun);
	vec4 right=prism(vec2((p.x-.12-.68*p.y)/.176,p.y/.65),t-.063,.35,grain.yzx,sun);
	vec4 sides=left+right*(1.-left.a);
	return main_ice+sides*(1.-main_ice.a);
}

// The inward spiral at the fist has a hollow center. On the ground the
// projected bow wave separates at the contact plane and tears into eddies.
vec3 pressure(vec2 p,float t,float seed){
	float r=length(p);
	float angle=t*3.35+seed*6.+r*1.55;
	vec2 q=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*p;
	vec2 v=curl(q*.31+vec2(.14*t,.45));
	float ice=n(.48*q+.036*v);
	float noise=n(1.05*q+.64*seed+.058*v);
	float wave=r-.59+.17*(ice-.5)+.089*v.x;
	float sweep=smoothstep(.28,.78,ice*.81+noise*.25);
	float crest=falloff(wave*(17.-6.*t))*sweep;
	float inside=falloff((wave+.09)*(6.8-2.*t))*(.2+.87*noise);
	float glint=falloff(34.*(wave+.02*v.y))*sweep;
	float pass=layer_mode==0.?.44+.56*smoothstep(-.54,.44,p.y):smoothstep(-.12,.12,p.y*layer_mode);
	return vec3(.39*inside+.42*crest,.39*crest+.54*glint,.105*inside)*pass*fade(r);
}

vec3 vapour(vec2 p,float t,float seed){
	vec2 st=p*vec2(.22,.14)+vec2(-t*.29,seed+t*.13);
	vec2 v=curl(st*.73+seed);
	float billow=n(st+.041*v);
	float grain=n(st*2.28+.046*v+vec2(-.09*t,.14*t));
	vec2 q=p+vec2(.08*v.x,.50*(billow-.5)+.23*sin(4.*p.x-t*6.));
	float depth=smoothstep(.20+.19*t,.81,billow*.72+grain*.28);
	float alpha=depth*fade(length(p))*falloff(length(q*vec2(1.48,1.83)))*(1.-smoothstep(.08,.92,t));
	return vec3(alpha,.18+.68*billow+.24*grain,.05*alpha);
}

vec3 floor_mist(vec2 p,float t,float seed){
	float r=length(p);
	vec2 sample_at=world*vec2(.014,.039)+seed;
	float grain=n(sample_at);
	vec2 v=curl(sample_at*.37);
	float ridge=n(sample_at*.63+.081*v);
	float wake_r=r+.14*(ridge-.5);
	float sweep=.08+.79*(1.-pow(1.-sat(t*2.),3.));
	float wet=1.-smoothstep(sweep-.32,sweep+.01,wake_r);
	float rim=falloff((wake_r-sweep)*19.)*grain*(1.-smoothstep(.04,.50,t));
	float frost=smoothstep(.50,.80,ridge*.75+grain*.51);
	float ice=wet*frost;
	float dissolve=1.-smoothstep(.29,.96,t+.23*(.5-grain));
	return vec3(.55*wet+.42*ice,.33*ice+.87*rim,.18*rim)*dissolve*fade(r);
}
void fragment(){
	float t=COLOR.a;
	float seed=COLOR.b;
	vec3 field;
	if(style<.5) field=wake(UV,t,seed);
	else if(style<1.5) field=impact(UV,t,seed);
	else if(style<2.5) field=jet(UV,t,seed);
	else if(style<3.5) field=pressure(UV,t,seed);
	else if(style<4.5) field=vapour(UV,t,seed);
	else field=floor_mist(UV,t,seed);
	float sun=sunlight(world);
	if(style>3.5 && style<4.5){
		float alpha=field.x*COLOR.g;
		vec3 mist=mix(vec3(.24,.52,.76),vec3(.96,.99,1.),smoothstep(.24,.83,field.y));
		COLOR=vec4((mist*(.81+.22*sun)+vec3(.09,.16,.19)*field.y)*alpha,alpha);
	} else {
		float amount=COLOR.g;
		float a=(1.-exp2(-2.25*field.x))*amount;
		float value=sat(field.y);
		vec3 shade=meadow_phase<0.?vec3(.14,.36,.56):vec3(.10,.34,.47);
		if(realm_light>.5) shade+=vec3(.09,.02,.04);
		vec3 frost=mix(shade,vec3(.35,.78,.98),smoothstep(.025,.53,value));
		frost=mix(frost,vec3(.9,.99,1.),smoothstep(.37,.92,value));
		frost*=.82+.18*sun;
		vec3 glow=vec3(.27,.71,1.)*(field.z+.135*value)+vec3(.69,.88,1.)*value*value*.23;
		vec4 spray=vec4(frost*a+glow*amount,a);
		if(style>1.5 && style<2.5){
			vec4 solid=crystals(UV,t,seed,sun)*amount;
			// Leave some moving spray in front of the crystals at the base.
			solid*=mix(.92,.43,smoothstep(.06,.77,UV.y));
			spray=solid+spray*(1.-solid.a);
		}
		COLOR=spray;
	}
}
