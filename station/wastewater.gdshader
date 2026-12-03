shader_type spatial;
render_mode cull_disabled;
uniform bool cascade=false;
varying vec3 wp;
varying vec3 geo;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	geo=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float wave(vec2 p){
	float t=TIME;
	return sin(p.x*2.23+p.y*1.47-t*1.85+sin(p.y*1.57-t*.72)*.78)*.45
		 +sin(p.y*4.2-p.x*2.3+t*2.27)*.31+sin(p.x*7.7+p.y*4.9-t*3.62)*.15;
}
float hash(vec2 v){
	vec3 a=fract(vec3(v.xyx)*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);
}
float turbulence(vec2 uv){
	vec2 i=floor(uv),f=fract(uv);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float t=TIME;
	vec2 p=wp.xz;
	float w=wave(p);
	float angle=1.-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
	float crest=smoothstep(.48,.94,w);
	float sky=pow(angle,2.7);
	vec3 liquid=mix(vec3(.041,.059,.052),vec3(.087,.114,.099),.52+.29*w);
	liquid+=sky*vec3(.063,.111,.116)*(.29+.42*crest);
	float slope=cascade ? 1.-abs(geo.y) : 0.;
	if(slope>.045){
		float streak=turbulence(vec2(wp.x*5.6+sin(wp.y*3.2-t*1.1)*.35,wp.y*2.7+t*2.7));
		float bubble=turbulence(vec2(wp.x*16.+streak*3.3,wp.y*6.9+t*5.8));
		float agitation=smoothstep(.49,.79,streak*.55+bubble*.45);
		liquid=mix(liquid,vec3(.28,.319,.270),slope*(.10+.58*agitation));
	}
	vec2 fall=p-vec2(1.6,-22.9);
	float rings=sin(length(fall*vec2(.46,1.1))*12.-t*4.+w*1.3);
	float foam=exp(-length(fall*vec2(.38,1.18))*.73)*smoothstep(.62,.96,rings)*turbulence(p*3.3);
	if(!cascade)liquid+=foam*vec3(.16,.17,.14);
	vec3 n=normalize(NORMAL);
	vec3 derivative=vec3(dFdx(w),dFdy(w),0.);
	NORMAL=normalize(n+vec3(derivative.xy*.30,0.));
	ALBEDO=liquid;
	ROUGHNESS=mix(.37,.48,slope);
	METALLIC=.05;
	SPECULAR=.24;
}