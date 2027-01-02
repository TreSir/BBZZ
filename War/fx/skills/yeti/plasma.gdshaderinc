// t is simulation time, q is the distance from the knuckles in fist radii.
vec4 plasma(vec2 q,float t,float side){
	float r=length(q);
	float a=atan(q.y,q.x+.0001);
	float beat=t*7.5+side*2.35;
	float swirl=a*side-beat;
	float flame=sin(a*3.+beat)+.58*sin(a*6.-beat*1.7)+.21*cos(a*11.+beat);
	float lift=max(0.,-q.y)*.25;
	float ring=.97+flame*(.068+lift*.18)+lift;
	float trail=.5+.5*cos(swirl*2.+.65*sin(3.*a+beat));
	float d=abs(r-ring);
	float bright=exp(-d*(22.-7.*trail))*smoothstep(.17,.87,trail);
	float halo=exp(-5.2*d)*(.25+.27*trail);
	float ember=exp(-abs(r-ring-.23)*19.)*smoothstep(.64,1.,.5+.5*sin(swirl*3.+beat));
	// Flame tongues detach from the upper rim and unwind against the roll.
	float plumes=0.;
	for(int i=0;i<3;i++){
		float k=float(i);
		float phase=fract(t*2.07+k*.33+side*.22);
		vec2 tail=vec2(q.x-.62*(k-1.)-.21*sin(beat+k*2.+q.y*4.5),q.y+.61+phase*1.18);
		float contour=abs(tail.x)+.62*abs(tail.y);
		plumes+=exp(-abs(contour-.23*(1.-phase))*15.)*sin(phase*3.14159);
	}
	bright+=plumes*.83;
	float ice=exp(-r*r*1.9);
	float rim=clamp(bright+ember*.76+halo,0.,1.);
	vec3 red=mix(vec3(.92,.009,.095),vec3(1.,.44,.63),bright);
	red+=vec3(.38,.63,.54)*smoothstep(.40,.97,bright);
	vec3 cyan=vec3(.06,.88,1.)+vec3(.61,.17,.19)*ice;
	float alpha=clamp(rim+.37*ice,0.,1.)*(1.-smoothstep(1.62,1.97,r));
	return vec4(mix(cyan,red,smoothstep(.12,.74,rim)),alpha);
}
