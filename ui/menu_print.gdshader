shader_type canvas_item;
render_mode unshaded;
// Night grade over the live station: the left third settles into shadow behind
// the signs, the corners fall off, and a faint grain keeps the dark from banding.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float sheet : hint_range(0.0, 1.0) = 0.0;

float grain(vec2 p) {
	p = fract(p * vec2(.1031, .11369));
	p += dot(p, p.yx + 19.19);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(scene, uv).rgb;
	float luma = dot(base, vec3(.3, .58, .12));
	vec3 col = mix(base, vec3(luma) * vec3(.86, 1.0, .98), .12);
	float aspect = (1.0 / SCREEN_PIXEL_SIZE.x) / (1.0 / SCREEN_PIXEL_SIZE.y);
	float shade = 1.0 - smoothstep(.02, .50, uv.x);
	shade *= .62;
	float v = length((uv - vec2(.6, .46)) * vec2(aspect * .62, 1.0));
	float vignette = smoothstep(.42, 1.05, v) * .55;
	col *= 1.0 - max(shade, vignette);
	col *= 1.0 - sheet * .55;
	col += (grain(floor(uv / SCREEN_PIXEL_SIZE)) - .5) * .018;
	COLOR = vec4(col, 1.0);
}
