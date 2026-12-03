shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
void fragment() {
	float rim=pow(1.0-max(dot(normalize(NORMAL),normalize(VIEW)),0.0),2.0);
	ALBEDO=vec3(1.0,0.012,0.025);
	ALPHA=0.16+0.61*rim;
}