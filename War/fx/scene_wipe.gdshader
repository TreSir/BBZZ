shader_type canvas_item;
render_mode unshaded;

uniform sampler2D badge : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 lining : source_color = vec3(.68,.16,.13);
uniform int style = 0; // camp, ocean, battle
uniform float direction = 1.;
uniform float progress = 0.;
uniform float seconds = 0.;
uniform float seal = 0.;
uniform float flash = 0.;

float band(float d,float radius){
	return 1.-smoothstep(radius-.65,radius+.65,abs(d));
}

void fragment() {
	vec2 p=(UV-.5)*vec2(1600.,900.);
	float t=seconds;
	bool sea=style==1;
	bool battle=style==2;
	float tilt=direction*p.x+p.y*.36;
	float flow=sin(p.y*.018+t*6.)+sin(p.y*.009-t*7.);
	float x=tilt+flow*(sea?19.:5.);
	// Positive distance means fabric. At the changeover the whole viewport
	// is opaque, even at the most oblique corners of the cloth.
	float edge;
	float along;
	if (battle) {
		edge=abs(x)+mix(-1110.,3.,progress);
		along=abs(x)-mix(1110.,-3.,progress);
	} else {
		float travel=(progress-.5)*4560.;
		along=x-travel;
		edge=1118.-abs(along);
	}
	float cover=smoothstep(-.85,.85,edge);
	float shadow=(1.-smoothstep(0.,72.,-edge))*.46;
	float y=p.y+sin(along*.007+t*5.)*12.;
	float folds=along*.023+sin(y*.006+t*4.)*.58-t*4.;
	float shade=.48+.19*sin(folds)+.088*sin(2.*folds+.8)+.11*sin(folds*.57+t*2.);
	shade+=.13*cos(y*.006)-.095*abs(p.x/800.);
	// Deep cloth folds with small woven diamonds in the middle tone.
	vec2 cell=abs(fract(vec2(along/92.,y/126.)+.5)-.5);
	float diamond=cell.x+cell.y;
	shade+=.042*band((diamond-.38)*90.,1.3)+.032*step(diamond,.12);
	vec3 low=sea ? vec3(.026,.12,.23) : vec3(.244,.028,.066);
	vec3 high=sea ? vec3(.014,.67,.68) : vec3(.94,.145,.092);
	vec3 fabric=mix(low,high,shade);
	if(battle){
		vec2 thread=floor(vec2(along*.32,y*.83));
		float grain=fract(52.982*fract(dot(thread,vec2(.06711,.00584))))-.5;
		fabric=mix(fabric,lining*(.56+.68*shade),.65)+grain*.047;
	}
	float rim=abs(edge-12.);
	float stripe=band(rim,8.)+band(edge-31.,2.)+band(edge-58.,1.4);
	float braid=abs(fract(y/40.)-.5);
	stripe+=band(abs(edge-45.)+braid*18.,4.5);
	float spec=pow(max(0.,cos(y*.013+along*.004-13.*t)),9.);
	vec3 gold=mix(vec3(.66,.30,.067),vec3(1.,.86,.41),.45+.32*sin(y*.016+t*6.)+.18*cos(edge*.35));
	gold+=spec*vec3(.4,.55,.44);
	fabric*=.65+.35*smoothstep(0.,26.,edge);
	fabric=mix(fabric,gold,clamp(stripe,0.,1.));
	fabric+=band(edge-6.,1.4)*vec3(.38,.36,.26);
	if (sea) {
		float wave=y+18.*sin(along*.026+t*4.)+5.*sin(along*.052+t*8.);
		fabric+=vec3(.08,.19,.18)*band(mod(wave,65.)-30.,1.5)*smoothstep(58.,90.,edge);
	}
	vec4 result=vec4(mix(vec3(.07,.02,.025),fabric,cover),max(cover,shadow));
	if (battle && seal>.001) {
		vec2 q=p/(.65+.35*seal+.09*flash);
		float radius=length(q);
		float rays=pow(max(0.,cos(atan(q.y,q.x+.001)*22.+t*2.)),4.);
		float halo=(1.-smoothstep(70.,390.,radius))*(.23+.45*flash)*(.43+.57*rays);
		float ring=band(radius-148.-(1.-flash)*58.,2.)*flash;
		vec2 wing=vec2(abs(q.x)-72.,q.y);
		float wing_y=wing.y+wing.x*.265;
		float row=floor((wing_y+61.)/31.);
		float h=mod(wing_y+61.,31.);
		float wing_d=min(min(h,26.-h),min(wing.x,204.-row*30.-h*1.3-wing.x));
		float wing_mask=step(0.,row)*step(row,3.)*smoothstep(-1.,.6,wing_d);
		vec3 metal=mix(vec3(1.,.84,.42),vec3(.60,.25,.05),h/30.)+.4*band(h-2.,1.);
		vec2 uv=q/vec2(265.,276.)+.5;
		vec4 crest=texture(badge,uv);
		crest.a*=step(max(abs(uv.x-.5),abs(uv.y-.5)),.499);
		float shine=band(q.x+q.y*.4+157.-smoothstep(.31,.59,t)*314.,14.);
		crest.rgb+=vec3(.31,.26,.16)*shine;
		vec3 lit=result.rgb+vec3(1.,.61,.15)*(halo+ring);
		lit=mix(lit,metal,wing_mask);
		lit=mix(lit,crest.rgb,crest.a);
		result.rgb=mix(result.rgb,lit,seal);
		result.a=max(result.a,seal*max(max(crest.a,wing_mask),max(halo,ring)));
	}
	COLOR=result;
}
