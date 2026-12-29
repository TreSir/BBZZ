shader_type canvas_item;
render_mode unshaded;

// Crystal thorns and poison. Shared draw batches carry the simulation phase
// in vertex alpha. Mode 0 expects a projected ground quad, 1 a beam, 2 a mote.
uniform float style = 0.0;
uniform vec3 venom : source_color = vec3(0.30, 1.0, 0.52);
uniform vec3 amethyst : source_color = vec3(0.76, 0.27, 1.0);
uniform float crystal_ridge : hint_range(0.,1.) = 0.72;

void fragment(){
	float t = COLOR.a;
	vec2 p = UV;
	vec3 col = vec3(0.);
	float opacity = 0.;
	vec3 ivory = vec3(1.,.99,.82);
	vec3 ink = vec3(.12,.025,.24);
	if(style < .5){
		// Two chipped, slightly out-of-phase fronts in perspective.
		float theta = atan(p.y,p.x+.0001);
		float arrival = 1.-pow(1.-min(1.,t*1.85),3.);
		float wobble = .021*sin(theta*13.+1.8*t)+.013*cos(theta*9.-3.*t);
		float delta = length(p)-(.22+.62*arrival+wobble);
		float fringe = smoothstep(.25,.57,.5+.5*cos(7.*theta+8.*t));
		float ripple = exp(-abs(delta+.15)*60.)*fringe;
		float edge = exp(-abs(delta)*67.);
		float curl = exp(-abs(delta+.085)*11.);
		float flash = 1.-smoothstep(.05,.4,t);
		float fade = 1.-smoothstep(.22,.87,t);
		col = mix(ink,amethyst,.4+.6*fringe);
		col = mix(col,venom,clamp(edge+ripple+.25*curl,0.,1.));
		col = mix(col,ivory,edge*flash);
		opacity = fade*min(1.,edge*1.35 + ripple + curl*.44);
	}else if(style < 1.5){
		// The ridge curves away from the shaft. A banded shell breaks into
		// a green crystal and a violet, chipped point like the back quills.
		float x=p.x;
		float y=p.y-.21*sin(x*3.14159);
		float life=1.-smoothstep(.46,.98,t);
		float w=(.04+.59*smoothstep(.0,.39,x))*(1.-smoothstep(.36,1.,x));
		float crease = y + .17*sin(4.1*x);
		float dist=abs(y)-w;
		float aa=max(.015, fwidth(dist)*.65);
		float mask=(1.-smoothstep(-aa,aa,dist))*smoothstep(.02,.32,x);
		float facet = smoothstep(-.035,.035,crease);
		float rim = smoothstep(-.17,-.025,dist);
		float crack = abs(.57-x+.14*abs(y)-.1*y);
		float gem = smoothstep(.36,.58,x-.12*abs(y));
		col = mix(ink,venom,.38+.56*facet);
		col = mix(col,mix(ink,amethyst,.54+.46*facet),gem);
		col = mix(col,ivory,clamp(.61*exp(-crack*48.)+crystal_ridge*exp(-abs(crease)*20.)+.65*rim,0.,1.));
		float glow = .7*exp(-abs(y)*2.8)*sin(x*3.141592);
		col = mix(mix(venom,amethyst,gem),col,mask);
		opacity = min(1.,mask+glow)*life;
	}else{
		float d=length(p);
		float mask = 1.-smoothstep(.64,.94,d);
		float rim = smoothstep(.25,.77,d);
		float spec = 1.-smoothstep(.07,.31,length(p+vec2(.22,.28)));
		float seam = smoothstep(.01,.55,p.y);
		col = mix(ink,amethyst,.2+rim*.8);
		col = mix(col,venom,rim*seam);
		col = mix(col,ivory,spec);
		opacity = mask*(.63+.36*rim+spec)*smoothstep(.0,.14,t)*(1.-smoothstep(.66,1.,t));
	}
	COLOR=vec4(col*COLOR.rgb,clamp(opacity,0.,1.));
}
