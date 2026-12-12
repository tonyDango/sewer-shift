shader_type spatial;
render_mode cull_disabled;
uniform vec4 dye : source_color = vec4(1.0);
uniform sampler2D photo_fabric : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D chest_ink : repeat_disable, filter_linear_mipmap;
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
void fragment(){
	vec3 weights=pow(abs(normalize(rest_normal)),vec3(4.0));
	weights/=max(dot(weights,vec3(1.0)),.0001);
	vec3 sx=texture(photo_fabric,vec2(rest_point.z,-rest_point.y)*density).rgb;
	vec3 sy=texture(photo_fabric,vec2(rest_point.x,rest_point.z)*density).rgb;
	vec3 sz=texture(photo_fabric,vec2(rest_point.x,-rest_point.y)*density).rgb;
	vec3 weave=weights.x*sx+weights.y*sy+weights.z*sz;
	vec3 pigment=dye.rgb*COLOR.rgb;
	float relief=weave.g*(cotton_panel?.000162:.000204);
	float folds=0.;
	if(cut==1){
		vec2 uv=clamp(vec2(rest_point.x/.63+.5,(2.048-rest_point.y)/.889),vec2(.002),vec2(.998));
		float facing=normalize(rest_normal).z;
		// Opposite back panels are observed from opposite horizontal directions.
		float front=texture(panel_map,uv).r-.5;
		float back=texture(panel_map,vec2(1.-uv.x,uv.y)).g-.5;
		float side=texture(panel_map,vec2(clamp(.5-rest_point.z/.42,.002,.998),uv.y)).b-.5;
		folds=mix(side,mix(back,front,step(0.,facing)),smoothstep(.08,.80,abs(facing)));
		folds*=smoothstep(1.16,1.27,rest_point.y)*(1.-smoothstep(1.95,2.045,rest_point.y));
		relief+=folds*.00009;
		vec2 print_uv=(rest_point.xy-vec2(.157,1.832))/vec2(.131,-.063)+.5;
		if(all(greaterThanEqual(print_uv,vec2(0.)))&&all(lessThanEqual(print_uv,vec2(1.)))){
			float ink=texture(chest_ink,print_uv).r*smoothstep(.32,.86,facing);
			pigment=mix(pigment,vec3(.55,.65,.32),.90*ink);
		}
	}
	float shadow = 1.;
	if (cut==1) {
		float u = length((rest_point.xz+vec2(0.,.062))*vec2(.87,1.));
		float collar = smoothstep(2.008,2.041,rest_point.y)*(1.-smoothstep(.119,.156,u));
		float rib = sin(atan(rest_point.z+.062,rest_point.x)*158.);
		relief += rib*.000083*collar;
		shadow -= collar*(.015-.016*rib);
		shadow -= .060*smoothstep(1.914,2.055,rest_point.y)*(1.-smoothstep(.15,.245,u));
		shadow -= .103*smoothstep(.225,.327,abs(rest_point.x))*exp(-abs(rest_point.y-1.758)*6.);
	} else if (cut==2) {
		shadow -= .148*(1.-smoothstep(-.119,-.03,rest_point.x*sleeve_side));
	} else if (!cotton_panel && rest_point.y<0.) {
		shadow -= .138*smoothstep(-.266,-.091,rest_point.y);
		shadow -= .094*smoothstep(.08,.125,abs(rest_point.x))*exp(-abs(rest_point.y+.306)*68.);
	}
	pigment*=shadow*(1.+(weave.r-.5)*(cotton_panel?.165:.204)+folds*.215);
	if(!FRONT_FACING) pigment*=.75;
	if(cotton_panel) pigment*=vec3(.993,.99,1.022);
	float sky=dot(normalize(cloth_n),normalize(vec3(-.38,.78,.56)));
	ALBEDO=pigment*(cotton_panel?.49:.605);
	EMISSION=pigment*(cotton_panel?.444+.016*sky:.284+.020*sky);
	ROUGHNESS=clamp((cotton_panel?.83:.80)+.18*(weave.b-.50),.72,.97);
	SPECULAR=cotton_panel?.20:.17;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 t=cross(dy,NORMAL),b=cross(NORMAL,dx);
	float det=dot(dx,t);
	NORMAL=normalize(NORMAL-(dFdx(relief)*t+dFdy(relief)*b)*sign(det)/max(abs(det),1.e-8));
}
void light(){
	float nl=max(dot(NORMAL,LIGHT),0.);
	vec3 incident=clamp(LIGHT_COLOR*0.31831,vec3(0.),vec3(.68))*ATTENUATION;
	DIFFUSE_LIGHT+=incident*(.92*nl+.08*nl*nl);
	float cloth_sheen=pow(1.-max(dot(NORMAL,VIEW),0.),3.4)*nl;
	SPECULAR_LIGHT+=incident*.067*cloth_sheen;
}
