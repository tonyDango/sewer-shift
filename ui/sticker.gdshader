shader_type canvas_item;
uniform int cell;
void fragment(){
	vec4 texel = texture(TEXTURE, UV);
	// Keep the black ink inside the die-cut outline.
	float diff = distance(texel.rgb, vec3(.043,.098,.137));
	vec2 p = UV * vec2(890.,668.);
	if ((cell == 10 && p.x>645. && p.y>511.) ||
		(cell == 11 && p.x<660. && p.y<505.)) discard;
	COLOR.a *= smoothstep(.025,.095,diff);
}
