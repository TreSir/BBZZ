shader_type canvas_item;
render_mode unshaded;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float energy;
uniform float burst;

// Advect two unequal painted plumes along the shoulders. Both keep their
// bases at the feet. The leading edge dissolves into warm light.
vec3 plume(vec2 uv,float time,float side){
	float h=1.-uv.y;
	vec2 flow=vec2(.51+.24*uv.x,.4+.23*sin(time*.7)+h*.29);
	float eddy=texture(atlas,vec2(.05,.53)+flow*.37).g;
	uv.x+=h*(.079*sin(h*9.-time+side)+.044*sin(h*16.-time*1.9)+.09*(eddy-.38));
	uv.y+=h*(.072*sin(time*.73+side*2.)+.034*sin(time*1.9+uv.x*12.)-.085*eddy);
	float cut=smoothstep(.03,.20,uv.y)*smoothstep(.0,.20,1.-uv.y);
	cut*=smoothstep(.02,.21,uv.x)*smoothstep(.02,.2,1.-uv.x);
	vec3 color=texture(atlas,vec2(.5,0.)+.5*clamp(uv,.02,.98)).rgb;
	return color*cut;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float side=sign(p.x);
	float t=clock*4.65;
	float h=1.-UV.y;
	vec2 st=vec2((abs(p.x)-.28-.14*h)*1.43+.50,UV.y+.07*side);
	vec3 fire=plume(st,t,side);
	vec3 outer=plume(vec2(.98-st.x,1.-h*1.28),t*1.42+2.6,-side);
	fire=max(fire,outer*vec3(1.,.83,.50));
	float fade=smoothstep(.0,.19,h)*(1.-smoothstep(.75,.975,abs(p.x)));
	float light=exp(-dot(p*vec2(1.45,1.18),p*vec2(1.45,1.18))*1.26);
	float alpha=smoothstep(.02,.86,fire.r)*(.68+.31*burst)+light*.44;
	vec3 rgb=fire*vec3(1.5,1.12,1.)+vec3(.81,.13,.022)*light;
	COLOR=vec4(rgb,smoothstep(.0,.12,UV.y)*fade*energy*min(1.,alpha));
}
