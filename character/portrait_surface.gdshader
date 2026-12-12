shader_type spatial;
#include "res://character/blink.gdshaderinc"
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform int part = 0;
varying vec3 rest;
varying vec3 n;

uniform mat4 collar_from_head = mat4(1.0);
uniform bool under_crown = false;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
	rest = VERTEX;
	n = NORMAL;
	if (part == 2) {
		float travel = closure(TIME);
		VERTEX.y += (UV2.x - 0.5) * travel / 35.0;
		VERTEX.z += 0.0016 * (1.0 - UV2.y) * travel;
	}
	float collar = 1.0 - smoothstep(-0.085, 0.045, VERTEX.y);
	VERTEX = mix(VERTEX, (collar_from_head * vec4(VERTEX, 1.0)).xyz, collar);
	NORMAL = normalize(mix(NORMAL, mat3(collar_from_head) * NORMAL, collar));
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
	float ax = abs(rest.x-.002);
	float muzzle = exp(-length(vec2(ax/.05,(rest.y-.082)/.023)));
	float t_zone = exp(-length(vec2(ax/.047,(rest.y-.154)/.077)));
	float ao = 1.0 - .13 * (1.-smoothstep(-.034,.044,rest.y)) * (.64+.36*face);
	ao *= 1.-.11*exp(-length(vec2((ax-.113)/.028,(rest.y-.142)/.045)));
	if (part == 2) {
		float rim = 1.-smoothstep(.0,.36,UV2.y);
		skin = mix(skin,vec3(.51,.27,.20),.33*closure(TIME));
		skin *= 1.0-.26*rim;
	}
	if (part == 1) {
		float inner = 1.-smoothstep(.127,.151,abs(rest.x));
		float rear = smoothstep(-.05,.69,-n.z);
		float edge = smoothstep(.133,.155,abs(rest.x));
		skin *= vec3(.986,.931,.926)*(1.-inner*(.103+.163*rear));
		skin += rear*edge*vec3(.046,-.013,-.016);
	}
	float scalp = smoothstep(.21,.32,rest.y) * (1.-smoothstep(.21,.49,skin.r));
	skin = mix(skin,skin*.59+vec3(.033,.029,.026),scalp);
	if(part == 0){
		float crown = smoothstep(.295,.358,rest.y);
		skin = mix(skin, min(skin,vec3(.19,.171,.164)), crown);
		vec2 aperture = vec2((ax-.023)/.009, (rest.y-.120-(ax-.023)*.19)/.0036);
		float shadow = exp(-dot(aperture,aperture));
		skin *= 1.-.39*shadow*face;
		float columella = exp(-length(vec2(ax/.013,(rest.y-.122)/.006)));
		skin += face*columella*vec3(.106,.065,.052);
	}
	skin *= ao * (1.0 + bare * (.094*grain.r+.024*grain.b));
	skin += vec3(.014,-.003,-.005) * bare * grain.g;
	float h = grain.r * .000105 * bare;
	vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
	vec3 s=cross(dy,NORMAL), b=cross(NORMAL,dx);
	float det=dot(dx,s);
	NORMAL = normalize(NORMAL - (dFdx(h)*s + dFdy(h)*b) * sign(det)/max(.000000001,abs(det)));
	ALBEDO = skin * .576;
	EMISSION = skin * .485;
	ROUGHNESS = clamp(.69 - face * (.26*muzzle+.22*t_zone) + grain.g*.10,.38,.84);
	SPECULAR = mix(.08,.22,bare);
}
void light(){
	float nl = dot(NORMAL,LIGHT);
	vec3 skin_wrap = vec3(.34,.24,.20);
	vec3 diffuse = clamp((nl+skin_wrap)/(1.+skin_wrap),vec3(0.),vec3(1.));
	vec3 incident = LIGHT_COLOR * .31831 * ATTENUATION;
	DIFFUSE_LIGHT += diffuse * incident;
	float shine = pow(max(dot(NORMAL,normalize(LIGHT+VIEW)),0.),mix(120.,22.,ROUGHNESS));
	SPECULAR_LIGHT += incident * shine * max(nl,0.) * .021;
}
