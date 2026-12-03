shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
varying vec4 flame;
varying vec2 tile;
void vertex() {
	flame = COLOR;
	tile = INSTANCE_CUSTOM.xy;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 f = fract(p);
	vec2 u = f*f*(3.0-2.0*f);
	vec2 i = floor(p);
	return mix(mix(grain(i),grain(i+vec2(1,0)),u.x),mix(grain(i+vec2(0,1)),grain(i+vec2(1)),u.x),u.y);
}
void fragment() {
	vec2 p = (UV-0.5)*2.0;
	vec2 flow = UV*4.0 + tile*39.0 - vec2(0.0, TIME*5.0);
	float n = 0.66*noise2(flow)+0.34*noise2(flow*2.15);
	float mask = 1.0-smoothstep(0.42,1.0,length(p)+(n-0.5)*0.61);
	float core = smoothstep(0.39,0.91,mask+n*0.16);
	ALBEDO = mix(flame.rgb*0.8,flame.rgb+vec3(0.32,0.19,0.035),core);
	ALPHA = mask*flame.a;
}
