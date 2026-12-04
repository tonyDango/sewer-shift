// Three swatches share the same exposure as the fitted facial texture.
// Side and rear panels use head-local metres. Their mix is independent of
// the lighting normal so the neck and occiput meet at the same pigment.
uniform sampler2D keeper_pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

vec2 keeper_sw_view(float panel, vec2 uv) {
	return vec2((panel + clamp(uv.x, .002, .998)) / 3.0, clamp(uv.y, .002, .998));
}

vec3 keeper_dermis(vec3 p) {
	float v = (.39 - p.y) / .55;
	vec2 side_uv = keeper_sw_view(0., vec2((.165 - p.z) / .42, v));
	vec2 back_uv = keeper_sw_view(1., vec2((p.x + .18) / .36, v));
	float rear = -(p.z + .026) / max(length(vec2(p.x, p.z + .026)), .001);
	float blend = smoothstep(.48, .96, rear);
	return mix(texture(keeper_pigment, side_uv).rgb, texture(keeper_pigment, back_uv).rgb, blend);
}

float keeper_periphery(vec3 p) {
	float flank = smoothstep(.070, .116, abs(p.x)) * (1. - smoothstep(.020, .089, p.z));
	float orbit = smoothstep(.149, .170, p.y) * (1. - smoothstep(.191, .220, p.y));
	orbit *= smoothstep(.010, .049, p.z);
	return .80 * flank * (1. - .90 * orbit);
}

vec3 keeper_ear(vec2 uv) {
	float v = (35. - 70. * uv.y) / 29.5;
	float u = (19.1 + 1.1 * v - 40. * uv.x) / 12.8;
	return texture(keeper_pigment, keeper_sw_view(2., vec2(u + 1.15, 1.15 - v) / 2.3)).rgb;
}
