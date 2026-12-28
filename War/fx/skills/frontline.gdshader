shader_type canvas_item;
render_mode unshaded;

// Seconds since activation, until release, and since the last intercepted shot.
// The sprite's parent supplies facing, so the shield always faces the enemy.
uniform vec3 phase;
uniform bool wall = true;

float band(float x, float width) {
	return 1.0-smoothstep(width, width+.022, abs(x));
}

vec4 aegis(vec2 p) {
	float lift=smoothstep(0.,.17,phase.x)*smoothstep(0.,.21,phase.y);
	float shock=1.-smoothstep(0.,.32,phase.z);
	p.x-=.11*shock;
	p.y/=max(.03,lift);
	p.x*=1.25;
	// An arched kite shield, with a double brass rim and an inset lozenge.
	vec2 q=vec2(p.x+.32*p.y*p.y-.06,p.y);
	float edge=max(abs(q.x)*1.55+max(0.,q.y)*.54,abs(q.y+.05)+.40*abs(q.x))-.79;
	float fill=1.-smoothstep(-.01,.015,edge);
	float rim=band(edge,.014)+.46*band(edge+.093,.003);
	float glyph=band(abs(q.x)*1.8+abs(q.y)-.39,.013);
	float wave=band(length(q*vec2(1.27,1.))-phase.z*3.7,.035)*shock;
	float glint=band(q.y+q.x*.4+mod(phase.x*1.55,2.8)-1.24,.07);
	float light=.38+.62*sin(3.*q.y+phase.x*4.);
	vec3 tint=mix(vec3(.02,.27,.64),vec3(.12,.91,1.),clamp(.3+.43*light+.65*shock,0.,1.));
	tint=mix(tint,vec3(.98,.82,.38),glyph);
	tint+=vec3(.77,.93,1.)*(rim*.68+wave+glint*.49);
	float a=fill*(.20+.12*light+shock*.29+glyph*.52+glint*.26+wave)+rim*.86+.17*exp(-abs(edge)*11.);
	return vec4(tint,clamp(a*lift,0.,1.));
}

vec4 surge(vec2 p) {
	float t=phase.x;
	float drive=smoothstep(.27,.49,t);
	float blow=smoothstep(.56,.61,t);
	float power=smoothstep(0.,.36,t)*smoothstep(.0,.26,phase.y);
	vec2 q=p-vec2(.42+.20*drive,.30-.13*drive);
	float ring=length(q*vec2(1.8,.93));
	float angle=atan(q.y,q.x+.00001);
	float radius=.71-.22*drive+.51*blow;
	float edge=ring-radius-.022*sin(angle*6.+t*9.);
	float arc=band(edge,.014)*smoothstep(-.28,.20,q.x);
	float inner=band(edge+.09,.004)*smoothstep(-.1,.33,q.x);
	float core=exp(-9.*ring)*1.5;
	// Staggered tapering cuts behind the charge, avoiding the rider's silhouette.
	float trails=0.;
	for(int i=0;i<5;i++) {
		float f=float(i);
		float x=fract(.37*f+t*3.6);
		float v=p.x+.24+.65*x;
		float y=p.y-.07-.15*f-.095*v;
		trails+=band(y,.004+.018*x)*smoothstep(-.56,0.,v)*(1.-smoothstep(.0,.40,v))*sin(x*3.14159);
	}
	float flash=arc+.66*inner+trails*drive+.63*core;
	float halo=.28*exp(-abs(edge)*9.)*smoothstep(-.42,.02,q.x);
	vec3 color=mix(vec3(.03,.44,1.),vec3(.63,1.,1.),clamp(flash,0.,1.));
	color+=vec3(.51,.32,.08)*arc*blow;
	return vec4(color,clamp((flash+halo)*power,0.,1.));
}

void fragment() {
	vec2 p=2.*UV-1.;
	vec4 fx=wall?aegis(p):surge(p);
	fx.a*=1.-smoothstep(.87,1.,max(abs(p.x),abs(p.y)));
	COLOR=fx;
}
