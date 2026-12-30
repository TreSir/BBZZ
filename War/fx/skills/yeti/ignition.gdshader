shader_type canvas_item;
render_mode unshaded;
#include "res://fx/daylight.gdshaderinc"
uniform bool in_field=false;
uniform float damage_flash=0.;
uniform float chill=0.;
uniform float progress = 0.0;
uniform float ground = 580.0;
uniform float height = 340.0;
#include "res://fx/impact.gdshaderinc"
uniform float flash = 0.0;
uniform float rally = 0.;
uniform float tint = 0.;
uniform float clock = 0.0;
varying vec2 pos;
void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}
void fragment(){
	vec3 c = COLOR.rgb;
	float h = (ground-pos.y)/height;
	float w = .048*sin(pos.x*.049+clock*7.)+.018*sin(pos.x*.129-clock*5.);
	float front = progress*1.65-.22-h+w;
	float power = smoothstep(-.1,.1,front);
	float edge = 1.-smoothstep(.0,.11,abs(front));
	float lum = dot(c,vec3(.25,.60,.15));
	float snow = smoothstep(.29,.82,lum);
	float heat = .5+.5*sin(pos.x*.048+pos.y*.021+clock*6.);
	vec3 hot = mix(vec3(.113,.042,.16),vec3(.67,.085,.069),smoothstep(.15,.57,lum));
	hot=mix(hot,vec3(1.,.31,.045),smoothstep(.48,.75,lum));
	hot=mix(hot,vec3(1.,.94,.58),smoothstep(.68,.98,lum+.04*heat));
	// Keep the dark indigo face, fists and original ink contour distinct.
	hot=mix(hot,c*vec3(1.12,.77,.84),.74*(1.-snow));
	// Frost pools in the midtones as the ice closes in. The advancing
	// heat front burns through it without bleaching the eyes or outlines.
	float frost=chill*snow*(1.-power);
	vec3 cold=mix(c,c*vec3(.54,.91,1.12)+vec3(.0,.085,.18),frost);
	vec3 result=mix(cold,hot,power);
	result+=vec3(.09,.39,.48)*frost*heat*(1.-lum);
	result+=edge*vec3(1.,.86,.48)*(.3+.7*lum);
	result += vec3(.17,.10,.01)*rally;
	result *= mix(vec3(1.),vec3(1.03,.93,.91),tint);
	if(in_field){
		float sun=sunlight(vec2(pos.x+battle_pan,ground));
		result*=.88+.12*sun;
		vec3 bounce=realm_light>1.5?vec3(.84,.91,1.):(realm_light>.5?vec3(1.,.34,.05):(meadow_phase<0.?vec3(.56,.74,1.):vec3(.67,.81,.27)));
		result+=bounce*.105*(1.-smoothstep(.0,.36,h));
	}
	result=impact_color(result,lum,h,0.,damage_flash,0.,clock);
	COLOR.rgb=mix(result,vec3(1.,.98,.82),flash*(.34+lum*.66));
}
