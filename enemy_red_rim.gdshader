shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
void vertex(){VERTEX+=NORMAL*0.002;}
void fragment(){
	float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),1.7);
	float pulse=.5+.5*sin(TIME*31.);
	ALBEDO=mix(vec3(.81,.008,.027),vec3(1.,.55,.28),rim*.8);
	ALPHA=.72+.17*pulse;
}