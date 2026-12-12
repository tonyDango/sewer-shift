shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
varying vec3 lens_position;
void vertex() {
	lens_position = VERTEX;
}
void fragment() {
	float grazing = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	vec2 glint_center = vec2(sign(lens_position.x) * 0.064, 0.215);
	glint_center += vec2(-VIEW.x*.021,VIEW.y*.012);
	vec2 offset = (lens_position.xy - glint_center) / vec2(0.038, 0.014);
	float coating = exp(-dot(offset, offset)) * (1.0 - grazing);
	ALBEDO = mix(vec3(0.56, 0.65, 0.70), vec3(0.47, 0.42, 0.70), coating);
	ALPHA = 0.014 + 0.091 * grazing + 0.092 * coating;
}
