shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
void fragment(){
	float throb = 0.73 + 0.27*sin(TIME*34.0);
	ALBEDO = vec3(1.0,0.042+throb*.058,0.042)*1.25;
	ALPHA = 0.84+throb*.15;
}