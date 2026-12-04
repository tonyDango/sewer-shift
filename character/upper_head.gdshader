shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D rim_pigment : source_color, filter_linear_mipmap, repeat_disable;
#include "res://character/keeper_dermis.gdshaderinc"
#include "res://character/crop_turn.gdshaderinc"

varying vec3 local;
void vertex() {
	local = VERTEX;
}

void fragment() {
	// The first loop samples exactly the texels on the adjoining fitted GLB.
	// The shared photographic pigment takes over across the cheek and temple.
	vec3 pigment = keeper_dermis(local);
	float seam = smoothstep(.0, .94, COLOR.a);
	vec3 border = mix(texture(rim_pigment, UV).rgb, keeper_dermis(local), keeper_periphery(local));
	vec3 tissue = mix(border, pigment, seam);
	vec4 clipper_sample = barber_crop(local);
	ALBEDO = mix(tissue, clipper_sample.rgb, .96 * clipper_sample.a * seam);
}
