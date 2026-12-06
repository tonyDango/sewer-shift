shader_type canvas_item;
render_mode unshaded;
uniform float elapsed = 0.0;
void fragment() {
	float close = smoothstep(0.0, 0.23, elapsed) * (1.0 - smoothstep(0.58, 1.55, elapsed));
	float edge = min(UV.y, 1.0 - UV.y);
	float depth = close * 0.15;
	float steel = 1.0 - smoothstep(depth - 0.004, depth, edge);
	float stripe = step(0.5, fract(UV.x * 22.0 + edge * 7.0));
	float lip = (1.0 - smoothstep(0.005, 0.016, depth - edge)) * steel;
	vec3 gate = mix(vec3(0.065, 0.12, 0.12), vec3(0.94, 0.59, 0.19), stripe * lip);
	float ripple = max(0.0, cos(edge * 48.0 - elapsed * 15.0)) * exp(-edge * 9.0) * smoothstep(0.03, 0.45, elapsed) * (1.0 - smoothstep(1.00, 2.60, elapsed));
	COLOR = vec4(mix(vec3(0.2, 0.91, 0.81), gate, steel), max(steel * close, ripple * 0.65));
}