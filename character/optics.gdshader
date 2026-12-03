shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
	float grazing=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.25);
	float streak=pow(max(0.,dot(reflect(-VIEW,normalize(NORMAL)),normalize(vec3(-.43,.62,.68)))),44.);
	ALBEDO=mix(vec3(.35,.48,.48),vec3(.88,.94,.92),streak);
	ALPHA=.014+.10*grazing+.095*streak;
}
