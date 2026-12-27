shader_type canvas_item;
render_mode unshaded;
global uniform float battle_clock;
uniform bool forge;
uniform bool moving=true;
uniform float progress;
void fragment() {
	vec2 uv=UV;
	float t=moving ? battle_clock : 0.;
	vec3 c=COLOR.rgb;
	if(forge) {
		// Refract the hot lower air only. The skyline and HUD stay anchored.
		float heat=smoothstep(.48,.84,uv.y);
		if(moving) {
			uv.x+=heat*(.00064*sin(uv.y*98.+t*4.2+sin(uv.x*63.))+.00045*sin(uv.y*155.+uv.x*112.-t*6.));
			uv.y+=heat*.0016*sin(uv.x*66.+t*3.2);
		}
		c=texture(TEXTURE,uv).rgb;
		float hot=smoothstep(.69,.95,c.r)*smoothstep(.21,.52,c.g-c.b*.9);
		float river=smoothstep(.838,.871,uv.y);
		float current=sin(uv.y*77.-t*4.3+sin(uv.x*358.+t));
		float ripple=cos(uv.y*261.+3.*sin(uv.x*43.-t*1.7)+t*2.2);
		float light=mix(current,ripple,river)*smoothstep(.29,.57,uv.y);
		c*=mix(vec3(1.,.96,1.03),vec3(.85,.72,.94),progress);
		c+=hot*vec3(.17,.18,.045)*(.43+light*.55+progress*.65);
	} else {
		// The waterfalls begin at painted lips. Mask out the stone piers.
		float water=step(.74,uv.x)*step(uv.x,.88)*smoothstep(.495,.52,uv.y)*(1.-smoothstep(.69,.8,uv.y));
		water*=smoothstep(.53,.83,c.g)*smoothstep(.12,.3,c.b-c.r);
		float streak=sin(uv.y*65.-t*7.5+sin(uv.x*682.)*2.8);
		c+=water*vec3(.16,.125,.098)*(.4+.6*streak);
		float shaft=pow(.5+.5*sin(uv.x*31.+uv.y*5.6+t*.18),8.);
		c+=vec3(1.,.93,.65)*shaft*.07*smoothstep(.18,.65,uv.y);
		c=mix(c,c*vec3(1.03,.89,.94)+vec3(.056,.002,.032),progress*.95);
	}
	float haze=smoothstep(.31,.98,uv.y);
	c=mix(vec3(dot(c,vec3(.27,.61,.12))),c,.81);
	c=mix(c,forge?vec3(.54,.34,.40):vec3(.75,.81,.89),.035+.095*haze);
	COLOR=vec4(c,1.);
}
