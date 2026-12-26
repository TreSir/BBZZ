shader_type canvas_item;
render_mode unshaded;
global uniform float battle_clock;
// x = effect, y = time left, z = barrier impact, w = phase per soldier
uniform vec4 state;
uniform float age;

float line(float dist, float width) {
	return 1.0-smoothstep(width,width+.013,abs(dist));
}
float cross_mark(vec2 p) {
	p=abs(p);
	return 1.-smoothstep(0.,.016,max(min(p.x,p.y)-.024,max(p.x,p.y)-.086));
}
void fragment(){
	// A unit is one radius tall above and below its centre.
	vec2 p=(UV-vec2(.5,.58))*2.55;
	float t=battle_clock;
	float phase=state.w;
	float time_left=state.y;
	bool ward=state.x==1.;
	bool heal=state.x==2.;
	vec3 hue=ward ? vec3(.05,.72,1.) : (heal ? vec3(.04,1.,.48) : vec3(1.,.47,.026));
	vec3 hot=ward ? vec3(.83,.99,1.) : (heal ? vec3(.91,1.,.66) : vec3(1.,.93,.38));
	float fade=smoothstep(.0,.32,time_left);
	float launch=1.-smoothstep(.0,.6,age);
	float wave=sin(t*4.5+phase);
	vec2 floor_pos=(p-vec2(0.,.733))*vec2(1.,4.);
	float radius=length(floor_pos);
	float ring=abs(radius-(.72+.024*wave+.19*launch));
	float glow=(1.-smoothstep(.0,.24,ring))*.45;
	float bright=line(ring,.018)*.85+line(ring-.085,.009)*.34;
	if (ward) {
		float d=length(p);
		float rim=abs(d-(.925+.012*wave-.09*launch));
		float angle=atan(p.y,p.x+.0001);
		float hit=state.z;
		float arc=.5+.5*cos(2.*angle+t*2.+phase);
		float glint=pow(arc,10.);
		glow+=.52*(1.-smoothstep(.0,.16,rim))+.085*(1.-smoothstep(.86,.94,d));
		bright+=line(rim,.014)*(.68+.32*arc)+line(rim-.064,.008)*glint;
		bright+=(1.-smoothstep(.0,.11,rim))*glint*.92;
		// A brief honeycomb reflection only where the shield takes a hit.
		vec2 q=p*4.6;
		vec2 tile=vec2(1.732,1.);
		vec2 a=mod(q,tile)-.5*tile;
		vec2 b=mod(q+.5*tile,tile)-.5*tile;
		vec2 v=abs(dot(a,a)<dot(b,b) ? a : b);
		float hex=max(v.y,dot(v,vec2(.866,.5)));
		bright+=(.65*hit+.18*launch)*smoothstep(.429,.48,hex)*(1.-smoothstep(.82,.935,d));
		glow+=hit*.14*(1.-smoothstep(.84,.93,d));
		hot=mix(hot,vec3(1.,.84,.37),min(1.,smoothstep(.96,1.,arc)+hit*.25));
	} else {
		float y=clamp((.76-p.y)/2.17,0.,1.);
		float plume=pow(max(0.,sin(p.x*19.+phase+sin(t*5.-y*7.)*.67)),4.);
		glow+=(.21+plume*.57)*sin(y*3.14159)*(1.-smoothstep(.58,.91,abs(p.x)))*(.16+.84*launch);
		if (heal) {
			for(int i=0;i<4;i++){
				float f=float(i);
				float u=fract(age*.94+f*.25);
				vec2 c=vec2((mod(f,2.)-.5)*1.08+.11*sin(phase+u*7.+f),.62-u*1.94);
				vec2 delta=p-c;
				bright+=cross_mark(delta)*sin(u*3.14159);
				glow+=.8*(1.-smoothstep(.04,.23,length(delta)))*sin(u*3.14159);
			}
		} else {
			float u=fract(age*1.48);
			vec2 v=vec2(abs(p.x),p.y+1.08+.16*u);
			float chevron=v.y-v.x*.56;
			bright+=(line(chevron,.044)+line(chevron+.17,.032))*(1.-smoothstep(.19,.25,v.x))*(1.-.55*u);
			glow+=(1.-smoothstep(.0,.28,abs(chevron+.09)))*(1.-smoothstep(.17,.32,v.x))*.77;
		}
	}
	for (int i=0;i<5;i++){
		float j=float(i);
		float u=fract(t*.86+phase+j*.213);
		vec2 offset=p-vec2((mod(j,2.)-.5)*(1.41+.24*sin(j+phase+5.*u)),.76-1.99*u);
		float star=abs(offset.x)+abs(offset.y)*.46;
		bright+=(1.-smoothstep(.01,.046,star))*sin(u*3.14159);
	}
	COLOR=vec4(mix(hue,hot,clamp(bright,0.,1.)),clamp(glow+bright,0.,1.)*fade);
}
