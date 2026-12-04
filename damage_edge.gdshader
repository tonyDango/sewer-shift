shader_type canvas_item;

// Low health drains colour from the screen edges and settles into a dark
// bruise that breathes slowly. It never uses the bright vermilion of a parry
// warning, has no hard edge and never flashes.
// A hit leaves a short, dull smear on the side it came from.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float critical : hint_range(0.0, 1.0) = 0.0;
uniform float impact : hint_range(0.0, 1.0) = 0.0;
uniform vec2 bearing = vec2(0.0);
uniform bool shielded = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float border = length(p * vec2(0.82, 1.0));
	float rim = smoothstep(0.55, 1.28, border);
	float breath = 0.5 + 0.5 * sin(TIME * (1.6 + critical * 0.9));
	vec3 base = texture(scene, SCREEN_UV).rgb;
	float luma = dot(base, vec3(0.3, 0.59, 0.11));
	float drain = critical * rim * (0.78 + 0.22 * breath);
	vec3 col = mix(base, vec3(luma) * vec3(0.78, 0.66, 0.66), drain);
	col = mix(col, vec3(0.16, 0.025, 0.04), drain * (0.42 + 0.14 * breath));
	float arc = length(bearing) < 0.01 ? 0.68 : smoothstep(-0.25, 0.95, dot(normalize(p + vec2(0.00001)), bearing));
	float shock = impact * smoothstep(0.55, 1.25, border) * (0.20 + 0.70 * arc);
	vec3 smear = shielded ? vec3(0.55, 0.86, 0.88) : vec3(0.42, 0.06, 0.07);
	col = mix(col, smear, clamp(shock, 0.0, 0.8));
	float alpha = clamp(max(drain * 1.6, shock * 1.4), 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
