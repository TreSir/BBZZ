shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec2 card_size;
uniform float age;
uniform float hover;
uniform float charge;
uniform float phase;
uniform bool held;
uniform vec3 accent : source_color;

void fragment() {
	vec2 p=UV*(card_size+vec2(36.,86.))-vec2(18.,68.);
	vec2 q=abs(p-card_size*.5)-card_size*.5+vec2(11.);
	float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-11.;
	float burst=1.-smoothstep(.04,.38,age);
	float rim=exp(-abs(d)*.27);
	float fire=held ? .65+.24*sin(phase*13.) : burst;
	vec3 rgb=mix(accent,vec3(1.,.55,.08),max(fire,burst));
	rgb*=rim*(.47*hover+.78*fire+.59*burst);
	float band=(p.y+.49*p.x)/card_size.y+age*4.4-1.45;
	rgb+=vec3(1.,.84,.44)*burst*(.12+.52*exp(-48.*band*band))*(1.-smoothstep(-2.,0.,d));
	if (held) {
		float edge=abs(p.y-card_size.y*(1.-charge));
		rgb+=vec3(1.,.73,.24)*exp(-edge*.095)*(1.-smoothstep(-6.,1.,d))*.46;
	}
	if (age<.46 && p.y<8.) {
		float u=min(age/.46,1.);
		float sparks=0.;
		for (int i=0;i<11;i++) {
			float seed=float(i)*83.147;
			vec2 origin=vec2(card_size.x*(.5+.41*sin(seed)),4.);
			vec2 fly=vec2(18.*sin(seed),-76.+22.*cos(seed))*u;
			fly.y+=34.*u*u;
			float l=length((p-origin-fly)*vec2(.95,.46));
			sparks+=1.-smoothstep(.65,2.8,l);
		}
		rgb+=vec3(1.,.78,.22)*sparks*(1.-u*u);
	}
	COLOR=vec4(rgb,1.);
}
