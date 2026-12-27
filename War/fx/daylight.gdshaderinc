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
vec2 cast_direction() {
	return meadow_phase < 0. ? vec2(.69,.24) : vec2(.50,.21) + vec2(.23,.04)*meadow_phase;
}

float sunlight(vec2 ground) {
	bool snow = meadow_phase < 0.;
	vec2 q = ground * (snow ? vec2(.0054,.016) : vec2(.007,.022)) - vec2(battle_clock*.18,0.);
	float shade = sin(q.x+sin(q.y*.73)) + .51*cos(q.y-q.x*.56)
		+ .23*sin(q.x*3.3+q.y*2.1);
	if (snow) return smoothstep(-1.35,.76,shade+.18);
	shade += .09*cos(ground.x*.073+ground.y*.16);
	return smoothstep(-1.15,.57,shade+.48-meadow_phase*.55);
}
