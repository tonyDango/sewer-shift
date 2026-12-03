shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
float grain(vec2 p) {
	p = fract(p*vec2(.1031,.11369));
	p += dot(p,p.yx+19.19);
	return fract((p.x+p.y)*p.x);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(scene,uv).rgb;
	float y = dot(base,vec3(.28,.57,.15));
	vec3 plate = mix(vec3(.057,.085,.079),vec3(.99,.86,.65),clamp((y-.032)*1.27,0.0,1.0));
	vec3 col = mix(base,plate,.26);
	col=(col-vec3(.24))*1.095+vec3(.24);
	vec2 p=uv/SCREEN_PIXEL_SIZE;
	float hatch=sin(p.x*.57+p.y*.88)*.5+.5;
	float shade=(1.0-smoothstep(.12,.52,y))*.025;
	col-=smoothstep(.78,1.,hatch)*shade;
	col+=(grain(floor(p))-.5)*.012;
	float edge=smoothstep(.57,.92,length((uv-vec2(.62,.47))*vec2(.88,1.05)));
	COLOR=vec4(col*(1.0-.24*edge),1.);
}