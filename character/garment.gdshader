shader_type spatial;
uniform vec4 dye : source_color = vec4(1.0);
uniform sampler2D photo_fabric : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D panel_map : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec2 density = vec2(1.50,2.30);
uniform vec2 blend_zone = vec2(1.1,1.75);
uniform mat4 joint_correction;
uniform int cut = 0;
uniform bool cotton_panel = true;
varying vec3 cloth_n;
uniform float sleeve_side = 1.0;
varying vec3 rest_point;
varying vec3 rest_normal;
void vertex(){
	rest_point=VERTEX;
	rest_normal=NORMAL;
	float weight=1.0-smoothstep(blend_zone.x,blend_zone.y,VERTEX.y);
	if(cut==2) weight=(1.0-weight)*mix(.24,1.,1.-smoothstep(-.072,.054,rest_point.x*sleeve_side));
	VERTEX=mix(VERTEX,(joint_correction*vec4(VERTEX,1.0)).xyz,weight);
	NORMAL=normalize(mix(NORMAL,mat3(joint_correction)*NORMAL,weight));
	cloth_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float line_ink(vec2 p,vec2 a,vec2 b,float radius){
	vec2 ab=b-a;
	float d=length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.,1.));
	return 1.-smoothstep(radius-0.0004,radius+max(0.0004,fwidth(d)),d);
}
void fragment(){
	vec3 w=pow(abs(normalize(rest_normal)),vec3(3.5));
	w/=max(dot(w,vec3(1.0)),0.0001);
	vec3 bx=texture(photo_fabric,vec2(rest_point.z,-rest_point.y)*density).rgb;
	vec3 by=texture(photo_fabric,vec2(rest_point.x,rest_point.z)*density).rgb;
	vec3 bz=texture(photo_fabric,vec2(rest_point.x,-rest_point.y)*density).rgb;
	vec3 detail=bx*w.x+by*w.y+bz*w.z-vec3(0.5);
	float chalk=cotton_panel ? .036*detail.r+.015*detail.g : .064*detail.r+.025*detail.g;
	float height=0.000041*detail.b+0.000012*detail.g;
	vec3 pigment=dye.rgb;
	if(cut==1){
		vec2 uv=vec2(rest_point.x/0.64+0.5,(2.027-rest_point.y)/.905);
		vec3 panel=texture(panel_map,clamp(uv,0.0,1.0)).rgb;
		float front=smoothstep(0.05,0.74,rest_normal.z);
		chalk+=front*(.040*(panel.r-.5)+.023*(panel.g-.5));
		height+=front*(panel.r-.5)*.00007;
		// Pump station number printed on the left breast.
		vec2 p=rest_point.xy-vec2(.170,1.814);
		p.x-=.14*p.y;
		float oval=abs(length((p+vec2(.010,0.))*vec2(1.5,1.))-.0115);
		float ink=1.-smoothstep(.0020,.0026+fwidth(oval),oval);
		ink=max(ink,line_ink(p,vec2(.002,.011),vec2(.020,.011),.0021));
		ink=max(ink,line_ink(p,vec2(.020,.011),vec2(.008,-.012),.0022));
		pigment=mix(pigment,vec3(.48,.59,.27),ink*front*.86);
	}
	float thread=sin(1380.0*rest_point.y)*sin(1215.0*rest_point.x+824.0*rest_point.z);
	float closeup=1.0-smoothstep(.00038,.0015,max(length(dFdx(rest_point)),length(dFdy(rest_point))));
	vec3 cotton=pigment*(1.0+chalk+.018*thread*closeup);
	ALBEDO=cotton*(cotton_panel?.43:.62);
	float fill=cotton_panel?.61+.093*dot(normalize(cloth_n),normalize(vec3(-.43,.72,.61))):.35+.05*clamp(normalize(rest_normal).y,-1.,1.);
	EMISSION=cotton*fill;
	ROUGHNESS=clamp(.92-.08*detail.g,.84,1.0);
	SPECULAR=.10;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 t=cross(dy,NORMAL),b=cross(NORMAL,dx);
	float det=dot(dx,t);
	NORMAL=normalize(NORMAL-(dFdx(height)*t+dFdy(height)*b)*sign(det)/max(abs(det),0.00000001));
}
void light(){
	float nl=dot(NORMAL,LIGHT);
	float cotton=max(0.0,nl*.87+.06);
	DIFFUSE_LIGHT+=clamp(LIGHT_COLOR*0.31831,vec3(0.0),vec3(.72))*ATTENUATION*cotton;
}
