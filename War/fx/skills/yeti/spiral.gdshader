shader_type canvas_item;
render_mode unshaded;
uniform int layer;
uniform float clock;

float hash(float p){return fract(sin(p*12.54+7.01)*4375.74);}
float sat(float x){return clamp(x,0.,1.);}
vec4 over(vec4 base,vec4 ink){
	float a=ink.a+base.a*(1.-ink.a);
	return vec4(mix(base.rgb,ink.rgb,ink.a/max(.0001,a)),a);
}

// Project the near and far halves of each orbit separately. Streaks twist
// around a standing axis, then tip outward as the shoulders open.
vec4 wind(vec2 p,float t,float k,float side){
	float red=step(.5,k)*step(k,1.5);
	float lift=smoothstep(.26,.77,t);
	float expand=smoothstep(.62,.9,t);
	float tilt=mix(sin(k*3.7+1.1+t*5.),k<.5?.17:-1.,smoothstep(.61,.84,t));
	float radius=.45+expand*.2+.028*sin(11.*t+k*5.);
	float x=clamp(p.x/radius,-.999,.999);
	float z=sqrt(max(.001,1.-x*x))*side;
	float a=atan(z,x);
	float phase=a-t*(8.5+lift*3.)-k*2.1;
	float height=mix(.37-.165*k,.32-.32*k,lift);
	height=mix(height,.1-.061*k,smoothstep(.64,.88,t));
	float y=height+z*.063+x*tilt*(.04+expand*.14)+.016*sin(a*2.+t*11.+k);
	float energy=smoothstep(.20+k*.053,.42+k*.061,t)*(1.-smoothstep(1.04+k*.045,1.32+k*.066,t));
	float tail=.5+.5*cos(phase*2.+k+sin(a*3.+t*5.)*.5);
	float d=p.y-y;
	float edge=abs(d)/(.015+.016*expand+.014*tail);
	float endcap=length(vec2(max(abs(p.x)-radius,0.),p.y-y+z*.063)*vec2(1.,.85));
	if(abs(p.x)>radius-.045)edge=mix(edge,endcap/.028,smoothstep(radius-.045,radius,abs(p.x)));
	float thread=exp(-abs(d-.034*sin(phase*2.)) * 255.);
	float core=exp(-edge*edge*2.8);
	float density=exp(-edge*.84)*.94+core*.71+.58*thread;
	float turn=1.-smoothstep(radius+.002,radius+.053,abs(p.x));
	float gain=mix(smoothstep(.21,.82,tail),.48+.52*tail,smoothstep(.36,.68,t));
	vec3 pigment=mix(vec3(.04,.91,.93),vec3(1.,.032,.16),red);
	vec3 c=mix(pigment,vec3(1.,1.,.96),sat(.08+core*.70+thread*.56));
	return vec4(c,turn*energy*sat(density*gain)*(1.-.77*red*expand));
}

// A pressure wave with a dense center and two staggered families of
// outward-pointing ice needles. Keep their silhouette off the near ground.
vec4 burst(vec2 p,float t){
	float u=t-.835;
	float r=length(p);
	float a=atan(p.y,p.x+.0001);
	float live=smoothstep(0.,.069,u)*(1.-smoothstep(.36,.76,u));
	float R=.12+.56*(1.-pow(1.-sat(u*4.6),3.));
	float ray=a*3.1830989+.5;
	float seed=hash(floor(ray)+.23);
	float spike=abs(fract(ray)-.5+.2*(seed-.5));
	float fly=smoothstep(.02+.082*seed,.13+.1*seed,u);
	float reach=(.08+.16*seed+.17*pow(abs(cos(a)),9.))*max(.001,fly);
	float s=(r-R)/reach;
	float width=(.09+.075*seed)*max(.0,1.-s);
	float tip=(1.-smoothstep(width,width+.018,spike))*smoothstep(-.09,.02,r-R)*(1.-smoothstep(.88,1.,s));
	float rays=pow(.5+.5*cos(a*47.+2.*sin(a*17.)),6.)*smoothstep(.19,.51,r)*(1.-smoothstep(R-.01,R+.05,r));
	float ring=exp(-abs(r-R)*53.)+.35*exp(-abs(r-R+.046)*22.);
	float shock=live*(.74*ring+.79*tip+.56*rays);
	shock*=1.-smoothstep(.414,.535,p.y);
	float swirl=sin(10.*a-8.*t+r*12.)+.47*sin(21.*a-3.*t+r*22.);
	float fog=(1.-smoothstep(.31,.6,r+.042*swirl))*smoothstep(.87,1.18,t)*(1.-smoothstep(2.36,3.,t));
	float flash=exp(-abs(u-.094)*9.-r*1.7);
	float crest=exp(-abs(r-.433+.029*swirl)*23.)*fog;
	float facet=smoothstep(.41,.43,fract(ray)+.2*(seed-.5));
	vec3 color=mix(vec3(.105,.76,.93),vec3(.91,1.,1.),sat(.76*ring+(.22+.57*facet)*tip+.8*flash+.57*crest));
	color+=vec3(.11,.28,.24)*tip*exp(-abs(s-.58)*9.);
	return vec4(color,sat(shock+.48*fog+.39*crest+flash));
}

float seg(vec2 p,vec2 a,vec2 b){
	vec2 e=b-a;
	return length(p-a-e*clamp(dot(p-a,e)/dot(e,e),0.,1.));
}

// Two forks emerge from the shoulders and tear back over the fists.
vec4 fork(vec2 p,float t,float side){
	vec2 a=vec2(abs(p.x),p.y);
	float phase=sign(p.x)*.87;
	float low=step(0.,side);
	a.y=mix(-a.y,a.y,low);
	if(low>.5)a.y-=.04;
	a.x+=.095*sin(t*23.+phase)*a.y;
	a.y+=.012*sin(a.x*48.+t*18.+phase)+.028*sin(a.x*18.-t*27.);
	vec2 root=mix(vec2(.16,.10),vec2(.38,.16),low);
	vec2 elbow=mix(vec2(.36,.16),vec2(.53,.19),low);
	vec2 corner=mix(vec2(.45,.39),vec2(.61,.35),low);
	vec2 tip=mix(vec2(.734,.505),vec2(.82,.41),low);
	vec2 kink=mix(vec2(.663,.235),vec2(.712,.19),low);
	float d=min(seg(a,root,elbow),seg(a,elbow,corner));
	d=min(d,seg(a,corner,tip));
	d=min(d,seg(a,tip,kink));
	d=min(d,seg(a,kink,elbow));
	float live=smoothstep(1.027,1.19,t)*(1.-smoothstep(1.254,1.6,t));
	float stroke=exp(-d*66.);
	float hot=1.-smoothstep(.003,.014,d);
	float branch=.65+.35*sin(20.*a.x+t*19.+phase);
	return vec4(mix(vec3(1.,.014,.116),vec3(1.,.97,.9),hot),sat(1.48*stroke+.39*exp(-d*29.))*live*branch);
}

vec4 chips(vec2 p,float t,float side){
	float u=t-1.16;
	float a=atan(p.y,p.x+.0001);
	float cell=floor(a*3.82);
	float seed=hash(cell);
	float start=.27*seed;
	float phase=sat((u-start)/1.54);
	float dist=.32+(.15+.55*hash(cell+11.))*(1.-pow(1.-phase,4.));
	vec2 q=vec2((fract(a*3.82)-.5)*.16,length(p)-dist);
	float spin=cell+phase*8.;
	q=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*q;
	float diamond=abs(q.x)*1.62+abs(q.y)*.85;
	float f=smoothstep(.0,.21,phase)*(1.-smoothstep(.63,1.,phase));
	float cover=1.-smoothstep(.029,.035,diamond/(.46+.73*seed));
	vec3 c=mix(vec3(.066,.67,.89),vec3(.72,1.,1.),step(0.,q.x));
	return vec4(c,cover*f*step(0.,side*(hash(cell+38.)-.52))*(1.-smoothstep(.43,.52,p.y)));
}

void fragment(){
	vec2 p=(UV-.5)*vec2(1800.,1280.)/765.;
	float t=clock;
	float side=float(layer);
	vec4 ink=vec4(0.);
	if(layer<0){
		float contact=exp(-p.x*p.x*7.-pow(abs(p.y-.49)*16.,2.));
		ink=vec4(.04,.065,.17,.56*contact);
		if(t>.835)ink=over(ink,burst(p,t));
	}
	if(t>1.027 && t<1.6)ink=over(ink,fork(p,t,side));
	if(t>.19 && t<1.48){
		for(int k=0;k<3;k++)ink=over(ink,wind(p,t,float(k),side));
	}
	if(t>1.16)ink=over(ink,chips(p,t,side));
	ink.a*=1.-smoothstep(.86,.999,max(abs(UV.x-.5),abs(UV.y-.5))*2.);
	COLOR=ink;
}
