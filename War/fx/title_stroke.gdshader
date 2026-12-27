shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float focus;
float grain(vec2 p) {
	return fract(52.982*fract(dot(floor(p),vec2(.06711,.00584))));
}
void fragment(){
	vec2 p=UV;
	p.y+=.133*(p.x-.5)+.023*sin(p.x*7.4);
	p.x+=.059*(p.y-.5);
	float rough=grain(p*vec2(4.,120.));
	float bristle=grain(p*vec2(9.,74.));
	float tip=abs(p.y-.5);
	float left=.085-.018*rough+.021*bristle+.019*sin(17.*p.y);
	float right=.91+.045*bristle+.021*rough-.038*tip-.047*sin(p.y*4.);
	float sides=min(p.x-left,right-p.x);
	float mask=min(sides,.388-tip+.013*rough-.087*pow(abs(p.x*2.-1.),3.));
	float tooth=grain(UV*vec2(470.,126.));
	float sweep=abs(p.x+.16*p.y-mod(seconds-1.53,5.8)*1.45+.18);
	float light=(1.-smoothstep(.0,.14,sweep))*.24+focus*.64;
	vec3 ink=mix(vec3(.71,.078,.055),vec3(.98,.283,.13),1.-p.y);
	ink+=vec3(.15,.225,.024)*light+.055*(tooth-.5)+.068*(bristle-.5);
	ink+=vec3(.09,.14,.043)*(1.-smoothstep(.003,.016,abs(mask-.021)));
	float a=smoothstep(-.004,.004,mask)*smoothstep(-.02,.025,mask+.022*tooth);
	float hair=grain(vec2(p.y*133.,0.));
	float drag=hair>.89?.072:0.;
	float ends=smoothstep(-.005,.01,mask+drag)*(1.-smoothstep(.21,.33,tip));
	COLOR=vec4(ink,max(a,ends*(.46+tooth*.42)));
}
