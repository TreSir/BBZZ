shader_type canvas_item;
render_mode unshaded;
uniform bool ocean;
uniform float direction;
uniform float seconds;
uniform float mid;
uniform float uncover;

float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float band(float x,float width) {
	return 1.-smoothstep(width-.8,width+.8,abs(x));
}
float sweep(float t) {
	float f=clamp(t/uncover,0.,1.);
	return mix(-1150.,1150.,f*.52+.48*smoothstep(0.,1.,f));
}
float ripple(vec2 p,float t) {
	return sin(p.y*.017+t*5.)*42.+sin(p.y*.039-t*9.)*15.+sin(p.y*.09+t*7.)*4.;
}
// Sparse drift in screen space outlasts the moving edge. Each cell carries one
// droplet or glowing fragment, so no particle nodes are needed.
vec4 sparks(vec2 p,float age) {
	vec2 grid=vec2(91.,76.);
	vec2 uv=(p-vec2(156.,ocean?-50.:-102.)*age)/grid;
	vec2 cell=floor(uv);
	float seed=hash(cell);
	if (hash(cell+39.)<(ocean?.57:.29)) return vec4(0.);
	vec2 center=vec2(.14)+.72*vec2(seed,hash(cell+11.));
	vec2 d=(fract(uv)-center)*grid;
	float r=length(d);
	float f=clamp((age-.10*seed)/(.26+.27*seed),0.,1.);
	float life=sin(3.14159*f);
	float a=0.;
	if (ocean) {
		float size=(1.4+seed*3.6)*life;
		a=band(r-size,.85)*.63+.51*band(length(d+vec2(1.)*size*.42),.98);
	} else {
		d.y+=d.x*.54;
		a=band(abs(d.x)*.41+abs(d.y),1.1+seed*1.55);
	}
	float glow=1.-smoothstep(.3,10.,r);
	vec3 hue=ocean?vec3(.34,.96,1.):vec3(1.,.49,.09);
	return vec4(mix(hue,vec3(1.,1.,.84),a),life*(a+glow*glow*.55));
}
void fragment() {
	float t=seconds;
	float age=t-mid;
	vec2 p=(UV-.5)*vec2(1600.,900.);
	p.x*=direction;
	float x=p.x+p.y*(ocean?.26:.39);
	float wave=ocean?ripple(p,t):sin(p.y*.014+5.*t)*7.;
	float at=x+wave;
	float front=mix(-1150.,1150.,smoothstep(0.,mid,t));
	float back=sweep(age);
	float depth=min(front-at,at-back);
	float opacity=smoothstep(-1.,1.,depth);
	float scroll=(front+back)*.5;
	vec3 c;
	if (ocean) {
		float current=x-scroll+wave;
		float surf=sin(current*.024+t*4.)+.37*sin(current*.047-t*6.+p.y*.018);
		float lobe=fract(current/182.+.18*sin(t*3.+p.y*.012));
		c=mix(vec3(.018,.135,.28),vec3(.045,.71,.77),.43+.19*surf+.32*lobe-.19*UV.y);
		c+=vec3(.095,.22,.23)*(1.-smoothstep(.0,.055,abs(lobe-.977)));
		float rim=1.-smoothstep(0.,80.,depth);
		c=mix(c,vec3(.32,.98,.9),rim*.72);
		c+=vec3(.65,.75,.65)*(band(depth-6.-3.*sin(p.y*.15+t*7.),3.)+.36*band(depth-28.,1.8));
	} else {
		float v=x-scroll;
		float fold=v*.018+sin(p.y*.006+4.*t)*.62-t*4.;
		float shade=.52+.19*sin(fold)+.08*sin(2.*fold+.8)+.12*cos(p.y*.006);
		vec2 cell=abs(fract(vec2(v/96.,p.y/124.)+.5)-.5);
		shade+=.07*band((cell.x+cell.y-.38)*90.,1.3);
		c=mix(vec3(.255,.027,.092),vec3(.99,.18,.077),shade);
		float facet=abs(fract(p.y/55.+t*.43)-.5);
		float gild=band(depth-12.,7.)+band(depth-32.,2.)+band(depth-68.,1.4);
		gild+=band(abs(depth-50.)+facet*24.,5.);
		vec3 gold=mix(vec3(.78,.32,.055),vec3(1.,.95,.51),.51+.34*sin(p.y*.017+t*13.)+.15*cos(depth*.42));
		c=mix(c,gold,min(1.,gild));
		c+=vec3(.79,.51,.18)*band(depth-5.,1.65);
	}
	float gap=max(0.,-depth);
	vec3 hue=ocean?vec3(.15,.89,.99):vec3(1.,.41,.054);
	float edge=1.-smoothstep(0.,70.,gap);
	vec4 out_color=vec4(mix(hue,c,opacity),max(opacity,.4*edge*edge));
	if (age>0. && at<back) {
		// Delayed copies of the receding mask leave two differently shaped wakes.
		float visibility=1.-smoothstep(uncover-.01,uncover+.37,age);
		float trace=0.;
		float light=0.;
		for(int i=1;i<=2;i++) {
			float layer=float(i);
			float lag=age-layer*.064;
			float echo=x+(ocean?ripple(p,t-layer*.14):wave)+layer*15.*sin(p.y*.026+t*5.);
			float d=echo-sweep(lag);
			float taper=.5+.5*sin(p.y*.022+layer*3.8-t*9.);
			trace+=smoothstep(-35.,110.,d)*(.20/layer)*(.48+.52*taper);
			light+=(band(d,1.7+taper*4.)*.73+band(d-23.,1.1)*.47+.55*exp(-abs(d)*.043))*taper/layer;
		}
		float haze=.19*exp(-gap*.0025);
		float after=(trace+light+haze)*visibility;
		vec3 tint=ocean?vec3(.06,.68,.89):vec3(.96,.17,.045);
		out_color.rgb=mix(tint,hue,min(1.,edge+.3*light));
		out_color.rgb=mix(out_color.rgb,vec3(1.,1.,.83),min(.93,light));
		out_color.a=max(out_color.a,after);
		float local=age-clamp((at+1150.)/2300.,0.,1.)*uncover;
		vec4 fleck=sparks(p,local);
		out_color.rgb=mix(out_color.rgb,fleck.rgb,clamp(fleck.a*1.4,0.,1.));
		out_color.a=max(out_color.a,fleck.a);
	}
	// Short broken threads in the dye, fixed to the passing cloth.
	float grain=hash(floor(vec2(x-scroll,p.y)*vec2(.32,.83)))-.5;
	out_color.rgb=mix(vec3(dot(out_color.rgb,vec3(.27,.61,.12))),out_color.rgb,.88);
	out_color.rgb+=grain*.046*opacity;
	COLOR=out_color;
}
