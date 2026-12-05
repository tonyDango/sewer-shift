shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform float flash = 0.0;
uniform float frost = 0.0;
uniform float poison = 0.0;
uniform float fire = 0.0;
uniform float spark = 0.0;
varying vec3 p;
void vertex() {
	p = VERTEX;
	VERTEX += NORMAL * 0.005;
}
void fragment() {
	float rim=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),1.1);
	float veins=abs(sin(p.x*18.0+sin(p.z*17.0)+p.y*15.0));
	float waves=sin(p.y*21.0-TIME*5.0+sin(p.x*16.0+p.z*7.0));
	vec3 col=vec3(.08,.45,.92);
	float alpha=frost*(.32+.40*rim+.23*smoothstep(.92,1.0,veins));
	if(poison>0.0){col=vec3(.29,.83,.045);alpha=max(alpha,poison*(.15+.45*rim));}
	if(fire>0.0){col=mix(vec3(.99,.075,.008),vec3(1.,.65,.045),smoothstep(.3,1.,waves));alpha=max(alpha,fire*(.22+.52*rim+.15*waves));}
	if(spark>0.0){col=vec3(1.,.78,.035);alpha=max(alpha,spark*(.25+.65*rim));}
	ALBEDO=mix(col,vec3(1.,.99,.95),flash);
	ALPHA=clamp(max(alpha,flash*.91),0.,.95);
}
