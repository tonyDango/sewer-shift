shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
uniform vec4 dye : source_color;
uniform bool mist=false;
uniform bool stone=false;
void fragment(){
	float a=UV.x*6.283185;
	float flow=a*3.0+UV.y*18.0-TIME*6.5;
	float fold=sin(flow+0.84*sin(a*2.0-UV.y*9.0+TIME*2.0));
	float wisps=sin(flow*3.0+1.7*sin(flow*0.7));
	float foam=smoothstep(0.55,0.96,fold+0.13*wisps);
	float rim=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),2.0);
	float flecks=smoothstep(.92,1.0,sin(flow*7.0+sin(a*6.0))*sin(a*11.0-UV.y*16.0));
	vec3 pearl=mix(dye.rgb,vec3(.94,1.0,.97),.82);
	ALBEDO=mix(dye.rgb*(.32+.34*(.5+.5*fold)),pearl,clamp(foam*.63+rim*.63+flecks*.21,0.0,1.0));
	ALPHA=mist ? (.24+.46*foam+.16*rim)*smoothstep(0.0,.08,UV.y)*smoothstep(0.0,.13,1.0-UV.y) : .78+.2*rim;
	if(stone){
		float facet=floor(fract(UV.x)*6.0);
		ALBEDO=mix(dye.rgb*.59,pearl,.23+.36*rim+.38*abs(sin(facet*3.9)));
		ALPHA=.94;
	}
}
