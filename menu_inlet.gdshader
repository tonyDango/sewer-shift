shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

// Cyan-green water light inside the No. 7 inlet.
// kind 0: the lit far wall, 1: the moving water sheet, 2: a slanted light shaft.
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(0.34, 0.95, 0.80);

float caustic(vec2 p, float t) {
	float c = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		p += vec2(sin(p.y * 1.7 + t * (0.6 + fi * 0.2)), cos(p.x * 1.3 - t * (0.5 + fi * 0.15))) * 0.6;
		c += abs(sin(p.x + p.y * 0.7 + fi));
	}
	return pow(1.0 - c / 3.0, 3.0);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float a = 0.0;
	if (kind == 0) {
		float r = length((uv - vec2(0.5, 0.62)) * vec2(1.0, 1.25));
		a = smoothstep(0.62, 0.0, r) * 0.55 + caustic(uv * 6.0, t) * smoothstep(0.7, 0.1, r) * 0.25;
	} else if (kind == 1) {
		float edge = smoothstep(0.0, 0.18, uv.x) * smoothstep(1.0, 0.82, uv.x);
		float depth = smoothstep(0.0, 0.85, 1.0 - uv.y);
		a = edge * (0.10 + caustic(vec2(uv.x * 5.0, uv.y * 16.0 - t * 0.7), t) * 0.55) * (0.35 + 0.65 * depth);
	} else {
		float core = 1.0 - abs(uv.x - 0.5) * 2.0;
		float fall = smoothstep(0.0, 0.35, uv.y) * smoothstep(1.0, 0.55, uv.y);
		a = pow(max(core, 0.0), 2.2) * fall * (0.10 + 0.03 * sin(t * 0.7 + uv.y * 4.0));
	}
	ALBEDO = tint * a;
}
