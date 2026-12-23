shader_type canvas_item;
render_mode unshaded;
global uniform float battle_clock;
uniform sampler2D pressure : filter_linear, repeat_disable;
uniform float season_phase = 0.0;

void vertex() {
	vec2 p = UV;
	float tip = COLOR.r;
	float seed = COLOR.g;
	float kind = COLOR.b;
	float time = battle_clock;
	float depth = (p.y - 399.0) / 360.0;
	float press = textureLod(pressure, vec2(p.x/3680.0, depth), 0.0).r;
	float wave = sin(p.x*.021 - time*2.2 + sin(p.y*.055))*.5
		+ sin(p.x*.042 - time*3.7 + p.y*.028)*.25;
	float gust = smoothstep(.1,1.,sin(p.x*.008 - time*1.36 + p.y*.015));
	float wind = .15 + (.23+.31*gust)*wave + .24*gust + .085*sin(seed*31.+time*5.);
	float h = max(0.,p.y - VERTEX.y);
	if (kind > .1) {
		VERTEX.x += h*tip*(wind + press*(seed-.5)*1.5);
		VERTEX.y += h*tip*(wind*wind*.32 + press*.76);
	}
	// Soft drifting cloud edges, bands of sun and cooler leaf shadows.
	vec2 q = p*vec2(.007,.022) - vec2(time*.18,0.);
	float shade = sin(q.x+sin(q.y*.73)) + .51*cos(q.y-q.x*.56)
		+ .23*sin(q.x*3.3+q.y*2.1) + .09*cos(p.x*.073+p.y*.16);
	float sun = smoothstep(-1.15,.57,shade+.48-season_phase*.55);
	float tuft = sin(p.x*.051+sin(p.y*.14))*cos(p.y*.091+p.x*.017);
	float border = smoothstep(.24,.48,abs(depth-.45));
	float light = .35 + tip*(.245+border*.11) + .16*(seed-.5) + tuft*.052 + wave*.05
		+ sun*.24 + gust*tip*.1 - border*.15 - press*.26;
	vec3 dark = vec3(.105,.335,.236);
	vec3 bright = mix(vec3(.78,.91,.34),vec3(.96,.855,.315),season_phase);
	vec3 c = mix(dark,bright,clamp(light,0.,1.));
	c += vec3(-.048,-.015,.071)*(1.-sun);
	if (kind > .55) {
		vec3 petals = seed < .33 ? vec3(1.,.59,.71) : vec3(1.,.995,.85);
		c = mix(petals,vec3(1.,.63,.08),smoothstep(.71,1.,kind))*(.82+.18*sun);
	}
	float opacity = kind > .1 && kind < .55 ? .84+border*.16 : 1.;
	float margin = 1. - smoothstep(399.,431.,p.y);
	c = mix(c,c*vec3(.77,.93,1.)+vec3(.013,.025,.083),margin);
	if (kind < .1) opacity *= smoothstep(399.,418.,p.y);
	COLOR = vec4(c,opacity);
}
