shader_type canvas_item;
render_mode unshaded;

uniform sampler2D feed : hint_screen_texture, filter_linear, repeat_disable;
uniform float phase = 0.0;
float pulse(float t, float start, float end) {
	return smoothstep(start,start+0.007,t)*(1.0-smoothstep(start+0.007,end,t));
}
void fragment(){
	vec2 uv = SCREEN_UV;
	vec2 d = uv-vec2(0.51,0.49);
	float perimeter = smoothstep(0.20,0.67,length(d*vec2(1.06,0.91)));
	float dash = pulse(phase,0.314,0.384)+0.42*pulse(phase,0.511,0.547);
	vec3 c = texture(feed,uv).rgb;
	vec2 delta = d*perimeter*dash*0.022;
	c = mix(c,texture(feed,uv-delta).rgb,0.21*dash*perimeter);
	c = mix(c,texture(feed,uv-2.0*delta).rgb,0.11*dash*perimeter);
	float weight = (1.0-smoothstep(0.88,0.99,phase));
	float l = dot(c,vec3(.23,.64,.13));
	vec3 grade = (c-0.40)*1.10+0.40;
	grade += vec3(-0.015,0.013,0.026)*(1.0-smoothstep(.09,.54,l));
	grade += vec3(.021,.009,-.014)*smoothstep(.5,.96,l);
	grade *= 1.0-perimeter*(0.20+0.09*(1.0-smoothstep(.29,.34,phase)));
	float impact = pulse(phase,.813,.831);
	vec3 print_color = mix(vec3(.04,.12,.14),vec3(.99,.85,.61),smoothstep(.15,.66,l));
	grade = mix(grade,print_color,.62*impact);
	COLOR = vec4(mix(c,grade,weight),1.0);
}