shader_type canvas_item;
render_mode unshaded;
#include "res://fx/daylight.gdshaderinc"

varying float life;
varying vec2 impulse;
varying float weight;
void vertex(){
	float age=battle_clock-INSTANCE_CUSTOM.x;
	weight=INSTANCE_CUSTOM.z;
	impulse=vec2(INSTANCE_CUSTOM.y,INSTANCE_CUSTOM.w);
	life=age/(.41+.29*weight);
	if(life<0. || life>=1.) VERTEX=vec2(0.);
}
void fragment() {
	float t=clamp(life,0.,1.);
	vec2 p=UV*2.-1.;
	bool snow=meadow_phase<0.;
	bool ember=realm_light>.5 && realm_light<1.5;
	vec3 dark=ember?vec3(.28,.13,.19):(snow?vec3(.47,.61,.92):vec3(.46,.51,.68));
	vec3 dust=ember?vec3(.91,.46,.21):(snow?vec3(.89,.94,1.):vec3(1.,.91,.74));
	vec3 hot=ember?vec3(1.,.79,.28):vec3(1.,.99,.91);
	float spread=1.-pow(1.-t,3.);
	float radius=length(p*vec2(1.,1.36));
	float rim=radius-(.09+spread*(.40+.38*weight));
	float side=smoothstep(-.31,.4,-p.x*impulse.x+weight*.34);
	float cloud=exp(-abs(rim)*12.)*(.19+.20*weight)*side;
	float glint=(1.-smoothstep(.012,.042,abs(rim)))*(.27+.28*weight)*side;
	float grit=0.;
	for(int i=0;i<6;i++){
		float a=float(i)*2.4+impulse.y;
		vec2 v=vec2(cos(a),sin(a));
		vec2 q=v*vec2(.62,.38)*spread*(.62+.29*sin(a*13.)+.31*weight);
		q.x-=impulse.x*spread*.27*(1.-weight);
		q.y-=4.*t*(1.-t)*(.26+.19*cos(a*3.));
		float chip=length((p-q)*vec2(1.,1.55));
		grit=max(grit,1.-smoothstep(.015,.055+.02*weight,chip));
	}
	float deposit=(1.-smoothstep(.0,.24,radius))*.38;
	float a=max(grit*.9,max(deposit,glint+cloud))*(1.-smoothstep(.17,1.,t));
	COLOR=vec4(mix(mix(dark,dust,smoothstep(.09,.29,radius)),hot,max(grit,glint)),a);
}
