shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D scalp : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D rim_pigment : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
#include "res://character/crop_turn.gdshaderinc"
varying vec2 photo_uv;
varying float forehead_weight;
varying vec3 skin_n;
varying vec3 local;
void vertex() {
	local=VERTEX;
	skin_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec2 pixel=vec2(dot(VERTEX,vec3(695.4523,-23.2689,-215.3197))+674.8713,
		dot(VERTEX,vec3(-63.5418,-714.2300,-128.0464))+524.2535);
	photo_uv=(pixel-vec2(550.,232.))/vec2(256.,250.);
	forehead_weight=smoothstep(.16,.22,VERTEX.y)*smoothstep(-.05,.035,VERTEX.z);
}
void fragment(){
	vec4 patch=texture(scalp,photo_uv);
	vec3 n=normalize(skin_n);
	float side=COLOR.a;
	vec3 base=COLOR.rgb;
	float key=dot(n,normalize(vec3(-.41,.67,.52)));
	float jawshade=1.-.12*max(0.,-n.y);
	float micro=texture(grain,vec2(local.x*7.+local.z*5.,local.y*9.)).r-.5;
	base*=mix(1.,(.98+.23*key)*jawshade+.052*micro,side);
	float bearing=abs(atan(local.x,local.z+.018));
	float sides=smoothstep(1.05,1.62,bearing);
	float lower=mix(.186,.085,smoothstep(1.68,2.69,bearing));
	lower-=.014*exp(-pow((bearing-1.38)/.15,2.));
	float roots=sides*smoothstep(lower-.048,lower+.014,local.y);
	float fuzz=texture(grain,vec2(bearing*1.6,local.y*16.)).b;
	base=mix(base,vec3(.114,.100,.095)*(1.+.25*(fuzz-.5)),roots*.78);
	vec3 original=mix(base,patch.rgb,patch.a*forehead_weight);
    vec4 clipped=barber_crop(local);
    float lateral=smoothstep(1.10,1.73,bearing)*side;
    // The neck has its own shaded skin. Bring the lower occiput into its
    // actual color before those closed meshes meet behind the ears.
    float neck_band=(1.-smoothstep(.052,.119,local.y))*smoothstep(.024,.086,-local.z);
    vec3 neck=mix(vec3(.64,.49,.41),vec3(.582,.436,.357),smoothstep(.5,1.,-n.z));
    vec3 tissue=mix(COLOR.rgb*(1.+micro*.035),neck,neck_band);
    vec3 undercoat=mix(tissue,clipped.rgb,clipped.a*.97);
    vec3 tissue_color=mix(original,undercoat,lateral);
    vec3 shell=mix(texture(rim_pigment,UV).rgb,tissue_color,smoothstep(.0,.77,side));
    float nape_join=(1.-smoothstep(.063,.120,local.y))*smoothstep(.006,.068,-local.z);
    nape_join*=smoothstep(1.32,2.04,bearing);
    float flank=smoothstep(.02,.086,abs(local.x));
    vec3 neck_tint=mix(vec3(.558,.416,.342),vec3(.626,.470,.390),flank);
    neck_tint*=1.+.026*micro+.027*sign(local.x)*flank;
    ALBEDO=mix(shell,mix(neck_tint,clipped.rgb,clipped.a*.97),nape_join);
}
