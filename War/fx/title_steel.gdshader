shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
varying vec2 pos;
void vertex(){
	pos=VERTEX;
}
void fragment(){
	float u=mod(seconds-1.16,6.2);
	float d=abs(pos.x-.6*pos.y-mix(40.,1480.,smoothstep(0.,.54,u)));
	float glint=(1.-smoothstep(0.,45.,d))+.47*exp(-d*.008);
	COLOR.rgb+=vec3(.56,.82,1.)*glint*smoothstep(.18,.52,COLOR.b);
}
