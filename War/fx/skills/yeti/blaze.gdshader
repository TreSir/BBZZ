shader_type canvas_item;
render_mode unshaded;
uniform sampler2D density : filter_linear_mipmap, repeat_enable;
uniform float clock;

void fragment(){
	// Cool vapour rolls up the back and shears off over the shoulders.
	float t=clock;
	vec2 p=UV*2.-1.;
	float life=smoothstep(.89,1.32,t)*(1.-smoothstep(2.55,3.,t));
	vec2 st=vec2(p.x*.61,p.y*.49+t*.54);
	vec2 swirl=texture(density,st*.74).rg-.5;
	float cloud=texture(density,st+swirl*.19).r;
	float billow=texture(density,st*1.65-vec2(.16,t*.18)+swirl*.22).r;
	float body=length(p*vec2(1.13,1.01)+vec2(0.,.035));
	float band=body-.81+cloud*.23+(billow-.5)*.14;
	float plume=(1.-smoothstep(-.08,.085,band))*smoothstep(.21,.69,billow);
	float lip=exp(-abs(band)*45.)*smoothstep(.38,.68,cloud);
	float wisps=exp(-abs(band-.10)*62.)*smoothstep(.49,.77,billow);
	vec3 ice=mix(vec3(.01,.69,.90),vec3(.65,1.,1.),clamp(.68*lip+plume+.48*wisps,0.,1.));
	float coverage=clamp(plume*.84+.67*lip+.72*wisps,0.,1.);
	COLOR=vec4(ice,coverage*life*(1.-smoothstep(.65,.86,p.y)));
}
