shader_type canvas_item;

uniform float critical : hint_range(0.0, 1.0) = 0.0;
uniform float impact : hint_range(0.0, 1.0) = 0.0;
uniform vec2 bearing = vec2(0.0);
uniform bool shielded = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float border = max(abs(p.x), abs(p.y));
	float rim = smoothstep(0.65, 1.02, border);
	float heartbeat = pow(max(0.0, cos(TIME * (4.1 + critical * 1.6))), 6.0);
	float resting = critical * (0.29 + heartbeat * 0.17) * rim;
	float arc = length(bearing) < 0.01 ? 0.68 : smoothstep(-0.25, 0.95, dot(normalize(p + vec2(0.00001)), bearing));
	float shock = impact * smoothstep(0.45, 1.0, border) * (0.22 + 0.73 * arc);
	vec3 tint = mix(vec3(0.63, 0.054, 0.068), shielded ? vec3(0.43, 0.90, 0.89) : vec3(0.98, 0.18, 0.095), shock);
	COLOR = vec4(tint, clamp(resting + shock, 0.0, 0.94) * COLOR.a);
}
