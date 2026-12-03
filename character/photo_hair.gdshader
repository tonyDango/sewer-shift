shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D scalp : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 photo_uv;
varying vec3 head_position;
varying float photographed_side;

void vertex() {
	head_position = VERTEX;
	vec2 pixel = vec2(dot(VERTEX, vec3(695.4523, -23.2689, -215.3197)) + 674.8713,
		dot(VERTEX, vec3(-63.5418, -714.2300, -128.0464)) + 524.2535);
	photo_uv = (pixel - vec2(550.0, 232.0)) / vec2(256.0, 250.0);
	photographed_side = smoothstep(-0.14, 0.28, dot(NORMAL, normalize(vec3(0.28, -0.19, 0.94))));
}

void fragment() {
	vec4 sample_color = texture(photo, photo_uv);
	float weight = photographed_side * sample_color.a * 0.94;
	vec3 strands = mix(COLOR.rgb * 0.85, sample_color.rgb, weight);
	vec4 fringe = texture(scalp, photo_uv);
	float edge = photographed_side * smoothstep(0.018, 0.075, head_position.z) * (1.0-smoothstep(0.275,0.315,head_position.y));
	ALBEDO = mix(strands, fringe.rgb, edge * fringe.a);
}
