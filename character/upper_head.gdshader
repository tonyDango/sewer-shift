shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D scalp : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 photo_uv;
varying float forehead_weight;
void vertex() {
	vec2 pixel = vec2(dot(VERTEX, vec3(695.4523, -23.2689, -215.3197)) + 674.8713,
		dot(VERTEX, vec3(-63.5418, -714.2300, -128.0464)) + 524.2535);
	photo_uv = (pixel-vec2(550.0,232.0))/vec2(256.0,250.0);
	forehead_weight = smoothstep(0.16,0.22,VERTEX.y) * smoothstep(-0.05,0.035,VERTEX.z);
}
void fragment() {
	vec4 source_skin = texture(scalp, photo_uv);
	ALBEDO = mix(COLOR.rgb, source_skin.rgb, source_skin.a*forehead_weight);
}
