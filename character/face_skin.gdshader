shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;

#include "res://character/temporal_skin.gdshaderinc"
varying vec3 local;
varying float blend;
void vertex() {
	local=VERTEX;
	blend=COLOR.r*(1.-smoothstep(.215,.253,local.y)*smoothstep(.004,.058,local.z));
	NORMAL=normalize(mix(NORMAL,common_normal(local),blend));
}
void fragment() {
	vec3 albedo=texture(pigment,UV).rgb;
	vec3 pore=texture(grain,local.xy*9.7+local.z*vec2(2.2,-3.8)).rgb-0.5;
	float eye_bed=exp(-pow((abs(local.x)-.049)/.039,2.)-pow((local.y-.198)/.017,2.));
	float ala=exp(-pow((abs(local.x)-.028)/.017,2.)-pow((local.y-.114)/.009,2.));
	float density=1.-smoothstep(.20,.53,dot(albedo,vec3(.213,.715,.072)));
	albedo+=vec3(.039,.027,.019)*density*(eye_bed+ala);
	float cheek=smoothstep(.040,.082,abs(local.x))*smoothstep(.08,.112,local.y);
	albedo*=1.+(.028+.021*cheek)*pore.r;
	albedo=mix(albedo,peripheral_skin(local,pore.r),blend);
	float down=clamp(-normalize(NORMAL).y,-1.,1.);
	ALBEDO=albedo;
	EMISSION=albedo*(.64-.03*down);
	ROUGHNESS=.78;
	SPECULAR=.18;
}
#include "res://character/head_skin_light.gdshaderinc"
