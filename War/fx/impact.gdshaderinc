// Inputs are local to a pooled actor. All timing is supplied by the battle.
uniform float hit_power = 0.;
uniform float venom = 0.;
uniform float chilled = 0.;

vec3 impact_color(vec3 paint, float luma, float depth, float rim, float hit, float density, float clock) {
	float ink = smoothstep(.045, .38, luma);
	if (chilled > 0.) {
		// Ice climbs from the feet. The face stays readable above the frost.
		float frost = 1.-smoothstep(.13,.76,depth);
		float glint = pow(.5+.5*sin(23.*depth+clock*4.),6.);
		vec3 ice_tone = mix(vec3(.08,.44,.92),vec3(.64,1.,1.),luma);
		paint = mix(paint,ice_tone,(.09+.45*frost+.16*rim)*ink);
		paint += vec3(.08,.22,.25)*frost*glint*ink;
	}
	if (venom > 0.) {
		// Preserve the blue boots when both effects are active.
		float wave = .5+.5*sin(5.*clock-12.*depth);
		float band = smoothstep(.12,.38,depth)*(1.-smoothstep(.63,.96,depth));
		vec3 stain = mix(vec3(.16,.48,.10),vec3(.76,1.,.21),luma);
		paint = mix(paint,stain,(.06+.41*band+.3*rim)*(.28+.72*ink));
		paint += vec3(.13,.25,.025)*wave*wave*(band+.6*rim)*ink;
	}
	if (hit > 0.) {
		// An ivory contact, warm afterimage and a quick sweep up the silhouette.
		float core = smoothstep(.43,.79,hit);
		float sweep = 1.-smoothstep(.02,.29,abs(depth-(1.-hit)*1.28));
		vec3 accent = mix(vec3(1.,.29,.12),vec3(1.,.97,.8),core);
		float amount = min(.94,(.34+.3*core+.23*sweep+.2*rim)*(.71+.44*hit_power));
		paint = mix(paint,accent,amount*smoothstep(0.,.48,hit)*(.42+.58*ink)*(1.-.44*density));
	}
	return paint;
}
