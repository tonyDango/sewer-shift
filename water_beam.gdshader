shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.2,0.9,1.0,1.0);
uniform float span = 12.0;
uniform float clock_time = 0.0;
uniform float coat = 1.0;
varying float along;
void vertex(){
	along = UV.y;
	float z = VERTEX.y + 0.5;
	float meters = z * span;
	float fade_in = smoothstep(0.0,1.1,meters);
	float flare = mix(0.19,1.0,fade_in);
	float corrugation = 1.0 + 0.023*sin(meters*18.0-clock_time*38.0+UV.x*12.566);
	VERTEX.xz *= flare*corrugation;
	along = meters;
}
void fragment(){
	float a = UV.x*6.2831853;
	float ribbon = pow(0.5+0.5*cos(a*3.0+along*2.4-clock_time*18.0),8.0);
	float other = pow(0.5+0.5*cos(a*5.0-along*3.8+clock_time*25.0),11.0);
	float packet = pow(0.5+0.5*cos(along*5.0-clock_time*37.0+sin(a*3.0)),6.0);
	float fres = pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),1.3);
	float glints = 0.49*ribbon+0.19*other+0.19*packet;
	ALBEDO = mix(tint.rgb,vec3(0.81,1.0,0.99),glints+fres*0.14);
	EMISSION = ALBEDO*(0.28+glints*0.76);
	ALPHA = tint.a * clamp(0.28+0.69*coat+glints+fres*0.32,0.0,1.0);
}