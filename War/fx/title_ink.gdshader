shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
float grain(vec2 p) {
	return fract(52.982*fract(dot(floor(p),vec2(.06711,.00584))));
}
void fragment(){
	// Two diagonal brush passes and a quick glint on the dry edges.
	vec2 uv=UV;
	float fiber=grain(vec2((uv.x+uv.y)*9.,(uv.y+.19*uv.x)*385.));
	float d=uv.x*.70+uv.y*.30+.08*fiber;
	d+=.33*smoothstep(.47,.51,uv.y+.18*(uv.x-.5));
	float edge=1.6*smoothstep(.70,1.36,seconds)-d;
	COLOR.a*=smoothstep(-.01,.04,edge);
	float sweep=abs(uv.x+.35*uv.y-mod(seconds-1.21,8.7)*1.9+.27);
	float shine=(1.-smoothstep(.02,.16,sweep))*.38+(1.-smoothstep(0.,.13,edge))*.65;
	COLOR.rgb+=vec3(.6,.72,.9)*shine*smoothstep(.35,.82,COLOR.r);
}
