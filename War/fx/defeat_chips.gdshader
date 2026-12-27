shader_type canvas_item;
render_mode unshaded;
uniform float phase;
uniform float seed;
uniform vec3 hue : source_color;
uniform float weight;
uniform float impulse;
uniform int style;
varying float life;
varying float kind;
varying float side;

float rand(float f) { return fract(sin(f)*4375.5453); }

void vertex() {
	// One shared mesh. Every quad encodes its index and launch height in COLOR.
	float id=floor(COLOR.r*255.+.5);
	float k=id*17.13+seed;
	float h=COLOR.g;
	kind=mod(id,4.);
	float wind=rand(k+8.)-.5;
	float u=rand(k+1.5);
	float dir=sign(wind);
	float birth=.175+h*.377+.065*rand(k+3.);
	float t=clamp((phase-birth)/(.326+.068*u),0.,1.);
	float block=step(1.5,kind);
	vec2 origin=vec2(wind*.65*weight+impulse*.82,-h*.79-.012);
	float gravity=block*(1.12+u*.72);
	vec2 path=vec2(dir*(.15+.34*u)*t,gravity*t*t-(.38+rand(k+2.)*.41)*t);
	path.y+=.05*sin(t*3.14)*sin(k);
	if (style==1) {
		path=vec2(sin(t*4.5+k)*.2*t,-(.51+u*.39)*t);
	} else if (style==2) {
		path=vec2(.16*sin(7.*t+k)*t+wind*.53*t,-(.42+.54*u)*t);
	} else if (style==3) {
		path=vec2(dir*t*.60+.12*sin(t*6.)*wind,-.39*t+.56*t*t);
	} else if (style==4) {
		path=vec2(impulse*t*(3.+u*3.),-.28*t+.06*sin(k+5.*t)*t);
	}
	vec2 center=origin+path;
	// The heavy fragments hit the floor once, the small sparks lift away.
	if (center.y>0.) center.y=-.085*abs(sin(center.y*6.))*(1.-t);
	float angle=k+t*(wind*12.+1.);
	if (style==2) angle=sin(k+5.*t)*.56;
	if (style==4) angle=1.1+.4*wind;
	vec2 corner=UV*2.-1.;
	float radius=mix(.034,.075,rand(k+9.))*(1.-.52*t);
	corner*=vec2(.80,1.35)*radius;
	if (style==2 || style==4) corner*=vec2(.67,1.38);
	if (style==3) corner*=vec2(cos(k+t*6.),.93);
	VERTEX=center+mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*corner;
	life=smoothstep(0.,.085,t)*(1.-smoothstep(.49,1.,t));
	side=rand(k+6.);
	COLOR=vec4(1.);
}

void fragment() {
	vec2 p=UV*2.-1.;
	float d=abs(p.x)+abs(p.y);
	float diamond=1.-smoothstep(.55,.84,d);
	float glint=1.-smoothstep(.12,.27,abs(p.x*p.y)*2.+.19*d);
	vec3 c=mix(hue,vec3(1.,.985,.84),.30+side*.52);
	float a=diamond;
	if (style==1) {
		a=glint;
		c=mix(hue,vec3(1.,.91,.58),step(.5,side));
		c=mix(c,vec3(1.),1.-smoothstep(.0,.31,d));
	} else if (style==2) {
		c=mix(vec3(.75,.075,.01),vec3(1.,.91,.33),1.-smoothstep(.0,.80,d)+side*.46);
	} else if (style==3) {
		a=1.-smoothstep(.58,.81,length(p)+.22*abs(p.x));
		c=mix(hue*.53,hue,step(0.,p.x-.23*p.y));
	} else if (style==4) {
		c=mix(vec3(.087,.04,.17),hue,step(.36,d));
	} else if (kind<.5) {
		a=glint;
	} else if (kind>1.5) {
		c=mix(hue*.34+vec3(.05,.04,.08),hue,step(p.x,.02));
		c=mix(c,vec3(1.,.93,.77),.78*step(.43,d));
	}
	COLOR=vec4(c,life*a);
}
