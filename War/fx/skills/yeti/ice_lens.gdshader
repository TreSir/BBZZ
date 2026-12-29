shader_type canvas_item;
render_mode unshaded;
// One short local refraction before the foreground strike. Screen derivative
// tracks camera zoom and mirroring, keeping the displacement in world units.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D flow : repeat_enable, filter_linear;
void fragment(){
	float t=COLOR.a;
	vec2 p=UV;
	vec2 eddy=texture(flow,p*.24+vec2(.5-t*.16,.68)).rg-.5;
	float r=length(p)+.09*eddy.x;
	float front=.15+.70*(1.-(1.-t)*(1.-t));
	float mask=(1.-smoothstep(.02,.22,abs(r-front)))*(1.-smoothstep(.76,1.,r))*(1.-t);
	vec2 offset=(p*.055+eddy*.09)*mask;
	vec2 screen=SCREEN_UV+offset*SCREEN_PIXEL_SIZE/max(fwidth(UV),vec2(.0001));
	vec3 rgb=texture(scene,screen).rgb;
	COLOR=vec4(rgb,mask*COLOR.g);
}
