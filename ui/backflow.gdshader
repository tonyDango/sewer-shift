shader_type canvas_item;
render_mode unshaded;
uniform float mist;
uniform float outside;
uniform float arrival;
float noise2(vec2 p) {
	vec2 i=floor(p), u=fract(p);
	u=u*u*(3.0-2.0*u);
	vec4 seeds=vec4(0.,1.,61.,62.)+dot(i,vec2(1.,61.));
	vec4 h=fract(sin(seeds)*4375.5453);
	return mix(mix(h.x,h.y,u.x),mix(h.z,h.w,u.x),u.y);
}
void fragment() {
	vec2 p=(UV-.5)*vec2(1.,SCREEN_PIXEL_SIZE.x/SCREEN_PIXEL_SIZE.y);
	float d=length(p);
	float angle=atan(p.y,p.x+.00001);
	float n=noise2(p*9.+vec2(TIME*.4,-TIME*.26))*.66+noise2(p*24.-TIME*.33)*.34;
	float iris=smoothstep(.86-mist*.99,.98-mist*.99,d+n*.095);
	float cloud=mist*mix(iris,1.,smoothstep(.82,.99,mist));
	float fringe=smoothstep(.14,.50,d)*(.55+.45*n);
	float blade=pow(max(0.,sin(angle*13.+d*20.+TIME*6.+n*4.)),10.)*fringe;
	vec3 purple=mix(vec3(.08,.037,.17),vec3(.73,.58,.98),blade);
	float threat=outside*fringe*(.43+.57*blade);
	float entry=arrival*fringe*.58;
	vec3 color=mix(purple,vec3(.012,.012,.025)+n*.025,cloud);
	COLOR=vec4(color,max(cloud,max(threat,entry)));
}
