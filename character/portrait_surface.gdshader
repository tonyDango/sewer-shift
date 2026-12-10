shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

// The collar follows the torso while the jaw and spectacles follow the head socket.
uniform mat4 collar_from_head = mat4(1.0);
uniform bool under_crown = false;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
	float collar = 1.0 - smoothstep(-0.085, 0.045, VERTEX.y);
	VERTEX = mix(VERTEX, (collar_from_head * vec4(VERTEX, 1.0)).xyz, collar);
	NORMAL = normalize(mix(NORMAL, mat3(collar_from_head) * NORMAL, collar));
	if (under_crown) {
		float crown = smoothstep(0.24, 0.37, VERTEX.y);
		VERTEX.xz *= 1.0 - 0.07 * crown;
		VERTEX.y -= 0.016 * crown;
	}
}

void fragment() {
	vec3 color = texture(pigment, UV).rgb;
	ALBEDO = color * 0.28;
	EMISSION = color * 0.72;
	ROUGHNESS = 0.92;
}
