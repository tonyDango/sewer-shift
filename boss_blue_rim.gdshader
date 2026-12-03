shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
void fragment() {
	float rim = pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),1.5);
	ALBEDO = vec3(.03,.52,1.0);
	ALPHA = .09 + .83*rim;
}
