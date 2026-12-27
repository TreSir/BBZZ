shader_type canvas_item;
#include "res://fx/daylight.gdshaderinc"
#include "res://fx/foundation.gdshaderinc"
uniform sampler2D pressure : filter_linear, repeat_disable;


void vertex() {
	vec2 p = UV;
	float tip = COLOR.r;
	float seed = COLOR.g;
	float kind = COLOR.b;
	float time = battle_clock;
	float depth = (p.y - 399.0) / 360.0;
	vec2 st = vec2(p.x/3680.0, clamp(depth,.0112,.9888)*.5);
	vec4 contact = textureLod(pressure, st, 0.0);
	float press = contact.r;
	float lean = contact.g * 2.0 - 1.0;
	float bend = sign(lean) * max(0.0,abs(lean) - .04);
	float track = textureLod(pressure, st + vec2(0.,.5), 0.0).r;
	float impulse = contact.b;
	float flatten = max(press, track * .82);
	float spring = sin(press * 5.4 - 1.2) * press * (1.0 - press);
	float wave = sin(p.x*.021 - time*2.2 + sin(p.y*.055))*.5
		+ sin(p.x*.042 - time*3.7 + p.y*.028)*.25;
	float gust = smoothstep(.1,1.,sin(p.x*.008 - time*1.36 + p.y*.015));
	float wind = .15 + (.23+.31*gust)*wave + .24*gust + .085*sin(seed*31.+time*5.);
	float h = max(0.,p.y - VERTEX.y);
	if (kind > .1) {
		float flex = wind*(1.0-flatten) + bend*(.93 + .16*seed) + spring*(seed-.5);
		VERTEX.x += h*tip*flex;
		VERTEX.y += h*tip*clamp(wind*wind*.32 + flatten*.79 + impulse*.69 + spring*.34, -.12,.96);
	}
	// Soft drifting cloud edges, bands of sun and cooler leaf shadows.
	float sun = sunlight(p);
	float tuft = sin(p.x*.051+sin(p.y*.14))*cos(p.y*.091+p.x*.017);
	float border = smoothstep(.24,.48,abs(depth-.45));
	float light = .35 + tip*(.245+border*.11) + .16*(seed-.5) + tuft*.052 + wave*.05
		+ sun*.24 + gust*tip*.1 - border*.15 - flatten*.27 - track*.26
		+ impulse*(tip*.49-.13) + abs(bend)*tip*.22;
	vec3 dark = vec3(.105,.335,.236);
	vec3 bright = mix(vec3(.78,.91,.34),vec3(.96,.855,.315),meadow_phase);
	vec3 c = mix(dark,bright,clamp(light,0.,1.));
	c = mix(c,c*vec3(.69,.87,1.08),flatten*.82);
	c += vec3(.22,.16,.04)*tip*track*seed;
	c += vec3(-.048,-.015,.071)*(1.-sun);
	if (kind > .55) {
		vec3 petals = seed < .33 ? vec3(1.,.59,.71) : vec3(1.,.995,.85);
		c = mix(petals,vec3(1.,.63,.08),smoothstep(.71,1.,kind))*(.82+.18*sun);
	}
	float opacity = kind > .1 && kind < .55 ? .84+border*.16 : 1.;
	if (kind > .4 && kind < .55) {
		float behind = textureLod(pressure, st - vec2(0.,9.0/720.0), 0.0).r;
		opacity = .84 * smoothstep(.11,.55,behind-press*.69) * smoothstep(.27,.74,behind);
		VERTEX.y -= tip * h * flatten * .7;
		c = mix(vec3(.20,.44,.13),vec3(.72,.88,.22),tip*(.5+.5*seed));
	}
	vec2 foot = foot_coords(p);
	if (foot.x < 175. && abs(foot.y) < 28.) {
		c *= 1. - vec3(.55,.39,.22)*footing(foot)*(1.-tip*.84);
	}
	float margin = 1. - smoothstep(399.,431.,p.y);
	c = mix(c,c*vec3(.77,.93,1.)+vec3(.013,.025,.083),margin);
	if (kind < .1) opacity *= smoothstep(399.,418.,p.y);
	COLOR = vec4(pigment(c,.78),opacity);
}
