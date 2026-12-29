shader_type canvas_item;
#include "res://fx/daylight.gdshaderinc"
// Combined daylight battle coat + cloth vertex flow for live-skeleton fabric (02_星羽法师).
uniform vec3 feet = vec3(0.,0.,80.);
varying vec2 world;
uniform float fire=0.;
uniform float ice=0.;
uniform float flash=0.;
uniform float chilled=0.;
uniform float boost=0.;
uniform float tint=0.;
uniform float crowd=0.;
uniform float tuft=0.;
uniform float offset=0.;

uniform float flow_phase = 0.0;
uniform float clock_weight = 1.0;
uniform float clock_speed = 4.6;
uniform vec2 uv_origin = vec2(0.32, 0.55);
uniform vec2 uv_span = vec2(0.34, 0.42);
uniform vec2 pin_axis = vec2(-0.55, 0.83);
uniform float pin_start = 0.14;
uniform float pin_end = 0.94;
uniform float pin_power = 1.35;
uniform float flow_amp = 16.0;
uniform float flutter_amp = 7.0;
uniform float wave_freq = 4.8;
uniform float wind_push = 8.0;
uniform float wind_lift = 4.0;
uniform vec2 flow_dir = vec2(-0.92, 0.39);
uniform float sheen_strength = 0.16;
uniform float shadow_strength = 0.12;
uniform vec4 sheen_color : source_color = vec4(0.84, 0.72, 1.0, 1.0);
varying float v_crest;
varying float v_pin;

void vertex(){
	vec2 rel = (UV - uv_origin) / max(uv_span, vec2(0.001));
	float along = max(0.0, dot(rel, normalize(pin_axis)));
	float across = dot(rel, vec2(-pin_axis.y, pin_axis.x));
	float pin = pow(smoothstep(pin_start, pin_end, along), pin_power);
	float phase = flow_phase + battle_clock * clock_speed * clock_weight + offset;
	float main_wave = sin(phase - along * wave_freq + across * 1.15);
	float sub_wave = sin(phase * 2.0 - along * (wave_freq * 1.65) - across * 1.85);
	float ripple = main_wave * flow_amp + sub_wave * flutter_amp;
	vec2 d_main = normalize(flow_dir);
	vec2 d_perp = vec2(-d_main.y, d_main.x);
	vec2 disp = d_perp * ripple + d_main * (wind_push + main_wave * (flow_amp * 0.40));
	disp.y -= wind_lift * (0.5 + 0.5 * along);
	VERTEX += disp * pin;
	v_crest = main_wave * 0.72 + sub_wave * 0.28;
	v_pin = pin;
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy + vec2(battle_pan,0.);
}

vec3 daylight(vec3 paint, vec4 upper, vec4 lower) {
	float height = feet.y-world.y;
	float sun = sunlight(vec2(world.x,feet.y) + height*cast_direction());
	vec2 local = vec2(world.x-feet.x,height) / feet.z;
	float face = smoothstep(-.25,.91,local.y-.58*local.x);
	float bounce = 1.-smoothstep(.0,.42,local.y);
	float rim = (1.-upper.a)*smoothstep(.02,.47,local.y);
	float underside = (1.-lower.a);
	bool snow = meadow_phase < 0.;
	vec3 key = snow ? vec3(1.,.76,.54) : mix(vec3(1.,.918,.58),vec3(1.,.70,.32),meadow_phase);
	vec3 sky = snow ? vec3(.676,.75,.914) : vec3(.667,.765,.849);
	vec3 reflected = snow ? vec3(.50,.76,1.) : vec3(.59,.85,.22);
	if (realm_light > 1.5) {
		key=vec3(1.,.94,.74); sky=vec3(.72,.8,.97); reflected=vec3(.78,.93,1.);
	} else if (realm_light > .5) {
		key=vec3(1.12,.68,.46); sky=vec3(.78,.692,.80); reflected=vec3(1.,.36,.09);
	}
	float value = dot(paint,vec3(.25,.60,.15));
	float bevel = clamp(dot(lower.rgb-upper.rgb,vec3(.25,.60,.15)),-.42,.42);
	float key_strength = sun * (.11+.437*face+.19*bevel);
	vec3 c = paint * (sky + key * key_strength);
	c += vec3(.032,.045,.085) * (1.-value) * (.56+.55*face);
	c += reflected * (bounce*.12 + underside*.065) * (.65+.35*sun);
	if(realm_light>.5 && realm_light<1.5) {
		float heat=lava_glow(feet.xy,battle_clock);
		c+=vec3(.53,.133,.026)*heat*underside*(1.-.7*face);
	} else if (realm_light>1.5) {
		c+=vec3(.053,.036,.009)*sun*face;
	}
	c += mix(vec3(.43,.66,1.)*.14,key*.44,sun)*rim;
	c += key * sun * (face*face*.042 + .09*max(0.,bevel));
	vec3 peak = max(c - .71,vec3(0.));
	return c - peak + .31*(1.-exp(-peak/.31));
}

void fragment(){
	vec2 delta = 1.28*dFdx(UV)+1.68*dFdy(UV);
	vec4 upper = texture(TEXTURE,UV-delta);
	vec4 lower = texture(TEXTURE,UV+delta);
	vec4 tex = COLOR;
	vec3 c = tex.rgb;
	float m = dot(c,vec3(.25,.60,.15));
	float f = .5+.5*sin(battle_clock*5.+UV.y*12.+offset);
	c = mix(c,vec3(c.r*1.24+.08,c.g*.87,c.b*.85),tint*.62);
	vec3 hot = mix(vec3(.25,.012,.055),vec3(1.,.26,.025),smoothstep(.12,.69,m));
	hot = mix(hot,vec3(1.,.91,.41),smoothstep(.66,1.,m));
	c = daylight(c,upper,lower);
	float crest = smoothstep(-0.15, 0.95, v_crest) * v_pin;
	float trough = smoothstep(0.10, -0.95, v_crest) * v_pin;
	c = mix(c, c * (1.0 - shadow_strength), trough);
	c += sheen_color.rgb * sheen_strength * crest;
	c = mix(c,hot,fire*(.77+.16*f));
	vec3 cold = mix(vec3(.025,.11,.42),vec3(.15,.85,1.),smoothstep(.14,.66,m));
	cold = mix(cold,vec3(.9,1.,1.),smoothstep(.74,1.,m));
	c = mix(c,cold,ice*.9);
	c = mix(c,vec3(.3,.79,1.),chilled*.51);
	c += vec3(.112,.062,.004)*boost*(.8+.2*f);
	float depth = (feet.y-world.y)/feet.z;
	float streak = 1.-smoothstep(.0,.38,abs(depth-(1.-flash)*1.24));
	COLOR.rgb = mix(c,vec3(1.,.945,.80),clamp(flash,0.,1.)*(.27+.43*streak)*(1.-.39*crowd)*(.48+.52*m));
}
