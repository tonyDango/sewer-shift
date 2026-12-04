shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://character/keeper_dermis.gdshaderinc"
uniform float side = 1.0;
varying vec3 local;
varying vec3 local_normal;
void vertex() {
	local = VERTEX;
	local_normal = NORMAL;
}
void fragment() {
	float v = (35. - 70. * UV.y) / 29.5;
	float u = (19.1 + 1.1 * v - 40. * UV.x) / 12.8;
	float attachment = smoothstep(.22, .72, u) * (1. - smoothstep(.36, .83, abs(v)));
	vec3 light = normalize(vec3(side * .54, .67, .50));
	vec3 pinna = keeper_ear(UV) * (.97 + .055 * dot(normalize(local_normal), light));
	float edge = COLOR.a * (1. - .85 * attachment);
	ALBEDO = mix(keeper_dermis(local), pinna, edge);
}
