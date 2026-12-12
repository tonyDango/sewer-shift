shader_type spatial;
#include "res://character/blink.gdshaderinc"
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform int part = 0;
varying vec3 rest;
varying vec3 n;
varying float luster;

uniform mat4 collar_from_head = mat4(1.0);
uniform bool under_crown = false;
uniform bool under_band = false;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
	rest = VERTEX;
	n = NORMAL;
	if (part == 2) {
		float travel = closure(TIME);
		VERTEX.y += (UV2.x - 0.5) * travel / 35.0;
		VERTEX.z += 0.0016 * (1.0 - UV2.y) * travel;
	}
	// Ease the throat and nape into the shirt, leaving the jaw unchanged.
	float neck_y = (VERTEX.y+.077)/.029;
	float contour = exp(-neck_y*neck_y);
	VERTEX.z += .008*contour*(1.-2.*smoothstep(-.13,.04,VERTEX.z));
	float collar = 1.0 - smoothstep(-0.109, 0.036, VERTEX.y);
	VERTEX = mix(VERTEX, (collar_from_head * vec4(VERTEX, 1.0)).xyz, collar);
	NORMAL = normalize(mix(NORMAL, mat3(collar_from_head) * NORMAL, collar));
	if (under_crown || under_band) {
		float fit = smoothstep(.208,.252,VERTEX.y);
		if (under_band) fit *= 1.-smoothstep(.281,.327,VERTEX.y);
		VERTEX.xz = mix(VERTEX.xz,(UV2-vec2(.5))*.992,fit);
	}
	if (under_crown) {
		float crown = smoothstep(0.24, 0.37, VERTEX.y);
		VERTEX.xz *= 1.0 - 0.07 * crown;
		VERTEX.y -= 0.016 * crown;
	}
}

vec3 pores(vec2 uv) {
	// Mirror the clean top strip, outside the alignment swatch in the atlas.
	return texture(detail,vec2(uv.x, .035+.63*abs(fract(uv.y*1.58)-.5))).rgb;
}
void fragment() {
	vec3 skin = texture(pigment, UV).rgb;
	// Recover local contrast in the facial pigment only while close to the camera.
	vec3 blurred = texture(pigment, UV, 1.55).rgb;
	float near_view = 1.-smoothstep(.00048,.0017,length(fwidth(rest)));
	skin += clamp(skin-blurred,vec3(-.043),vec3(.043))*.56*near_view;
	vec3 w = pow(abs(n), vec3(4.));
	w /= max(.001, dot(w,vec3(1.)));
	vec3 grain = w.z * pores(rest.xy*9.4)
		+ w.y * pores(rest.xz*9.4) + w.x * pores(rest.zy*9.4) - .5;
	float bare = smoothstep(.135,.49,skin.r);
	float face = smoothstep(.07,.14,rest.z);
	// Retain the asymmetry of the source smile. Only add small-scale relief;
	// occlusion at the nose and mouth is already in the calibrated albedo.
	float ax = abs(rest.x-.002);
	float ao = 1.0-.026*(1.-smoothstep(-.042,.016,rest.y));
	if(part==2) {
		float shut=closure(TIME);
		float lid=1.-smoothstep(.01,.70,UV2.y);
		vec3 lid_skin=texture(pigment,UV-vec2(0.,.014)).rgb;
		skin=mix(skin,lid_skin,shut*lid);
		skin*=1.-.11*shut*(1.-smoothstep(.02,.25,UV2.y));
	}
	if(part==1) {
		float inner=1.-smoothstep(.119,.146,abs(rest.x));
		float back=1.-smoothstep(-.95,-.15,n.z);
		vec2 f=vec2((abs(rest.x)-.141)/.012,(rest.y-.139)/.027);
		float fold=exp(-dot(f,f));
		skin*=vec3(1.028,.996,.993)*(1.-.10*inner);
		skin*=mix(vec3(1.),vec3(.91,.735,.675)*(1.-.21*fold),back);
	}
	float throat=1.-smoothstep(-.037,.058,rest.y);
	skin*=mix(vec3(.973,1.008,1.026),vec3(1.,1.,1.),throat);
	skin*=ao*(1.+bare*(.048*grain.r+.017*grain.b));
	float h=grain.r*.000068*bare;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 s=cross(dy,NORMAL), b=cross(NORMAL,dx);
	float det=dot(dx,s);
	NORMAL=normalize(NORMAL-(dFdx(h)*s+dFdy(h)*b)*sign(det)/max(.000000001,abs(det)));
	float under_chin=exp(-length(vec2(ax/.125,(rest.y+.009)/.029)));
	float ambient=.671+throat*.134+under_chin*.14;
	ambient+=.118*face*exp(-length(vec2(ax/.057,(rest.y-.121)/.019)));
	ALBEDO=skin*(1.029-ambient);
	EMISSION=skin*ambient;
	if (part==0) {
		float upper=smoothstep(.23,.30,rest.y);
		float rear=1.-smoothstep(-.08,.06,rest.z);
		float hair=max(upper,rear*smoothstep(.028,.112,rest.y));
		float strands=1.-smoothstep(.21,.345,skin.r);
		EMISSION+=mix(vec3(.055,.05,.05),vec3(.034,.032,.032),rear)*hair*strands;
	}
	ROUGHNESS=.67-.15*face*exp(-length(vec2(ax/.032,(rest.y-.151)/.073)));
	luster=mix(.004,.012,smoothstep(.106,.252,skin.r));
}
void light(){
	float nl=dot(NORMAL,LIGHT);
	vec3 wrap=vec3(.58,.53,.52);
	vec3 diffuse=clamp((nl+wrap)/(1.+wrap),vec3(0.),vec3(1.));
	vec3 incident=LIGHT_COLOR*.31831*ATTENUATION;
	DIFFUSE_LIGHT+=diffuse*incident;
	float shine=pow(max(dot(NORMAL,normalize(LIGHT+VIEW)),0.),mix(90.,25.,ROUGHNESS));
	SPECULAR_LIGHT+=incident*shine*max(nl,0.)*luster;
}
