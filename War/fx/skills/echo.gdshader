shader_type canvas_item;
render_mode unshaded;

uniform float age : hint_range(0,1);
varying vec2 field;
void vertex() {
	field = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}
void fragment() {
	vec4 tex = COLOR;
	float row = floor(field.y*.38);
	float streak = fract(sin(row*43.61)*1934.83);
	float ragged = fract(sin(floor(field.y*.16)*121.4+floor(field.x*.025))*735.21);
	float shred = smoothstep(age-.19,age+.04,streak*.43+ragged*.57);
	vec3 ink = mix(vec3(.04,.012,.076),vec3(.57,.012,.08),tex.r*.76);
	ink += vec3(.56,.085,.097)*smoothstep(.63,.98,tex.r);
	ink += vec3(.6,.085,.03)*pow(streak,9.);
	COLOR = vec4(ink,tex.a*shred*(1.-age)*.8);
}