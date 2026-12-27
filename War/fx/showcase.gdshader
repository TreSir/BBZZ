shader_type canvas_item;
render_mode unshaded;
uniform vec3 pigment: source_color;
uniform float clock;
uniform float opening;
uniform float strike;
uniform int hero;
void fragment() {
	// A soft pool of reflected light behind the character, drawn below all type.
	vec2 p=(UV-.5)*vec2(580.,382.);
	float t=clock;
	float breath=.5+.5*cos(t*2.1);
	float r=length(p*vec2(.83,1.09));
	float mask=1.-smoothstep(118.,195.,r);
	float ink=.22*mask;
	float rays=pow(max(0.,cos(atan(p.y,p.x+.001)*12.+t*.62)),5.);
	float rim=abs(r-(100.+opening*78.));
	float wave=(1.-smoothstep(.2,3.,rim))*opening*(1.-opening)*1.8;
	float glow=mask*(.24+breath*.08+strike*.27)+wave;
	glow+=rays*mask*(.051+strike*.19);
	vec3 c=mix(vec3(.105,.10,.163),pigment,glow);
	float alpha=ink+glow*.64;
	for(int i=0;i<10;i++){
		float seed=23.7*float(i)+float(hero);
		float a=seed+t*.6;
		vec2 star=vec2(cos(a)*185.,sin(a)*124.);
		vec2 v=abs(p-star);
		float pulse=pow(.5+.5*sin(t*3.+seed),4.);
		float sparkle=(1.-smoothstep(.2,2.,v.x*v.y))*(1.-smoothstep(2.,12.,length(v*vec2(1.45,1.))))*pulse;
		c=mix(c,vec3(1.,.97,.78),sparkle);
		alpha=max(alpha,sparkle);
	}
	COLOR=vec4(c,alpha);
}
