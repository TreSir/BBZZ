shader_type canvas_item;
global uniform float battle_clock;
uniform float fire=0.;
uniform float ice=0.;
uniform float flash=0.;
uniform float chilled=0.;
uniform float boost=0.;
uniform float tint=0.;
uniform float tuft=0.;
uniform float offset=0.;
void vertex(){
	float a=(1.-smoothstep(.07,.46,UV.x))*smoothstep(.17,.5,UV.y);
	float b=.53*smoothstep(.78,1.,UV.y);
	VERTEX.y+=tuft*(a*sin(battle_clock*6.+offset)+b*cos(battle_clock*7.+offset))*28.;
	VERTEX.x-=tuft*a*(9.+sin(battle_clock*8.)*7.);
}
void fragment(){
	vec3 c=COLOR.rgb;
	float m=dot(c,vec3(.25,.60,.15));
	float f=.5+.5*sin(battle_clock*5.+UV.y*12.+offset);
	c=mix(c,vec3(c.r*1.24+.08,c.g*.87,c.b*.85),tint*.62);
	vec3 hot=mix(vec3(.25,.012,.055),vec3(1.,.26,.025),smoothstep(.12,.69,m));
	hot=mix(hot,vec3(1.,.91,.41),smoothstep(.66,1.,m));
	c=mix(c,hot,fire*(.77+.16*f));
	vec3 cold=mix(vec3(.025,.11,.42),vec3(.15,.85,1.),smoothstep(.14,.66,m));
	cold=mix(cold,vec3(.9,1.,1.),smoothstep(.74,1.,m));
	c=mix(c,cold,ice*.9);
	c=mix(c,vec3(.3,.79,1.),chilled*.51);
	c+=vec3(.22,.11,.01)*boost*(.8+.2*f);
	COLOR.rgb=mix(c,vec3(1.),flash*.85);
}