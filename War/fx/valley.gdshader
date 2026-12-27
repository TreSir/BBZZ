shader_type canvas_item;
global uniform float battle_clock;
uniform float afternoon = 0.0;
uniform bool orchard = false;
uniform float pan = 0.0;

void fragment() {
	vec2 pos = UV;
	float t = battle_clock;
	// The paintings end in a strip of turf. Extend only the reflection band
	// past it and let the foreground mesh determine where the water ends.
	float depth = smoothstep(.683,.795,pos.y);
	float water = smoothstep(.683,.713,pos.y);
	float screen_x = UV.x*1980. - pan*.182;
	float y = UV.y*500.;
	// Crossfade independent scales instead of shearing the painted reflections.
	float mid_x = screen_x+pan*.44;
	float near_x = screen_x+pan*.76;
	float phase = mid_x*.034 + y*.68 + t*1.4;
	float mid_wave = sin(phase+sin(y*1.83+t)) + sin(mid_x*.047-y*1.47-t);
	float near_wave = sin(near_x*.038+y*.78+sin(y*1.66-t)) + sin(near_x*.079-y*1.98+t);
	float ripple = mix(mid_wave,near_wave,depth);
	if (pos.y>.68) {
		pos.y = .68 + .053*(1.-exp(-14.*(pos.y-.68)));
		pos.x += water*.0017*ripple;
		pos.y += water*.0014*sin(phase);
	}
	vec3 c = texture(TEXTURE,pos).rgb;
	if (orchard && pos.x > .746 && pos.x < .882 && pos.y > .303 && pos.y < .64) {
		float falls = smoothstep(.08,.38,c.b-c.r) * smoothstep(.52,.81,c.g);
		float streak = sin(pos.y*155. - t*7. + sin(pos.x*270.)*3.);
		c += vec3(.107,.078,.06) * falls * streak;
	}
	c=mix(c,vec3(.147,.67,.72),.79*depth);
	c += vec3(.29,.26,.18)*water*mix(smoothstep(1.35,1.92,mid_wave),smoothstep(1.19,1.95,near_wave),depth);
	c = mix(c,vec3(.85,.935,1.),.085);
	c = mix(c, c*vec3(1.06,.91,.88)+vec3(.055,.006,.034),afternoon);
	float layer=1.-smoothstep(.33,.67,UV.y);
	c=mix(vec3(dot(c,vec3(.27,.61,.12))),c,.84-.12*layer);
	c=mix(c,vec3(.74,.82,.85),.06+.095*layer);
	COLOR = vec4(c,1.);
}
