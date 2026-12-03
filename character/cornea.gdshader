shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
void fragment() {
	float r = length(UV);
	float iris = 1.-smoothstep(.88,1.0,r);
	float rim = smoothstep(.68,.97,r);
	float pupil = 1.-smoothstep(.39,.47,r);
	float ray = .5+.5*sin(atan(UV.y,UV.x)*52.+sin(atan(UV.y,UV.x)*18.)*2.);
	vec3 stroma = mix(vec3(.123,.069,.045),vec3(.255,.145,.084),ray*.42+.24*(1.-rim));
	stroma=mix(stroma,vec3(.085,.058,.050),rim*.64);
	vec3 sclera=mix(vec3(.53,.46,.415),vec3(.46,.32,.29),smoothstep(1.02,1.93,r));
	vec3 base=mix(sclera,stroma,iris);
	base=mix(base,vec3(.040,.034,.036),pupil);
	float lidshade=smoothstep(-.15,.44,UV.y);
	base*=1.-.28*lidshade;
	float glint=1.-smoothstep(.025,.105,length(UV-vec2(-.30,.10)));
	float bounce=1.-smoothstep(.025,.075,length(UV-vec2(.25,-.25)));
	ALBEDO=base;
	EMISSION=base*.66+vec3(.46,.43,.39)*glint+vec3(.16,.17,.19)*bounce;
	ROUGHNESS=.21; SPECULAR=.36;
}
#include "res://character/head_skin_light.gdshaderinc"
