shader_type canvas_item;
render_mode unshaded;

uniform float phase;

// Three curling brush shapes meet on the foreshortened bed of coals.
float lick(vec2 p,float t,float base,float w,float h) {
	float y = p.y / (h+7.*sin(4.1*t)+4.*sin(7.*t));
	float wave = 8.*sin(y*6.-4.9*t)+4.*sin(y*10.-3.1*t);
	float x = p.x - (base*(1.-.45*y)+y*(wave+9.));
	float size = w*(1.-y)*(.95+.17*sin(y*8.-t*6.));
	return min(size-abs(x), (1.-y)*h);
}
float fleck(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z)-.5;
}
void fragment(){
	float t = TIME+phase;
	vec2 p = vec2(UV.x*198.-99.,157.-UV.y*204.);
	float rim = p.y+9.-.006*p.x*p.x;
	float d = max(lick(p,t,0.,27.,83.),lick(p,t+1.1,-25.,20.,57.));
	d = max(d,lick(p,t+3.7,24.,18.,47.));
	d = max(d,(1.-length(p/vec2(51.,14.)))*15.);
	float tooth=fleck(floor(p*.69))+.5*fleck(floor(p*.28));
	d = min(d,rim)+tooth*.65+.63*sin(p.y*.38+t*2.2+p.x*.12);
	float flick = .93+.07*sin(5.*t);
	float wash = max(0.,1.-length((p-vec2(0.,24.))/vec2(98.,70.)));
	float a = smoothstep(-1.,1.,d);
	vec3 c = mix(vec3(.87,.37,.13),vec3(1.,.65,.21),smoothstep(2.,4.,d));
	c = mix(c,vec3(1.,.90,.56),smoothstep(9.,12.,d));
	c=mix(c,vec3(.96,.79,.56),.18)+.055*tooth;
	float alpha = max(a*.95,wash*wash*.64*flick);
	for (int i=0; i<6; i++) {
		float s=float(i)*2.73+phase;
		float life=fract(t*(.56+.18*sin(s))+s);
		vec2 sp=vec2(sin(s*4.)*35.+life*(14.+8.*sin(5.*life+s)), 21.+life*123.);
		float spark=(1.-smoothstep(.45,1.6,length((p-sp)*vec2(1.,.55))))*sin(life*3.14);
		alpha=max(alpha,spark);
		c=mix(c,vec3(1.,.83,.48),spark);
	}
	COLOR=vec4(c,alpha);
}
