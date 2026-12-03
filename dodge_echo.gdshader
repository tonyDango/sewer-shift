shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha, shadows_disabled;

uniform float dissolve = 0.0;
uniform bool is_cloth = false;
uniform vec2 blend_zone = vec2(1.1,1.75);
uniform mat4 joint_correction;
uniform int cut = 0;
uniform float sleeve_side = 1.0;
varying vec3 world_p;
float field(vec3 p) {
	return .5 + .23*sin(p.y*12.9+p.z*7.1+sin(p.x*9.3)) + .15*sin(p.x*18.2-p.y*8.1+p.z*5.1) + .11*cos(p.x*11.0+p.y*16.8);
}
void vertex() {
	if (is_cloth) {
		float w = 1.0-smoothstep(blend_zone.x,blend_zone.y,VERTEX.y);
		if (cut==2) w=(1.0-w)*mix(.24,1.,1.-smoothstep(-.072,.054,VERTEX.x*sleeve_side));
		VERTEX = mix(VERTEX,(joint_correction*vec4(VERTEX,1.)).xyz,w);
		NORMAL = normalize(mix(NORMAL,mat3(joint_correction)*NORMAL,w));
	}
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	float flame = field(world_p);
	float late = smoothstep(.27,1.,dissolve);
	float coverage = smoothstep(late-.15,late+.05,flame);
	if (coverage<.03) discard;
	float edge = pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),1.18);
	float fringe = (1.-smoothstep(.0,.15,flame-late))*late;
	float light = .5+.5*dot(normalize(NORMAL),normalize(vec3(-.4,.77,.48)));
	vec3 jade = mix(vec3(.028,.14,.15),vec3(.16,.46,.42),light);
	vec3 amber = mix(vec3(.93,.61,.22),vec3(.99,.9,.62),edge);
	ALBEDO = mix(jade,amber,clamp(edge*.91+fringe*.8+(1.-smoothstep(.0,.15,dissolve))*.26,0.,1.));
	ALPHA = coverage*(.57+.34*edge)*(1.-smoothstep(.79,1.,dissolve));
}