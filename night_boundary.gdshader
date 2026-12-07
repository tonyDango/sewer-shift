shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled,depth_draw_never;
void fragment(){
	float x=UV.x*6.283185;
	float y=UV.y;
	float drift=.5+.5*sin(x*21.+y*12.-TIME*2.2+sin(x*13.-TIME));
	float smoke=pow(1.-y,2.)*(.32+.45*drift);
	float hem=exp(-y*65.);
	float blade=fract(UV.x*38.-TIME*.35+y*.78);
	float edge=(1.-smoothstep(.012,.085,abs(blade-.46)))*smoothstep(.04,.12,y)*(1.-smoothstep(.14,.49,y));
	vec3 c=mix(vec3(.039,.018,.115),vec3(.23,.10,.44),drift);
	ALBEDO=mix(c,vec3(.78,.56,1.),max(hem,edge));
	ALPHA=clamp(smoke+hem*.9+edge*.82,0.,.92);
}
