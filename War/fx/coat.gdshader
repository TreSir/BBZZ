shader_type canvas_item;
#include "res://fx/daylight.gdshaderinc"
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
varying vec4 modulation;
void vertex(){
	modulation=COLOR;
	float a=(1.-smoothstep(.07,.46,UV.x))*smoothstep(.17,.5,UV.y);
	float b=.53*smoothstep(.78,1.,UV.y);
	VERTEX.y+=tuft*(a*sin(battle_clock*6.+offset)+b*cos(battle_clock*7.+offset))*28.;
	VERTEX.x-=tuft*a*(9.+sin(battle_clock*8.)*7.);
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy + vec2(battle_pan,0.);
}

// Relight the painted values. Sample along screen-space light rays so mirroring,
// individual rig pieces and different pose atlas scales all keep the same key.
vec3 daylight(vec3 paint, vec4 upper, vec4 lower) {
	float height = feet.y-world.y;
	float sun = sunlight(vec2(world.x,feet.y) + height*cast_direction());
	vec2 local = vec2(world.x-feet.x,height) / feet.z;
	float face = smoothstep(-.25,.91,local.y-.58*local.x);
	float bounce = 1.-smoothstep(.02,.52,local.y);
	float rim = (1.-upper.a)*smoothstep(.02,.47,local.y);
	float underside = (1.-lower.a);
	bool snow = meadow_phase < 0.;
	vec3 key = snow ? vec3(1.,.76,.54) : mix(vec3(1.,.918,.58),vec3(1.,.70,.32),meadow_phase);
	vec3 sky = snow ? vec3(.67,.75,.90) : vec3(.667,.765,.849);
	vec3 reflected = snow ? vec3(.50,.76,1.) : vec3(.65,.82,.29);
	if (realm_light > 1.5) {
		key=vec3(1.,.94,.74);
		sky=vec3(.72,.8,.97);
		reflected=vec3(.78,.93,1.);
	} else if (realm_light > .5) {
		key=vec3(1.12,.68,.46);
		sky=vec3(.78,.692,.80);
		reflected=vec3(1.,.36,.09);
	}
	float value = dot(paint,vec3(.25,.60,.15));
	float bevel = clamp(dot(lower.rgb-upper.rgb,vec3(.25,.60,.15)),-.42,.42);
	float key_strength = sun * (.11+.437*face+.19*bevel);
	vec3 c = paint * (sky + key * key_strength);
	c += vec3(.032,.045,.085) * (1.-value) * (.56+.55*face);
	// Darken contact points and lift the lower planes with local reflected light.
	float fill = .115+.042*sun;
	if(realm_light>.5 && realm_light<1.5) {
		float heat=lava_glow(feet.xy,battle_clock);
		fill=.11+heat*.19;
		c+=vec3(.53,.133,.026)*heat*underside*(1.-.7*face);
	} else if (snow) {
		c+=vec3(.065,.094,.125)*underside;
	} else if (realm_light>1.5) {
		c+=vec3(.053,.036,.009)*sun*face;
	}
	c+=reflected*(bounce*fill+underside*.048)*(.92-.43*value);
	c*=.80+.20*smoothstep(-.035,.125,local.y);
	c += mix(vec3(.43,.66,1.)*.14,key*.31,sun)*rim;
	c += key * sun * (face*face*.042 + .09*max(0.,bevel));
	// Roll off highlights on white fur and polished metal without clipping the paint.
	vec3 peak = max(c - .71,vec3(0.));
	return c - peak + .31*(1.-exp(-peak/.31));
}

void fragment(){
	vec2 delta = 1.28*dFdx(UV)+1.68*dFdy(UV);
	vec4 upper = texture(TEXTURE,UV-delta);
	vec4 lower = texture(TEXTURE,UV+delta);
	vec4 paint=texture(TEXTURE,UV,-.38);
	COLOR.a=paint.a*modulation.a;
	vec3 c=paint.rgb*modulation.rgb;
	float m=dot(c,vec3(.25,.60,.15));
	float f=.5+.5*sin(battle_clock*5.+UV.y*12.+offset);
	c=pigment(c,.91);
	vec3 hot=mix(vec3(.25,.012,.055),vec3(1.,.26,.025),smoothstep(.12,.69,m));
	hot=mix(hot,vec3(1.,.91,.41),smoothstep(.66,1.,m));
	c=daylight(c,upper,lower);
	float haze=crowd*(1.-smoothstep(433.,680.,feet.y));
	vec3 air=realm_light>.5 && realm_light<1.5 ? vec3(.47,.29,.37) :
		(meadow_phase<0. || realm_light>1.5 ? vec3(.65,.72,.87) : vec3(.41,.53,.42));
	c=mix(c,air,.28*haze);
	// Keep team hues at the outside contour. Preserve neutral whites and fur.
	float seam=1.-min(upper.a,lower.a);
	vec3 team=mix(vec3(.13,.61,.94),vec3(.97,.22,.14),tint);
	float edge=smoothstep(.12,.85,seam)*(.21+.15*tint);
	c=mix(c,team,edge*(1.-.45*m));
	c+=vec3(.046,-.013,-.016)*tint;
	c=mix(c,hot,fire*(.77+.16*f));
	vec3 cold=mix(vec3(.025,.11,.42),vec3(.15,.85,1.),smoothstep(.14,.66,m));
	cold=mix(cold,vec3(.9,1.,1.),smoothstep(.74,1.,m));
	c=mix(c,cold,ice*.9);
	c=mix(c,vec3(.3,.79,1.),chilled*.51);
	c+=vec3(.112,.062,.004)*boost*(.8+.2*f);
	// Brief travelling highlight, leaving the ink silhouette legible.
	float depth=(feet.y-world.y)/feet.z;
	float streak=1.-smoothstep(.0,.38,abs(depth-(1.-flash)*1.24));
	COLOR.rgb=mix(c,vec3(1.,.945,.80),clamp(flash,0.,1.)*(.27+.43*streak)*(1.-.39*crowd)*(.48+.52*m));
}
