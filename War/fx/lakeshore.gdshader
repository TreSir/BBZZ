shader_type canvas_item;
render_mode unshaded;
global uniform float battle_clock;
uniform float phase = 0.;

varying vec2 field;
void vertex(){field=VERTEX;}

// UV.x is distance along the field, UV.y is signed distance inland.
// Even when the camera moves the shoal, wet stones and turf share one origin.
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void fragment(){
	float x=UV.x;
	float y=UV.y;
	float t=battle_clock;
	float grit=noise(UV*vec2(.29,.57));
	float patch=noise(field*vec2(.027,.087));
	float light=noise(field*vec2(.01,.032));
	float small=sin(x*.072-t*1.7)+.67*sin(x*.141+t*.87);
	float d=y+(patch-.5)*4.+(grit-.5)*1.4+small*.49;
	float wash=d+.9*sin(x*.017+t*1.23);
	vec3 sand=mix(vec3(.58,.46,.285),vec3(.97,.851,.592),light*.82+grit*.33);
	vec3 bed=mix(vec3(.095,.495,.49),vec3(.54,.84,.62),patch*.32+light*.75);
	vec3 water=mix(bed,sand,smoothstep(-15.,3.,d)*.64);
	water+=.038*(grit-.5);
	// Narrow broken reflections touch the bank, with no black outline.
	float ripple=noise(vec2(x*.032-t*.46,field.y*.57+small*.16+t*.35));
	water+=vec3(.6,.74,.66)*smoothstep(.68,.95,ripple)*.83;
	water*=1.-.16*smoothstep(-6.,-.2,d);
	vec3 c=mix(water,sand*.84,smoothstep(-.6,.7,wash));
	c=mix(c,sand,smoothstep(.7,3.5,d));
	float foam=1.-smoothstep(.25,1.37,abs(wash+.66));
	float lace=1.-smoothstep(.11,.96,abs(wash+4.+1.27*small));
	c=mix(c,vec3(.92,1.,.944),foam*(.12+.75*ripple)+lace*smoothstep(.56,.8,patch)*.58);
	float edge=COLOR.r*22.;
	float slope=y-edge+(patch-.5)*4.+(grit-.5)*2.;
	vec3 moss=mix(vec3(.18,.38,.23),vec3(.55,.71,.26),light*.74+grit*.33);
	c=mix(c,moss*.79,smoothstep(-2.4,.0,slope));
	c=mix(c,moss,smoothstep(-.4,4.,slope));
	c=mix(c,c*vec3(1.08,.91,.86)+vec3(.018,.0,.015),phase);
	COLOR=vec4(c,smoothstep(-37.,-6.,y));
}
