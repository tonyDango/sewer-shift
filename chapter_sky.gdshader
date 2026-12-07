shader_type sky;
uniform bool inferno=false;
float h(vec2 p){return fract(sin(dot(p,vec2(73.23,17.47)))*23572.267);}
float fog_noise(vec2 p){
	vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
void sky(){
	vec3 d=normalize(EYEDIR);
	float y=d.y;
	vec2 p=d.xz/(max(y,0.)+.21);
	float cloud=fog_noise(p*1.7)*.54+fog_noise(p*4.5)*.30+fog_noise(p*13.2)*.16;
	float ridge=.105+.08*sin(d.x*14.+d.z*4.)+.036*sin(d.z*53.+d.x*62.);
	vec3 zenith=inferno?vec3(.105,.029,.052):vec3(.072,.070,.156);
	vec3 horizon=inferno?vec3(.45,.146,.089):vec3(.31,.263,.33);
	vec3 base=mix(horizon,zenith,smoothstep(0.,.70,y));
	base+=mix(vec3(.075,.057,.045),vec3(.22,.077,.028),float(inferno))*(cloud-.48)*2.4;
	if(inferno){
		float steps=floor(ridge*85.)/85.;
		base=mix(base,vec3(.33,.148,.134),1.-smoothstep(steps-.007,steps,y));
		float embers=step(.993,h(floor(d.xz*540.+y*281.)))*smoothstep(.08,.24,y);
		base+=vec3(.32,.092,.025)*embers;
	}else{
		float moon=distance(d,normalize(vec3(-.32,.36,-.79)));
		base+=vec3(.52,.46,.31)*(1.-smoothstep(.045,.05,moon))*(1.-cloud*.70);
		base+=vec3(.10,.085,.070)*exp(-moon*10.);
		base=mix(base,vec3(.285,.257,.32),1.-smoothstep(ridge-.01,ridge,y));
	}
	COLOR=base;
}
