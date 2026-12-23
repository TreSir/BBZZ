shader_type canvas_item;
void fragment(){
	float bank = .045 + .012*sin(UV.x*29.) + .008*cos(UV.x*81.);
	float y = UV.y - bank;
	COLOR.a *= smoothstep(-.024,.055,y);
	COLOR.rgb = mix(COLOR.rgb,vec3(1.,.97,1.),.19 + .3*(1.-smoothstep(.02,.16,y)));
}
