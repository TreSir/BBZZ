shader_type canvas_item;
render_mode unshaded;

// The same plane cuts every attachment, regardless of the source sheet or UVs.
uniform vec3 anchor; // world-space foot position, painted height
uniform vec3 hue : source_color;
uniform float seed;
uniform float phase;
uniform float enemy;
uniform float rage;
uniform int style;
varying vec2 local;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise(vec2 p) {
	vec2 i=floor(p), r=fract(p);
	r=r*r*(3.-2.*r);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),r.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),r.x),r.y);
}

void vertex() {
	vec2 pos=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
	local=(pos-anchor.xy)/max(1.,anchor.z);
}

void fragment() {
	float aa=clamp(fwidth(local.y)*.85,.004,.04);
	if (COLOR.a<.003) discard;
	float t=phase;
	vec2 p=local*vec2(1.,-1.);
	vec2 uv=p+vec2(seed,-seed*.317);
	// Broad islands with a broken, faceted edge. No screen or atlas sampling.
	float cloud=noise(uv*4.8)-.5;
	vec2 grid=mat2(vec2(.87,.5),vec2(-.58,.84))*uv*14.;
	float split=step(fract(grid).x,fract(grid).y);
	float chip=hash21(floor(grid)+vec2(split*.57,split*7.1));
	float drift=.07*sin(6.*p.x+seed)+.056*p.x;
	if (style==1) drift+=.085*sin(8.*p.y+4.*p.x+seed);
	if (style==2) cloud=noise(uv*vec2(8.,2.8)+vec2(0.,-.9*t))-.5;
	if (style==3) drift+=.095*sin(5.*p.x+seed+4.*t);
	if (style==4) drift=.32*p.x+.13*sin(24.*p.y+seed);
	float field=p.y+drift+cloud*.36+(chip-.5)*.19+.081*(noise(uv*39.)-.5);
	float front=mix(-.21,1.29,smoothstep(.015,.975,t));
	float dist=field-front;
	float mask=smoothstep(-aa,aa,dist);
	float burn=smoothstep(.085,.245,t);
	float heat=burn*(1.-smoothstep(.02,.136,dist));
	float edge=burn*(1.-smoothstep(.009,.045+aa,dist));
	vec3 paint=COLOR.rgb;
	float value=dot(paint,vec3(.25,.63,.12));
	paint*=mix(vec3(1.),vec3(1.15,.84,.84),enemy);
	paint=mix(paint,vec3(1.4,.37,.04)*value+vec3(.10,.012,.045)+smoothstep(.70,.92,value)*vec3(.7,.55,.18),rage*.84);
	vec3 chalk=mix(vec3(.08,.085,.18),hue*.73,value);
	paint=mix(paint,chalk,smoothstep(.12,.69,t)*.68);
	// Darken just behind the bright seam to keep it legible on snow.
	paint*=1.-burn*.40*(1.-smoothstep(.04,.21,dist));
	if (style==4) paint=mix(paint,vec3(.10,.034,.19),.80*burn);
	// A short impact highlight, then the gold-white inner seam and tinted outer glow.
	float blink=1.-smoothstep(.0,.115,t);
	paint=mix(paint,vec3(1.,.92,.76),blink*.58);
	paint=mix(paint,hue*(.85+value*.32),heat);
	paint+=hue*heat*.34;
	paint=mix(paint,mix(hue,vec3(1.,.985,.87),.87),edge);
	COLOR=vec4(paint,COLOR.a*mix(1.,mask,burn)*(1.-smoothstep(.75,.84,t)));
}
