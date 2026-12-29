shader_type canvas_item;
render_mode unshaded;
// All fragments start in a single local mesh. Derive motion from the event
// age, not wall time. Project lane depth independently of ballistic height.
uniform sampler2D density : filter_linear_mipmap, repeat_enable;
uniform float layer_mode;
varying float life;
varying float glint;
void vertex(){
	float seed=COLOR.b;
	float t=clamp((COLOR.a-seed*.13)/(.46+.49*seed),0.,1.);
	float size=COLOR.g*160.;
	float side=sign(COLOR.r-.5);
	float z=(.21+.79*abs(sin(seed*23.)))*layer_mode;
	float h=4.*t*(1.-t)*(.28+.84*seed);
	float travel=1.-pow(1.-t,2.5);
	float spin=seed*47.+t*(3.+seed*6.);
	mat2 rotate=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)));
	vec2 pos=vec2(side*(.18+.91*cos(seed*29.))*travel,z*travel*.29*abs(COLOR.r-.5)*2.5-h);
	float flip=sin(spin*1.34);
	vec2 facet=vec2(.02+.024*abs(flip),.098)*(.41+.63*seed)*(1.+.26*z);
	if(layer_mode>1.5) {
		// Fragments in the cold intake accelerate inward with the backswing.
		t=fract(seed+COLOR.a*1.28);
		float a=seed*37.7+t*1.74;
		pos=vec2(side*cos(a),.74*sin(a))*(1.12-.94*t*t);
		pos+=rotate*(UV*vec2(.024,.072));
	} else if(layer_mode==0.) {
		// Brief ejected splinters. Stretch along velocity, then tumble and fade.
		float angle=seed*6.283-1.1;
		vec2 ray=vec2(cos(angle)*side,sin(angle));
		vec2 tangent=vec2(-ray.y,ray.x);
		float dist=(.4+.52*abs(sin(31.*seed)))*travel;
		pos=ray*dist+vec2(.27*side,-.19)*travel;
		float extent=.145*(1.-t)+.019;
		pos+=ray*UV.y*extent+tangent*UV.x*.018;
	} else {
		pos+=rotate*(UV*facet);
	}
	VERTEX+=size*pos;
	life=t;
	glint=pow(abs(flip),9.);
}
void fragment(){
	// Two ice planes catch the light independently as the particle turns.
	float height=UV.y;
	float rough=texture(density,UV*.23+life*.12).r-.5;
	float x=UV.x+height*.19+.18*rough;
	float r=abs(x)+.88*abs(height);
	float edge=1.-smoothstep(.54,1.,r);
	float shine=.23+.61*smoothstep(-.16,.08,x)+glint;
	if(layer_mode==0.) shine+=.54;
	float alpha=edge*smoothstep(.0,.09,life)*(1.-smoothstep(.46,1.,life));
	COLOR=vec4(mix(vec3(.02,.25,.44),vec3(.91,1.,1.),min(1.,shine)),alpha);
}
