shader_type canvas_item;
render_mode unshaded;
#include "res://fx/daylight.gdshaderinc"

// A low ribbon anchored at the curb. Two speeds separate distant mist from
// loose particles crossing the foot of the walls, without tinting the lane.
float seed(float id){
	return fract(sin(id*91.31+47.52)*2637.62);
}
void fragment(){
	bool frost=meadow_phase<0.;
	bool hot=realm_light>.5 && realm_light<1.5;
	bool high=realm_light>1.5;
	float t=battle_clock;
	vec2 p=UV*vec2(1600.,156.);
	float x=p.x+battle_pan*.63;
	float drift=x*.009+t*(frost?.73:.28);
	float ridge=88.+8.*sin(.51*drift)+4.*sin(.034*x-t);
	float d=(p.y-ridge);
	float swirls=.46+.25*sin(d*.094+drift)+.19*cos(d*.21-drift*1.67)+.09*sin(d*.4+drift*2.9);
	float mist=exp(-abs(d)*.046)*swirls;
	vec3 color=frost?vec3(.85,.93,1.):vec3(.97,.92,.67);
	float a=mist*(frost?.54:.21);
	if(high){
		float shaft=.5+.5*sin(x*.016+p.y*.008+t*.47+sin(x*.027));
		a=.54*mist+.115*pow(shaft,9.)*sin(UV.y*3.14159);
		color=vec3(1.,.96,.84);
	}
	if(hot){
		a=.30*mist+.06*swirls*smoothstep(40.,94.,p.y)*(1.-smoothstep(95.,148.,p.y));
		color=vec3(1.,.42,.095);
	}
	// One mote per cell with independent phase, upward lift and parallax.
	float across=p.x+battle_pan*.88+t*(frost?45.:-13.);
	float id=floor(across/73.);
	float phase=fract(t*(.32+seed(id)*.29)+seed(id+2.));
	vec2 v=vec2(mod(across,73.)-35.+17.*sin(id+phase*4.),p.y-103.+phase*(36.+66.*seed(id+4.)));
	float size=1.2+1.5*seed(id+8.);
	float dot_a=1.-smoothstep(.18*size,size,length(v*(hot?vec2(1.,.5):vec2(.86,1.))));
	float bloom=exp(-length(v)*.15)*.36;
	float lit=(dot_a+bloom)*sin(phase*3.14159)*(.38+.35*seed(id+17.));
	if(frost)lit*=.53;
	color=mix(color,hot?vec3(1.,.86,.43):vec3(1.,1.,.91),dot_a);
	COLOR=vec4(color,max(a,lit)*smoothstep(0.,14.,p.y)*(1.-smoothstep(137.,156.,p.y)));
}
