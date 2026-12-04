shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D portrait : source_color, filter_linear_mipmap, repeat_disable;
#include "res://character/keeper_dermis.gdshaderinc"
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	ALBEDO = mix(texture(portrait, UV).rgb, keeper_dermis(local), keeper_periphery(local));
}
