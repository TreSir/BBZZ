shader_type canvas_item;
render_mode unshaded;
uniform bool painted = false;
uniform bool locked = false;
uniform float focus = 0.0;
void fragment(){
	vec3 c=texture(TEXTURE,vec2(UV.x,UV.y*.84)).rgb;
	if(locked) {
		float l=dot(c,vec3(.30,.59,.11));
		c=mix(vec3(l)*vec3(1.,.92,.79),c,.26)*.79;
	}
	if (painted) {
		float l=dot(c,vec3(.30,.59,.11));
		c=mix(vec3(l),c,.77)*vec3(.89,.88,.85)+vec3(.079,.071,.059);
	}
	vec2 q=abs(UV-.5)-vec2(.46,.463);
	float rim=length(max(q,0.))-.036;
	c*=1.+.10*focus-.17*dot(UV-.5,UV-.5);
	COLOR=vec4(mix(c,vec3(.11,.052,.032),.64*smoothstep(.63,1.,UV.y)),1.-smoothstep(-.003,0.,rim));
}
