shader_type canvas_item;
void fragment(){
	float bank = .06+.02*sin(UV.x*59.)+.01*cos(UV.x*101.);
	COLOR.a *= smoothstep(0.,bank,UV.y);
}