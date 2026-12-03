shader_type spatial;
uniform vec4 base_color : source_color;
varying vec3 room_position;

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(18.07, 71.13))) * 43758.5453);
}
float noise_field(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash_cell(cell),hash_cell(cell+vec2(1,0)),f.x),mix(hash_cell(cell+vec2(0,1)),hash_cell(cell+vec2(1)),f.x),f.y);
}
void vertex() {
	room_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float along = atan(room_position.z, room_position.x) * 28.4;
	vec2 wall = vec2(along,room_position.y);
	float grain = noise_field(wall*18.0);
	float streak = smoothstep(0.36,0.84,noise_field(wall*vec2(2.15,0.32)) + 0.10*noise_field(wall));
	float waterline = (1.0-smoothstep(0.7,2.8,room_position.y + 0.36*noise_field(wall)));
	vec3 concrete = base_color.rgb * (0.92+grain*0.12);
	concrete *= 1.0-streak*0.17-waterline*0.33;
	ALBEDO = mix(concrete,concrete*vec3(0.65,0.92,0.73), waterline*0.56);
	ROUGHNESS = 0.91 - 0.24*(0.53*streak+0.47*waterline);
	SPECULAR = 0.19;
}
