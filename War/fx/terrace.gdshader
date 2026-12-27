shader_type canvas_item;
#include "res://fx/daylight.gdshaderinc"
#include "res://fx/foundation.gdshaderinc"
uniform bool forge;
uniform bool moving=true;
uniform float progress;
varying vec2 ground;
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy+vec2(battle_pan,0.);
}
void fragment(){
	vec3 c=COLOR.rgb;
	float t=moving ? battle_clock : 0.;
	float y=clamp((ground.y-375.)/378.,0.,1.);
	float edge=1.-smoothstep(.0,.29,min(y,1.-y));
	float occlusion=footing(foot_coords(ground));
	float band=cloud_band(ground,t);
	if(forge){
		float flare=lava_glow(ground,t);
		c=c*vec3(.92,.87,1.03)+vec3(.01,.03,.065);
		c*=.91+.12*band;
		c+=vec3(.38,.105,.015)*edge*flare*(.76+.46*progress);
		c+=vec3(.17,.065,.01)*smoothstep(.53,.83,c.r)*flare;
		c*=1.-.65*occlusion;
	} else {
		c*=mix(vec3(.76,.827,.963),vec3(1.015,1.,.983),smoothstep(.1,.94,band));
		c*=mix(vec3(1.),vec3(1.,.941,.943),progress);
		c*=1.-vec3(.52,.435,.27)*occlusion;
	}
	COLOR.rgb=pigment(c,.89);
}
