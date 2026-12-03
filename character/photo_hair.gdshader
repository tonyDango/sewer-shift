shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D scalp : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D flow : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 photo_uv;
varying vec3 head_position;
varying vec3 surface_n;
varying float photographed_side;
void vertex() {
	head_position=VERTEX;
	surface_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec2 pixel=vec2(dot(VERTEX,vec3(695.4523,-23.2689,-215.3197))+674.8713,
		dot(VERTEX,vec3(-63.5418,-714.2300,-128.0464))+524.2535);
	photo_uv=(pixel-vec2(550.,232.))/vec2(256.,250.);
	photographed_side=smoothstep(.0,.57,dot(NORMAL,normalize(vec3(.28,-.19,.94))));
}
void fragment(){
	vec3 point=(head_position-vec3(0.,.194,-.018))/vec3(.139,.198,.151);
	vec3 unit=normalize(point);
	float a=atan(unit.x,unit.z);
	float u=a/6.283185+.5;
	float v=acos(clamp(unit.y,-1.,1.))/2.19;
	vec3 fiber=texture(flow,vec2(u,v)).rgb;
	float coarse=fiber.r-.45;
	float fine=fiber.g-.48;
	vec3 n=normalize(surface_n);
	float sky=smoothstep(-.26,.94,n.y);
	float softlight=max(dot(n,normalize(vec3(-.34,.58,.73))),0.);
	float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.9);
	vec3 dark=mix(vec3(.061,.055,.056),vec3(.12,.113,.114),sky*.75+.25*softlight);
	vec3 sheen=vec3(.066,.066,.071)*(.38+fiber.b)*sky+vec3(.042,.039,.038)*rim;
	float strand_tint=clamp(dot(COLOR.rgb,vec3(.25,.55,.20))*2.6,.16,.80);
	vec3 strands=mix(.91,1.07,strand_tint)*dark*(1.+1.75*coarse+.33*fine)+sheen*(1.+2.*coarse);
	vec4 sample_color=texture(photo,photo_uv);
	float blend=photographed_side*sample_color.a*(.88-.16*smoothstep(.29,.38,head_position.y));
	strands=mix(strands,sample_color.rgb*(.96+.18*fine),blend);
	vec4 fringe=texture(scalp,photo_uv);
	float edge=photographed_side*smoothstep(.018,.075,head_position.z)*(1.-smoothstep(.275,.315,head_position.y));
	ALBEDO=mix(strands,fringe.rgb,edge*fringe.a*.91);
}
