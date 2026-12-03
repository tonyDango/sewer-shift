shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
uniform sampler2D source_ear : source_color, filter_linear_mipmap, repeat_disable;
uniform float side = 1.0;
uniform vec3 anchor;
varying vec2 ear_uv;
varying float exposure;
void vertex() {
	vec3 p = VERTEX - anchor - vec3(side * 0.007, 0.0, 0.0);
	vec3 front = normalize(vec3(-side * 0.305, 0.0, 0.952));
	float v = p.y / 0.045;
	float u = (dot(p, front) + v * 0.007) / 0.025;
	ear_uv = vec2((19.1 - 12.8 * u + 1.1*v)/40.0, (35.0 - 29.5*v)/70.0);
	exposure = smoothstep(-0.15, 0.40, dot(NORMAL, normalize(vec3(side*0.952,0.015,0.305))));
}
void fragment() {
	vec3 pigment=mix(COLOR.rgb, texture(source_ear, ear_uv).rgb, exposure * 0.60);
	ALBEDO=pigment;
	EMISSION=pigment*.62;
	ROUGHNESS=.77;
}
#include "res://character/head_skin_light.gdshaderinc"
