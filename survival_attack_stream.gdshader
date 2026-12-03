shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() {
	float z=UV.y;
	float pulse=sin(z*36.0-TIME*32.0+sin(UV.x*12.566)*0.65);
	VERTEX.xy *= 1.0+0.12*pulse;
	VERTEX.y+=sin(z*18.0-TIME*23.0)*0.036*z;
}
void fragment() {
	float flow=UV.y*8.5-TIME*5.8;
	float stripe=sin(6.283*(UV.x*3.0+0.28*sin(flow*2.8))+flow*2.3);
	float beads=sin(flow*6.283+2.7*sin(UV.x*25.133));
	vec3 base=mix(vec3(0.085,0.235,0.019),vec3(0.47,0.80,0.065),smoothstep(-0.9,0.0,stripe));
	base=mix(base,vec3(0.89,1.0,0.42),smoothstep(0.64,0.96,0.73*stripe+0.27*beads));
	ALBEDO=base;
}