shader_type canvas_item;
render_mode unshaded;
global uniform float battle_clock;

varying vec4 tint;
void vertex(){
	tint=COLOR;
}

void fragment(){
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	float t=battle_clock;
	// Displace only leaf tips and the fabric. Trunks, rope and roots stay put.
	if (p.y < 624.) {
		float branch=sin(p.x*.036+t*1.72)+.4*sin(p.x*.097+t*2.91);
		float leaves=(1.-smoothstep(233.,507.,p.y))*(.65+.35*sin(p.y*.027+1.62*t));
		p.x+=leaves*(branch*1.68+2.9*sin(t*1.41+p.x*.012));
		p.y+=leaves*.94*sin(.047*p.x+2.27*t);
	} else if (p.x<600.) {
		float cloth=smoothstep(387.,557.,p.x);
		p.y+=cloth*(6.*sin(p.x*.039-4.57*t)+2.5*sin(p.x*.022-2.8*t));
	} else {
		p.x+=3.4*(1.-smoothstep(795.,1058.,p.y))*sin(t*1.54+.043*p.x);
	}
	COLOR=texture(TEXTURE,p*TEXTURE_PIXEL_SIZE)*tint;
}
