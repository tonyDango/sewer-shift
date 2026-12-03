shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
void vertex() {
	vec3 centre = (VIEW_MATRIX*MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
	float scale_x = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * vec4(centre + vec3(VERTEX.xy*scale_x,0.0),1.0);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float rays = max(1.0-(abs(p.x)*1.12+abs(p.y)*9.2),1.0-(abs(p.x)*7.8+abs(p.y)*1.65));
	float ring = 1.0-smoothstep(0.014,0.050,abs(length(p)-0.34));
	float core = 1.0-smoothstep(0.015,0.19,length(p));
	float halo = exp(-6.9*length(p));
	float a = max(max(rays,0.0),max(0.56*ring,halo));
	ALBEDO = mix(vec3(1.0,0.008,0.032),vec3(1.0,0.86,0.68),core*core);
	ALPHA = a;
}