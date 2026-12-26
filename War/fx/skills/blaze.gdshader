shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float energy;
uniform float burst;
float hash(vec2 p) {
	vec3 s=fract(p.xyx*vec3(.1031,.1030,.0973));
	s+=dot(s,s.yzx+33.33);
	return fract((s.x+s.y)*s.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float x=UV.x*2.-1.;
	float y=1.-UV.y;
	float t=clock;
	float side=sign(x);
	float v=(y-.04)/(.8+.18*burst);
	float curl=.13*sin(7.*v-3.9*t+side)+.041*sin(17.*v-8.*t);
	x-=side*(curl+.1)*v;
	vec2 flow=vec2(x*8.6+v*side*1.4, v*4.1-t*3.7);
	float n=noise(flow);
	float s=noise(flow*2.3+vec2(n*1.3,-t*1.8));
	float f=noise(flow*4.+vec2(s*1.5,-t));
	float dist=length(vec2(x*(1.25+.35*v),v));
	float torn=noise(flow*1.53+vec2(-n*1.85,-t*2.1));
	float mask=.66-dist+(n-.48)*.50+(s-.44)*.21+(f-.5)*.12;
	mask-=smoothstep(.48,.92,torn)*.34;
	mask+=.072*sin(x*22.+n*6.+v*7.-t*3.);
	mask+=.09*burst-.07*(1.-energy);
	float edge=smoothstep(-.065,-.041,mask);
	vec3 rgb=mix(vec3(.72,.064,.061),vec3(1.,.235,.025),smoothstep(-.015,.014,mask));
	rgb=mix(rgb,vec3(1.,.65,.031),smoothstep(.084,.094,mask));
	rgb=mix(rgb,vec3(1.,.97,.55),smoothstep(.20,.24,mask));
	rgb*=mix(.85,1.,n+.3);
	rgb+=vec3(.03,.09,.12)*pow(n,3.);
	float alpha=max(edge,.66*smoothstep(-.23,-.04,mask))*smoothstep(.03,.21,y)*(1.-smoothstep(.9,1.,y))*(1.-smoothstep(.76,1.,abs(UV.x*2.-1.)));
	float core=smoothstep(.27,.55,dist);
	COLOR=vec4(rgb,alpha*energy*(.38+.62*core)*(.67+.28*burst+.14*s));
}