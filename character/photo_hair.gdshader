shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D scalp : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D frontal_crop : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://character/crop_turn.gdshaderinc"
uniform sampler2D flow : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 photo_uv;
varying vec2 crop_uv;
varying vec3 head_position;
varying vec3 surface_n;
varying float photographed_side;
void vertex() {
	head_position=VERTEX;
	surface_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec2 pixel=vec2(dot(VERTEX,vec3(695.4523,-23.2689,-215.3197))+674.8713,
		dot(VERTEX,vec3(-63.5418,-714.2300,-128.0464))+524.2535);
	vec2 portrait=vec2(dot(VERTEX,vec3(2625.77,-3.54,365.76))+500.68,
        dot(VERTEX,vec3(40.49,-2660.55,-215.43))+1128.84);
    portrait.y-=38.*smoothstep(.24,.371,VERTEX.y);
    crop_uv=(portrait-vec2(61.,85.))/vec2(820.,600.);
    photo_uv=(pixel-vec2(550.,232.))/vec2(256.,250.);
	photographed_side=smoothstep(.0,.57,dot(NORMAL,normalize(vec3(.28,-.19,.94))));
}
void fragment(){
	vec3 point=(head_position-vec3(0.,.194,-.018))/vec3(.139,.198,.151);
	vec3 unit=normalize(point);
	float a=atan(unit.x,unit.z);
	float u=a/6.283185+.5;
	float v=acos(clamp(unit.y,-1.,1.))/2.19;
	vec3 fiber=texture(flow,vec2(u,v)).rgb;
    // At the hairline the opaque cap breaks up into groups of fine strands.
    float whorl=sin(167.*a+2.3*sin(a*9.+v*3.)+12.*v);
    float cutoff=.16+.47*fiber.g+.14*whorl;
    vec4 clipped=barber_crop(head_position);
    float back_angle=smoothstep(1.04,1.54,abs(a));
    float hem=(1.-smoothstep(.125,.217,head_position.y))*back_angle;
    float density=COLOR.a*(1.-hem*.70*(1.-clipped.a));
    if (density < cutoff*smoothstep(.50,1.1,abs(a))) { discard; }
	float coarse=fiber.r-.45;
	float fine=fiber.g-.48;
	vec3 n=normalize(surface_n);
	float sky=smoothstep(-.26,.94,n.y);
	float softlight=max(dot(n,normalize(vec3(-.34,.58,.73))),0.);
	float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.9);
	vec3 dark=mix(vec3(.036,.033,.034),vec3(.078,.074,.076),sky*.75+.25*softlight);
	vec3 sheen=vec3(.034,.034,.038)*(.38+fiber.b)*sky+vec3(.021,.019,.020)*rim;
	float strand_tint=clamp(dot(COLOR.rgb,vec3(.25,.55,.20))*2.6,.16,.80);
	vec3 strands=mix(.91,1.07,strand_tint)*dark*(1.+1.75*coarse+.33*fine)+sheen*(1.+2.*coarse);
	vec4 sample_color=texture(photo,photo_uv);
	float blend=photographed_side*sample_color.a*(.88-.16*smoothstep(.29,.38,head_position.y));
	float old_luma=dot(sample_color.rgb,vec3(.25,.55,.20));
    vec3 old_fiber=vec3(.99,1.,1.015)*clamp(old_luma*.65,.028,.14);
    strands=mix(strands,old_fiber*(.95+.13*fine),blend*.63);
	vec4 fringe=texture(scalp,photo_uv);
	float edge=photographed_side*smoothstep(.018,.075,head_position.z)*(1.-smoothstep(.275,.315,head_position.y));
	strands=mix(strands,min(fringe.rgb,vec3(.135,.122,.111)),edge*fringe.a*.36);
    vec4 crop=texture(frontal_crop,crop_uv);
    float frontal=smoothstep(-.12,.65,cos(a));
    vec3 walnut=crop.rgb*(.96+.22*coarse+.16*fine)+sheen*.13;
    vec3 shade=mix(strands,walnut,crop.a*frontal*.90);
    float close_cut=back_angle*(1.-smoothstep(.26,.355,head_position.y));
    vec3 barber=clipped.rgb*(.92+.32*fine+.57*coarse)+sheen*.17;
    shade=mix(shade,barber,clipped.a*(.54+.42*close_cut));
    float value=dot(shade,vec3(.25,.55,.20));
    shade=mix(shade,vec3(.99,1.,1.015)*value,.76);
    // Keep the same pigment and highlight in the player's approved v2.3 fringe.
    vec3 original_base=mix(vec3(.061,.055,.056),vec3(.12,.113,.114),sky*.75+.25*softlight);
    vec3 original_sheen=vec3(.066,.066,.071)*(.38+fiber.b)*sky+vec3(.052,.049,.048)*rim;
    vec3 original=original_base*(1.+1.75*coarse+.33*fine)+original_sheen*(1.+2.*coarse);
    original=mix(original,sample_color.rgb*(.96+.18*fine),blend);
    original=mix(original,fringe.rgb,edge*fringe.a*.91);
    ALBEDO=mix(original,shade,smoothstep(.66,1.47,abs(a)));
}
