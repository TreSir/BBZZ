shader_type canvas_item;
global uniform float battle_clock;
uniform vec4 cell;
uniform int kind;
uniform float seed;
uniform bool moving=true;
void fragment(){
	vec2 local=(UV-cell.xy)/cell.zw;
	float t=moving ? battle_clock : 0.;
	vec2 p=local;
	if(kind==0 || kind==3) {
		float cloth=1.-smoothstep(.07,.52,p.x);
		p.y+=.023*cloth*sin(p.x*10.+t*3.+seed);
		p.x+=.014*cloth*sin(p.y*12.+t*2.5+seed);
	} else if(kind==2){
		float flame=1.-smoothstep(.15,.316,p.y);
		p.x+=.037*flame*sin(p.y*26.+t*7.2+seed);
		p.y+=.023*flame*cos(p.x*22.-t*8.);
	} else if(kind==4){
		p.x+=.005*(1.-smoothstep(.32,.8,p.y))*sin(seed+t*1.7+p.y*4.);
	}
	vec4 col=texture(TEXTURE,cell.xy+clamp(p,.001,.999)*cell.zw);
	if(kind<3) {
		float ember=smoothstep(.34,.67,col.r-col.b);
		col.rgb+=vec3(.29,.17,.026)*ember*(.64+.2*sin(t*5.+seed)+.14*cos(t*8.+seed));
	}
	COLOR=col;
}
