shader_type canvas_item;
render_mode unshaded;

// Skeleton clips key the gem's pulse and the eyelids. No wall-clock dependence.
uniform float ignition : hint_range(0.,1.)=0.;
uniform float blink : hint_range(0.,1.)=0.;
uniform bool face=false;

void fragment() {
	vec2 texel=UV*1254.;
	vec2 pos=texel;
	vec2 pupil=vec2(618.,1091.);
	float iris=0.;
	if (face) {
		vec2 center=texel.x<1127.?vec2(1074.,355.):vec2(1153.,356.);
		vec2 scale=texel.x<1127.?vec2(53.,29.):vec2(16.,26.);
		vec2 p=(pos-center)/scale;
		p.y-=(texel.x<1127.?.66:-.5)*p.x;
		float w=1.-smoothstep(.72,1.37,length(p));
		pos.y+=clamp(p.y*9.,-1.,1.)*blink*w*scale.y*.68;
		iris=w*(1.-blink)*smoothstep(.14,.65,texture(TEXTURE,pos/1254.).g-texture(TEXTURE,pos/1254.).r);
	} else {
		vec2 c=(pos-pupil)/vec2(77.,87.);
		iris=(1.-smoothstep(.05,1.02,length(c)));
	}
	vec4 art=texture(TEXTURE,pos/1254.);
	float light=iris*(.13+ignition*1.08)*smoothstep(.18,.77,art.g);
	art.rgb+=vec3(.54,.93,1.)*light;
	COLOR=art;
}
