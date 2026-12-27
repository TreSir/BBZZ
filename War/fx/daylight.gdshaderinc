// Ground coordinates, independent of the camera and of the direction a unit faces.
// Negative phase is snow. In the meadow the sun gets warmer towards late afternoon.
global uniform float battle_clock;
global uniform float battle_pan;
global uniform float meadow_phase;
// 0 for snow or grass, 1 for basalt and 2 for the sky terrace.
global uniform float realm_light;

// Ground and actors share sky occlusion and a single moving reflection.
float lava_glow(vec2 g, float t) {
	return .54+.22*sin(g.x*.014+t*1.66)+.16*sin(g.x*.047-t*2.24);
}
float cloud_band(vec2 g, float t) {
	return .5+.5*cos(g.x*.006+g.y*.023-t*.32+sin(g.x*.011));
}
vec3 pigment(vec3 c, float chroma) {
	float v=dot(c,vec3(.27,.61,.12));
	return mix(vec3(v),c,chroma)*.976+vec3(.016,.013,.017);
}
vec2 cast_direction() {
	if (realm_light > 1.5) return vec2(.52,.19);
	if (realm_light > .5) return vec2(.29,.30);
	return meadow_phase < 0. ? vec2(.69,.24) : vec2(.50,.21) + vec2(.23,.04)*meadow_phase;
}

float sunlight(vec2 ground) {
	if (realm_light > 1.5) return .08+.92*smoothstep(.10,.94,cloud_band(ground,battle_clock));
	if (realm_light > .5) return .23+.42*cloud_band(ground,battle_clock);
	bool snow = meadow_phase < 0.;
	vec2 q = ground * (snow ? vec2(.0054,.016) : vec2(.007,.022)) - vec2(battle_clock*.18,0.);
	float shade = sin(q.x+sin(q.y*.73)) + .51*cos(q.y-q.x*.56)
		+ .23*sin(q.x*3.3+q.y*2.1);
	if (snow) return smoothstep(-1.35,.76,shade+.18);
	// Broken shade near the canopy, fading into the clear central path.
	float canopy = 1.-smoothstep(425.,563.,ground.y);
	shade += (.09+.36*canopy)*cos(ground.x*.073+ground.y*.16+sin(q.x*3.7));
	shade -= .46*canopy;
	return smoothstep(-1.15,.57,shade+.48-meadow_phase*.55);
}
