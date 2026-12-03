shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float radius=0.42;
void vertex() {
	float v=UV.y;
	float rough=sin(UV.x*251.327)*0.043+sin(UV.x*69.115)*0.032;
	VERTEX.xz *= max(0.025,radius-(1.0-v)*0.54+rough);
	VERTEX.y += (0.13+0.16*pow(0.5+0.5*sin(UV.x*207.346+radius*2.8),2.0))*sin(v*3.14159);
}
void fragment() {
	float v=UV.y;
	float grain=sin(UV.x*502.654+radius*2.0)+0.42*sin(UV.x*144.513-radius*4.0);
	if(v<0.32 && grain>0.27+v) {discard;}
	vec3 soil=mix(vec3(0.28,0.094,0.035),vec3(0.78,0.33,0.058),smoothstep(0.12,0.68,v));
	ALBEDO=mix(soil,vec3(1.0,0.78,0.38),smoothstep(0.67,0.84,v));
}