shader_type canvas_item;
render_mode unshaded;
uniform float clock;

void fragment(){
	// Draw the faceted ice with its own traveling refraction, keeping the
	// painted halo off the battlefield. Erode from the root into loose flakes.
	vec2 q=vec2(UV.x,1.-UV.y);
	float h=dot(q,vec2(.39,.61));
	float fleck=fract(sin(dot(floor(q*vec2(63.,44.)),vec2(12.36,7.31)))*4712.);
	float crack=.13*abs(sin(16.*q.x+12.*q.y))+.14*fleck;
	float melt=smoothstep(2.18,2.93,clock);
	float edge=h+crack-melt*1.38;
	float light=exp(-abs(h-clock*2.54+2.51)*15.);
	float glint=pow(.5+.5*cos(q.x*12.+q.y*4.-clock*8.),10.);
	float alpha=smoothstep(.32,.92,COLOR.a)*smoothstep(-.09,.07,edge);
	vec3 c=mix(COLOR.rgb,vec3(.42,.91,1.),.21);
	c+=vec3(.45,.8,1.)*(.26*glint+.7*light+.48*exp(-abs(edge)*18.));
	COLOR=vec4(c,alpha);
}
