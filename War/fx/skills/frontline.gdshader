shader_type canvas_item;
render_mode unshaded;

// Seconds since activation, until release, and since the last intercepted shot.
// The sprite's parent supplies facing, so the shield always faces the enemy.
uniform vec3 phase;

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

void fragment() {
	vec2 p=2.*UV-1.;
	vec4 fx=aegis(p);
	fx.a*=1.-smoothstep(.87,1.,max(abs(p.x),abs(p.y)));
	COLOR=fx;
}
