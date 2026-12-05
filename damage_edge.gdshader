shader_type canvas_item;
render_mode unshaded;
uniform float critical : hint_range(0.0, 1.0) = 0.0;
uniform float impact : hint_range(0.0, 1.0) = 0.0;
uniform vec2 bearing = vec2(0.0);
uniform bool shielded = false;

void fragment() {
	vec2 p=UV*2.0-1.0;
	float edge=max(abs(p.x),abs(p.y));
	float rim=smoothstep(.65,1.,edge);
	float breath=.82+.18*sin(TIME*2.6);
	float side=length(bearing)<.01 ? .75 : smoothstep(-.66,.8,dot(normalize(p+vec2(.0001)),bearing));
	float hurt=impact*(.13+smoothstep(.34,1.,edge)*(.37+.56*side));
	float low=critical*rim*breath;
	vec3 color=mix(vec3(.88,.016,.042),vec3(1.,.20,.075),impact*side);
	if(shielded && hurt>low) color=vec3(.35,.92,1.);
	COLOR=vec4(color,clamp(max(low*.81,hurt),0.,.91));
}
