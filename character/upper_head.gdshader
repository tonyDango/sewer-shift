shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
uniform sampler2D scalp : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
#include "res://character/temporal_skin.gdshaderinc"
varying vec2 photo_uv;
varying float forehead_weight;
varying vec3 skin_n;
varying vec3 local;
void vertex() {
	local=VERTEX;
	NORMAL=normalize(mix(common_normal(local),NORMAL,COLOR.a));
	skin_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec2 pixel=vec2(dot(VERTEX,vec3(695.4523,-23.2689,-215.3197))+674.8713,
		dot(VERTEX,vec3(-63.5418,-714.2300,-128.0464))+524.2535);
	photo_uv=(pixel-vec2(550.,232.))/vec2(256.,250.);
	forehead_weight=smoothstep(.16,.22,VERTEX.y)*smoothstep(-.05,.035,VERTEX.z);
}
void fragment(){
	vec4 patch=texture(scalp,photo_uv);
	vec3 n=normalize(skin_n);
	float micro=texture(grain,local.xy*9.7+local.z*vec2(2.2,-3.8)).r-.5;
	vec3 base=peripheral_skin(local,micro);
	vec3 pigment=mix(base,patch.rgb,patch.a*forehead_weight);
	ALBEDO=pigment;
	EMISSION=pigment*.64;
	ROUGHNESS=.82;
	SPECULAR=.18;
}
#include "res://character/head_skin_light.gdshaderinc"
