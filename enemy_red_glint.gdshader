shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,blend_add;
void vertex() {
	vec3 center=(VIEW_MATRIX*MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
	POSITION=PROJECTION_MATRIX*vec4(center+vec3(VERTEX.xy*length(MODEL_MATRIX[0].xyz),0.),1.);
}
void fragment() {
	vec2 p=UV*2.-1.;
	float r=length(p);
	float sweep=.48+.14*sin(TIME*27.);
	float ring=(1.-smoothstep(.009,.037,abs(r-sweep)))*(.35+.65*pow(abs(sin(atan(p.y,p.x)*2.+.3)),2.));
	float beams=max(1.-abs(p.x)*1.03-abs(p.y)*11.,1.-abs(p.x)*9.-abs(p.y)*1.82);
	vec2 diagonal=mat2(vec2(.91,.42),vec2(-.42,.91))*p;
	float spur=max(0.,1.-abs(diagonal.x)*3.8-abs(diagonal.y)*13.);
	float core=1.-smoothstep(.015,.145,r);
	float glow=exp(-6.*r);
	ALBEDO=mix(vec3(1.,.006,.034),vec3(1.,.91,.68),core);
	ALPHA=max(max(max(0.,beams),max(spur,ring*.76)),glow);
}