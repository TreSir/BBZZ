// x/y are the live gate positions, z is the base of the stonework.
// Both terrain and stone evaluate the very same world-space seam.
global uniform vec3 crystal_ground;

vec2 foot_coords(vec2 p) {
	float dx = min(abs(p.x-crystal_ground.x),abs(p.x-crystal_ground.y));
	return vec2(dx,p.y-crystal_ground.z);
}

float snow_lip(vec2 p) {
	vec2 f = foot_coords(p);
	float drifts = 3.1*sin(p.x*.083)+1.85*sin(p.x*.16+.7)+.73*cos(.41*p.x);
	float end = smoothstep(65.,126.,f.x);
	return f.y + 7. + end*6. + drifts*(.7+.6*end);
}

float footing(vec2 f) {
	float edge = 1.-smoothstep(113.,161.,f.x);
	float contact = 1.-smoothstep(0.,15.,abs(f.y+5.));
	float ambient = 1.-smoothstep(.48,1.,length(f / vec2(174.,26.)));
	return edge*(.56*contact+.44*ambient);
}
