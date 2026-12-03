shader_type canvas_item;
void fragment() {
	vec2 centred = abs(UV*2.0-1.0);
	float edge = pow(max(centred.x,centred.y), 5.0);
	COLOR = vec4(0.89,0.16,0.12,0.56*edge*COLOR.a);
}
