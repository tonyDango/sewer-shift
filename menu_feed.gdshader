shader_type spatial;
render_mode unshaded, fog_disabled;

// Duty monitor: a green channel level trace over scanlines.
void fragment() {
	vec2 uv = UV;
	float scan = 0.82 + 0.18 * sin(uv.y * 220.0);
	float level = 0.55 + 0.08 * sin(uv.x * 9.0 + TIME * 0.8) + 0.03 * sin(uv.x * 31.0 - TIME * 1.7);
	float trace = smoothstep(0.018, 0.0, abs(uv.y - level));
	float grid = step(0.97, fract(uv.x * 8.0)) * 0.25 + step(0.96, fract(uv.y * 6.0)) * 0.2;
	float vign = smoothstep(0.75, 0.25, length(uv - 0.5));
	vec3 col = vec3(0.04, 0.16, 0.12) + vec3(0.30, 0.95, 0.70) * (trace + grid * 0.4);
	ALBEDO = col * scan * (0.55 + 0.45 * vign);
	EMISSION = ALBEDO * 1.5;
}
