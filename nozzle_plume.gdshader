shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

float rough(vec2 p) {
	vec2 i=floor(p);
	vec2 t=fract(p); t=t*t*(3.0-2.0*t);
	vec2 seed=vec2(13.413,67.713);
	return mix(mix(fract(sin(dot(i,seed))*32731.179),fract(sin(dot(i+vec2(1,0),seed))*32731.179),t.x),
		mix(fract(sin(dot(i+vec2(0,1),seed))*32731.179),fract(sin(dot(i+vec2(1,1),seed))*32731.179),t.x),t.y);
}
void fragment() {
	float along=1.0-UV.y;
	float twist=5.0*sin(UV.x*6.283185+along*4.0);
	float flow=rough(vec2(UV.x*15.0+twist,along*8.0-TIME*12.0));
	float tongues=rough(vec2(UV.x*9.0+twist*0.5,along*5.0-TIME*8.0));
	float end=0.40+0.62*tongues;
	float fade=(1.0-smoothstep(end-0.17,end,along))*smoothstep(0.03,0.8,flow+0.32-along*0.39);
	float hot=clamp(1.0-along*1.75+flow*0.16,0.0,1.0);
	ALBEDO=mix(vec3(1.0,0.12,0.012),vec3(1.0,0.77,0.19),hot);
	ALPHA=fade*(0.48+0.25*hot);
}
