shader_type spatial;
#include "res://character/blink.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
	VERTEX.z -= .00265*closure(TIME);
}
void fragment() {
	vec2 p=UV2-vec2(.50,.477);
	float focus=1.-smoothstep(.08,.28,length(p));
	float drift=(.46*sin(TIME*1.66)+.54*tanh(9.*sin(TIME*1.21)))*focus;
	vec3 wash=texture(pigment,UV+vec2(.00046*drift,0.)).rgb;
	vec2 spot=(p-vec2(.053,-.022)-VIEW.xy*.04)*vec2(54.,66.);
	float glint=exp(-dot(spot,spot));
	ALBEDO=wash*.43;
	EMISSION=wash*.59+vec3(.28,.27,.26)*glint;
	SPECULAR=.097;
	ROUGHNESS=.29;
}
