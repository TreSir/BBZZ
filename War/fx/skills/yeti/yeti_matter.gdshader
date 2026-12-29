shader_type canvas_item;
render_mode unshaded;
// An RGB painting on black. Reconstruct coverage before lighting the edges.
// Red selects heat, green controls optical density, blue offsets the flow.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sweep : source_color, filter_linear_mipmap, repeat_disable;
uniform float style;

vec3 cell(vec2 uv,vec2 tile){
	return texture(atlas, (tile + clamp(uv,.015,.985))*.5).rgb;
}
float edge(vec2 uv){
	return 1.-smoothstep(.937,1.,max(abs(uv.x),abs(uv.y)));
}
void fragment(){
	float age=COLOR.a;
	float seed=COLOR.b*6.28;
	bool hot=COLOR.r>.5;
	vec2 p=UV;
	vec2 st=p*.5+.5;
	vec3 rgb;
	float alpha;
	if(style<.5){
		// Ice holds its facets while the light sweeps up the newly exposed face.
		float height=1.-st.y;
		if(hot){
			float bend=sin(height*10.-age*19.+seed)+.4*sin(height*17.-age*29.);
			st.x+=height*.071*bend;
			st.y+=height*.04*sin(st.x*12.+age*16.);
		}
		vec3 art=cell(st,vec2(hot?1.:0.,0.));
		float lum=max(art.b,art.r);
		float melt=age+.22*height+.13*(1.-lum);
		float glint=1.-smoothstep(0.,.12,abs(height-age*2.45+.17*p.x));
		if(hot){
			rgb=art*vec3(1.55,1.15,1.)+vec3(.23,.044,.001)*lum;
			alpha=smoothstep(.018,.53,lum)*(1.-smoothstep(.8,1.16,melt));
		}else{
			rgb=art*vec3(.84,1.06,1.17)+vec3(.6,.87,1.)*glint*.95;
			rgb=mix(rgb,vec3(.57,1.,1.),.52*smoothstep(.73,.95,melt));
			alpha=smoothstep(.10,.39,lum)*(1.-smoothstep(.85,1.12,melt));
		}
		alpha*=smoothstep(.0,.12,height);
	}else if(style<1.5){
		// Turbulence advects the powder off the floor, then erodes the thin spray.
		st.x+=.032*sin(seed+st.y*13.+age*7.)*age;
		st.y+=.05*sin(st.x*11.-age*6.+seed)*age;
		vec3 powder=cell(st,vec2(0.,1.));
		float light=powder.g;
		vec3 mist=mix(vec3(.17,.51,.83),vec3(.95,1.,1.),smoothstep(.14,.94,light));
		vec3 steam=mix(vec3(.40,.11,.12),vec3(1.,.70,.34),light);
		rgb=hot?steam:mist;
		alpha=smoothstep(.025+age*age*.56,.74,light)*(1.-smoothstep(.25,1.,age));
	}else if(style<2.5){
		if(hot){
			// Burning flecks trail off independently of the denser ice fragments.
			vec2 local=p+vec2(.15*sin(seed+age*6.+p.y*2.),.23);
			float flame=length(local*vec2(1.47,1.14));
			rgb=mix(vec3(1.,.175,.01),vec3(1.,1.,.65),1.-smoothstep(.22,.63,flame));
			alpha=(1.-smoothstep(.38,.88,flame))*(1.-smoothstep(.48,1.,age));
		}else{
			vec3 chip=cell(vec2(.51,.40)+p*vec2(.31,.35),vec2(0.));
			rgb=chip*vec3(.9,1.12,1.34)+.11*sin(age*9.+seed);
			alpha=smoothstep(.05,.44,chip.b)*(1.-smoothstep(.37,.94,age));
		}
	}else{
		vec4 gust=texture(sweep,st);
		float fire=smoothstep(.30,1.,gust.r);
		rgb=hot?mix(vec3(1.,.16,.012),vec3(1.,.96,.46),fire):gust.rgb;
		alpha=gust.a*smoothstep(age*.94-.2,age*.94+.2,st.x)*(1.-smoothstep(.25,.98,age));
	}
	COLOR=vec4(rgb,alpha*edge(p)*COLOR.g);
}
