shader_type spatial;
uniform vec4 graphite : source_color = vec4(0.118, 0.108, 0.115, 1.0);
uniform vec4 lower_rim : source_color = vec4(0.219, 0.204, 0.202, 1.0);
varying float graphite_weight;

void vertex() {
	graphite_weight = smoothstep(0.181, 0.204, VERTEX.y);
}

void fragment() {
	vec3 finish = mix(lower_rim.rgb, graphite.rgb, graphite_weight);
	ALBEDO = finish;
	METALLIC = mix(0.48, 0.10, graphite_weight);
	ROUGHNESS = mix(0.32, 0.50, graphite_weight);
	SPECULAR = 0.24;
}
