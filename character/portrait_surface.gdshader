shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform mat4 collar_from_head = mat4(1.0);
uniform bool under_crown = false;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Upper and lower halves contain signed sRGB detail from the two calibrated cameras.
uniform sampler2D angle_detail : filter_linear_mipmap_anisotropic, repeat_disable;
varying flat vec2 view_weights;

void vertex() {
	vec3 to_eye = PROJECTION_MATRIX[3][3] > 0.5 ? INV_VIEW_MATRIX[2].xyz : CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 local_view = normalize(transpose(mat3(MODEL_MATRIX)) * to_eye);
	float bearing = atan(abs(local_view.x), local_view.z);
	float elevation = 1.0 - smoothstep(0.20, 0.64, abs(local_view.y));
	view_weights = elevation * vec2(1.0 - smoothstep(0.16, 0.88, bearing),
		1.0 - smoothstep(0.18, 0.89, abs(bearing - 1.49)));
	float collar = 1.0 - smoothstep(-0.085, 0.045, VERTEX.y);
	VERTEX = mix(VERTEX, (collar_from_head * vec4(VERTEX, 1.0)).xyz, collar);
	NORMAL = normalize(mix(NORMAL, mat3(collar_from_head) * NORMAL, collar));
	if (under_crown) {
		float crown = smoothstep(0.24, 0.37, VERTEX.y);
		VERTEX.xz *= 1.0 - 0.07 * crown;
		VERTEX.y -= 0.016 * crown;
	}
}

vec3 to_display(vec3 linear) {
	return mix(12.92 * linear, 1.055 * pow(max(linear, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), linear));
}

vec3 to_linear(vec3 display) {
	return mix(display / 12.92, pow((display + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), display));
}

void fragment() {
	vec3 donor = texture(pigment, UV).rgb;
	vec2 first = vec2(UV.x, UV.y * 0.5);
	vec3 front = texture(angle_detail, first).rgb - vec3(128.0 / 255.0);
	vec3 profile = texture(angle_detail, first + vec2(0.0, 0.5)).rgb - vec3(128.0 / 255.0);
	vec3 rgb = OUTPUT_IS_SRGB ? donor : to_display(donor);
	float surface_bearing = abs(UV.x - 0.5) * TAU;
	// A donor at grazing incidence has reliable edge pixels only near its own camera.
	float front_weight = view_weights.x * mix(1.0, smoothstep(0.66, 0.99, view_weights.x), smoothstep(0.66, 1.24, surface_bearing));
	float profile_weight = view_weights.y * mix(1.0, smoothstep(0.66, 0.99, view_weights.y), 1.0 - smoothstep(0.24, 0.89, surface_bearing));
	rgb = clamp(rgb + (front_weight * front + profile_weight * profile) / 0.495, vec3(0.0), vec3(1.0));
	vec3 color = OUTPUT_IS_SRGB ? rgb : to_linear(rgb);
	ALBEDO = color * 0.17;
	EMISSION = color * 0.94;
	ROUGHNESS = 0.90;
}
