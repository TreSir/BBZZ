shader_type canvas_item;
#include "res://fx/daylight.gdshaderinc"
#include "res://fx/foundation.gdshaderinc"

uniform float enemy = 0.;
uniform float hit = 0.;
uniform float energy = 0.;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy + vec2(battle_pan,0.);
}

void fragment() {
	vec3 c = COLOR.rgb;
	// UV is in atlas space. Only the bottom-left island is the levitating gem.
	bool gem = UV.y > .46 && UV.x < .32;
	bool stone = UV.y < .46;
	float dye = gem ? 1. : smoothstep(.15,.39,c.b-max(c.r,c.g*.64));
	vec3 red = vec3(c.b,c.g*.41+c.r*.53,c.r*.78+.06*c.g);
	c = mix(c,red,dye*enemy);
	vec3 glow = mix(vec3(.12,.79,1.),vec3(1.,.26,.09),enemy);
	if (gem) {
		float band = .5+.5*cos(UV.y*23.+battle_clock*2.4);
		c += glow * (.048+.085*band+energy*.43);
		c = mix(c,vec3(1.),energy*band*.28);
	} else {
		vec2 foot = foot_coords(world);
		float sun = sunlight(vec2(world.x,crystal_ground.z) - foot.y*cast_direction());
		c *= mix(vec3(.74,.82,.97),vec3(1.06,1.015,.95),sun);
		c += glow*(energy*.36+.08)*dye;
		if (stone) {
			float low = smoothstep(-48.,-4.,foot.y);
			if (meadow_phase < 0.) {
				c = mix(c,vec3(.52,.65,.93),low*.26);
				COLOR.a *= 1.-smoothstep(-1.6,1.7,snow_lip(world));
			} else {
				c = mix(c,vec3(.26,.40,.16),low*.32);
				float edge = foot.y+4.+1.8*sin(world.x*.18)+1.35*cos(world.x*.64);
				COLOR.a *= 1.-smoothstep(-4.,3.,edge);
			}
			c *= 1.-low*.2;
		}
	}
	COLOR.rgb = mix(c,vec3(1.,.91,.82),hit*.66);
}
