shader_type spatial;
#include "res://character/blink.gdshaderinc"
void vertex() {
	VERTEX.z -= 0.0028 * closure(TIME);
}
void fragment() {
	vec2 gaze = vec2(.019*sin(TIME*1.5)+.014*tanh(8.*sin(TIME*1.23)), .006*sin(TIME));
	vec2 eye = UV - vec2(.50,.478) - gaze;
	float r = length(eye);
	float angle = atan(eye.y, eye.x);
	float rays = .46+.28*sin(61.*angle+22.*r)+.24*sin(101.*angle-10.*r);
	float iris = smoothstep(.067,.093,r)*(1.-smoothstep(.143,.183,r));
	vec3 color = vec3(.076,.046,.040)+vec3(.221,.112,.057)*iris*(.58+rays*.49+eye.y*1.5);
	float edge = smoothstep(.17,.199,r);
	vec3 sclera = mix(vec3(.582,.444,.375),vec3(.412,.198,.124),smoothstep(.28,.48,r));
	color = mix(color, sclera, edge);
	color *= .62+.36*smoothstep(.395,.562,UV.y);
	vec2 spot = (eye-vec2(.067,-.031)-VIEW.xy*.02)*vec2(45.,60.);
	float shine = exp(-dot(spot,spot));
	ALBEDO = color * .63;
	EMISSION = color * .405 + vec3(.96,.97,1.) * shine * .82;
	SPECULAR = .16;
	ROUGHNESS = .21;
}
