shader_type canvas_item;
render_mode unshaded;

// Coordinates in UI pixels, with positive y pointing up from the fixed bezel.
uniform float clock;
uniform float radius;
uniform float energy;
uniform float focus=0.;
uniform float burst=0.;
float hash(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
uniform int palette=0;
void fragment() {
	vec2 p=vec2(UV.x*168.-84.,148.-UV.y*224.);
	float d=length(p)-radius;
	if (d < -1. || p.y < -65.) discard;
	float t=clock;
	// Lift the tips without changing time scale or jumping the noise phase.
	float flare=focus+burst*.8;
	float power=min(1.46,energy+focus*.38+burst*.78);
	float a=smoothstep(-42.,57.,p.y);
	float rise=smoothstep(0.,48.,d);
	// The noise moves only up. Hot air near the rim moves slowly and then curls.
	float y=p.y-81.*t;
	float eddy=field(vec2(p.x/29.,y/36.));
	float wind=(eddy-.5)*26.+5.*sin(.102*p.y-6.1*t)+4.;
	float x=p.x-wind*(.27+.94*rise);
	vec2 path=vec2(x/14.,y/26.);
	float n=field(path+vec2(0.,-.42*t));
	float wisps=field(path*1.97+vec2(.67*n,-t*.85));
	float fine=field(path*3.85+vec2(wisps,-1.2*t));
	float fuel=.63*n+.26*wisps+.11*fine;
	// A thin bed of coals feeds tapering plumes at different heights.
	float height=1.+smoothstep(-50.,12.,p.y)*(2.+power*(5.+15.*a)*(1.+1.35*(fuel-.5)));
	float heat=(height-d)/(7.+13.*a);
	for (int i=0;i<5;i++) {
		float seed=float(i)*4.63;
		float base=(float(i)-2.)*22.+4.*sin(3.3*t+seed);
		float start=sqrt(max(0.,radius*radius-base*base))-9.;
		float length_px=15.+power*(41.+13.*sin(4.2*t+seed)+9.*sin(6.8*t-seed));
		float h=(p.y-start)/length_px;
		float curl=sin(seed+h*6.7-t*5.4)+.55*sin(seed+h*12.-t*8.5);
		float center=base*(1.-.12*h)+h*(7.*curl+5.)+rise*(eddy-.5)*16.;
		float width=(14.+1.6*flare+3.*sin(seed+t*3.))*(1.-h);
		float tongue=(width-abs(p.x-center)+(fuel-.5)*11.)/13.;
		tongue=min(tongue,1.55*(1.-h));
		heat=max(heat,tongue*smoothstep(-.3,.32,h)-max(0.,.25-h)*3.);
	}
	// Keep the bright core inside the slot without cutting a straight edge.
	heat-=(1.-smoothstep(0.,.35,1.-abs(p.x)/76.))*1.65;
	heat+=.08*(fine-.5)+.052*flare*smoothstep(.0,50.,p.y);
	float edge=smoothstep(-.072,.055,heat);
	vec3 fire=mix(vec3(.82,.057,.012),vec3(1.,.29,.012),smoothstep(.0,.20,heat));
	fire=mix(fire,vec3(1.,.71,.018),smoothstep(.22,.41,heat));
	fire=mix(fire,vec3(1.,.985,.60),smoothstep(.55,.78,heat));
	float glow=(.59+.18*flare)*exp(-4.9*max(0.,-heat))*(1.-smoothstep(66.,82.,abs(p.x)));
	float alpha=max(edge,glow);
	vec3 color=mix(vec3(1.,.26,.018),fire,edge);
	// Short glints lift away from the hottest parts, with different lifetimes.
	for (int i=0;i<15;i++) {
		if (i>=9 && flare<.001) break;
		float seed=float(i)*13.431;
		float life=fract(t*(.83+.31*sin(seed))+seed);
		float px=51.*sin(seed*2.3);
		float py=sqrt(max(0.,radius*radius-px*px)) + 6.;
		vec2 pos=vec2(px+life*(8.+sin(seed+life*7.)*8.),py+life*81.);
		float spark=length((p-pos)*vec2(.92,.49));
		float amount=(1.-smoothstep(.4,1.95+.75*flare,spark))*sin(life*3.14159);
		amount*=min(1.,power)*(i<9 ? 1. : min(1.,flare));
		color=mix(color,vec3(1.,.91,.35),amount);
		alpha=max(alpha,amount);
	}
	// Two travelling hot spots trace the rim. The icon and cooldown stay clear.
	if (flare>.001) {
		float trace=pow(.5+.5*cos(atan(p.y,p.x)*2.-t*5.),8.);
		float seam=(1.-smoothstep(.5,3.8,abs(d-1.5)))*trace;
		float bloom=exp(-.14*max(0.,d))*(.34+.54*trace);
		color=mix(color,vec3(1.,.93,.48),min(1.,seam*flare+.15*burst));
		alpha=max(alpha,bloom*min(1.,flare));
	}
	alpha*=smoothstep(-.6,.6,d)*smoothstep(-63.,-28.,p.y)*(1.-smoothstep(126.,146.,p.y));
	if (palette>0) {
		vec3 cold=palette==1 ? vec3(.06,.31,1.) : vec3(.015,.53,.28);
		vec3 warm=palette==1 ? vec3(.21,.9,1.) : vec3(.39,1.,.47);
		color=mix(mix(cold,warm,color.g),vec3(.95,1.,.84),smoothstep(.75,.99,color.g));
	}
	COLOR=vec4(color,alpha*mix(.36,1.,min(1.,power)));
}
