shader_type canvas_item;
render_mode unshaded;

uniform float phase : hint_range(0.,1.);
varying vec2 local;
void vertex() {
	local=VERTEX;
	VERTEX.x+=phase*phase*3.*sin(VERTEX.y*.115-phase*7.);
}

void fragment() {
	vec2 x=1.5*dFdx(UV);
	vec2 y=1.5*dFdy(UV);
	vec4 src=texture(TEXTURE,UV);
	float rim=1.-min(min(texture(TEXTURE,UV+x).a,texture(TEXTURE,UV-x).a),min(texture(TEXTURE,UV+y).a,texture(TEXTURE,UV-y).a));
	float shade=dot(src.rgb,vec3(.26,.63,.11));
	float wave=cos(local.y*.055+phase*12.+local.x*.02);
	vec3 ink=mix(vec3(.015,.22,.30), vec3(.19,1.,.77),smoothstep(.03,.76,shade));
	ink+=vec3(.6,.47,.25)*(rim+.34*pow(max(wave,0.),8.));
	float fade=smoothstep(.0,.16,phase)*(1.-smoothstep(.66,1.,phase));
	COLOR=vec4(ink,src.a*fade*(.55+.37*rim+.13*wave));
}
