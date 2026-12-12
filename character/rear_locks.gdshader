shader_type spatial;
render_mode cull_back;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

// Overlapping cuticles fill the taper behind the temples. The roots are
// embedded in the head and the tips settle before their distance cull.
void vertex() {
	float far_view = smoothstep(7., 10.6, length(MODELVIEW_MATRIX[3].xyz));
	VERTEX -= NORMAL * (.019 * far_view);
}

void fragment() {
	float root = .5 + .5 * sin(UV.x * 6.283 + .6 * UV.y);
	float fiber = .5 + .5 * sin(UV.x * 35. + .9 * sin(UV.y * 4.));
	float tone = .79 + root * .21 + fiber * .18;
	vec3 color = min(texture(pigment, UV2).rgb, vec3(.33,.306,.328)) * tone;
	ALBEDO = color * .34;
	EMISSION = color * .68 + vec3(.042,.041,.04);
	ROUGHNESS = .72;
	SPECULAR = .022;
}
