shader_type canvas_item;
render_mode unshaded;
uniform float shift;
float hash(vec2 p) {
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV*vec2(1600.,900.)+vec2(shift,0.);
	float t=TIME*.45;
	float reef=noise2(p/318.)*.65+noise2(p/104.)*.23+noise2(p/35.)*.12;
	vec3 sea=mix(vec3(.056,.30,.48),vec3(.08,.68,.72),smoothstep(.12,.81,reef));
	float band=noise2(p/vec2(65.,15.)+vec2(t*.26,t*.5));
	float ink=noise2(p/vec2(16.,4.)+vec2(band,.6*t));
	sea+=.035*floor(band*4.)+.022*(ink-.5);
	sea+=vec3(.29,.42,.35)*smoothstep(.81,.90,band*.67+ink*.33);
	sea*=1.-.42*pow(length(UV-.5)*1.41,2.);
	COLOR=vec4(sea,1.);
}
