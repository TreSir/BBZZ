shader_type canvas_item;
render_mode unshaded;
#include "res://fx/impact.gdshaderinc"
uniform float clock;
uniform float damage_flash;
uniform float tint;
uniform float rally;
uniform int part;
varying float h;
void vertex(){
	h=1.-UV.y;
}
void fragment(){
	vec3 c=COLOR.rgb;
	float t=clock;
	float cold=smoothstep(.3,.72,t)*(1.-smoothstep(1.12,1.55,t));
	float ignite=smoothstep(1.17,1.31,t);
	float flash=exp(-abs(t-.91)*17.);
	float lum=dot(c,vec3(.23,.64,.13));
	if(part==2){
		if(t<.69){
			vec2 a=(UV-vec2(.657,.578))/vec2(.077,.055);
			vec2 b=(UV-vec2(.86,.596))/vec2(.037,.047);
			float eyelid=1.-smoothstep(.99,1.25,min(length(a),length(b)));
			c=mix(c,vec3(.09,.135,.29),smoothstep(.155,.295,t)*eyelid);
		}
		if(t>=1.17){
			vec2 a=(UV-vec2(.628,.554))/vec2(.057,.044);
			vec2 b=(UV-vec2(.819,.565))/vec2(.032,.039);
			float eye=min(length(a),length(b));
			c+=ignite*vec3(1.,.16,.01)*exp(-eye*1.08)*1.55;
			c=mix(c,vec3(1.,1.,.82),ignite*(1.-smoothstep(.51,1.,eye)));
		}
	}else if(part==1){
		float facets=smoothstep(.36,.76,c.g)*smoothstep(.52,.72,UV.y);
		float glint=pow(.5+.5*sin(14.*UV.x+8.*UV.y-12.*t),9.);
		c+=vec3(.38,.48,.52)*facets*ignite*(.21+glint);
	}
	c+=vec3(-.12,.084,.14)*cold*lum+vec3(.31,.69,.82)*flash*lum;
	c+=vec3(.13,.08,.016)*rally;
	c*=mix(vec3(1.),vec3(1.015,.94,.93),tint);
	COLOR.rgb=impact_color(c,lum,h,0.,damage_flash,0.,clock);
}
