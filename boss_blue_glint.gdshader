shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
void vertex() {
	vec3 center=(VIEW_MATRIX * MODEL_MATRIX * vec4(0.,0.,0.,1.)).xyz;
	POSITION=PROJECTION_MATRIX * vec4(center + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz),0.),1.);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float r = length(p);
	float crossbeam = max(0.,1.-abs(p.x)*1.65-abs(p.y)*18.);
	float open_ring = (1.-smoothstep(.018,.065,abs(r-.46))) * smoothstep(.06,.34,abs(p.y));
	float brackets = (1.-smoothstep(.035,.11,abs(abs(p.x)-.65+abs(p.y)*.65))) * (1.-smoothstep(.16,.44,abs(p.y)));
	float core = exp(-8.*r);
	ALBEDO = mix(vec3(.02,.45,1.),vec3(.56,.98,1.),max(core,open_ring));
	ALPHA = max(max(open_ring,brackets),max(crossbeam,core))*(.85+.15*sin(TIME*36.));
}
