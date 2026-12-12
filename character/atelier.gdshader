shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The second UV channel stores a fabric code and the local visibility bake.
// Grain and macro relief use metric UVs bound to the cloth, never world space.
uniform sampler2D cotton : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D twill : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dermis : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D emblem : repeat_disable, filter_linear_mipmap;
uniform sampler2D fibre : repeat_enable, filter_linear_mipmap_anisotropic;

varying float fuzz;
varying float gloss;
varying vec3 reflectance;

// Only the plush ear panels have material code 12. Keep the roots on
// the band and give the two tips different spring phases after landing.
uniform float ear_swing = 0.0;
void vertex(){
	if (abs(UV2.x-12.)<.5) {
		float h=clamp((VERTEX.y-.375)/.265,0.,1.);
		float side=sign(VERTEX.x);
		float spring=ear_swing*(1.+.2*side)+.06*sin(TIME*3.8+side*1.8);
		VERTEX.x+=.038*h*h*spring;
		VERTEX.y-=.016*h*h*abs(spring);
		VERTEX.z+=.078*h*h*spring;
	}
}

void fragment() {
	float type = floor(UV2.x + .5);
	bool hide = type == 3.;
	bool rubber = type == 5.;
	bool metal = type == 6.;
	bool skin = type == 7. || type == 8.;
	bool wool = type == 2. || type == 9.;
	bool denim = type == 1.;
	bool silk = type == 4. || type==12.;
	vec3 pigment = COLOR.rgb;
	vec2 coord = UV * 6.4;
	vec3 yarn = texture(cotton,coord).rgb;
	if(denim || silk) yarn=texture(twill,coord*.85).rgb;
	if(skin) yarn=texture(dermis,vec2(coord.x,.035+.63*abs(fract(coord.y*1.58)-.5))).rgb;
	vec3 texture_sample=texture(fibre,coord*.52).rgb;
	float tone = yarn.r-.5;
	float height = yarn.g;
	float normal_power = .00022;
	float polish=0.;
	float finish = .78;
	if(wool){
		tone+=texture_sample.g-.5;
		height+=texture_sample.b*.7;
		normal_power=type==9.?.0017:.00054;
		finish=.91;
	}
	if(hide || rubber || metal) {
		height=texture_sample.r;
		normal_power=hide?.00043:.000082;
		tone=texture_sample.g-.5;
		finish=metal?.245:(hide?.46:.645);
	}
	if(skin){
		// A recessed nail uses the same mesh and weights as its fingertip.
		vec2 p=UV*1000.;
		float dorsal=(1.-COLOR.a)*(1.-smoothstep(.45,1.65,length(fwidth(p))));
		float u=p.x/7.55;
		float v=(p.y-10.8)/7.86;
		float bed=pow(pow(abs(u),3.15)+pow(abs(v),3.34),.31);
		float fold=p.y+.019*p.x*p.x;
		float wrinkle=min(abs(fold-51.),abs(fold-24.));
		float crease=(1.-smoothstep(.08,.89,wrinkle))+.66*(1.-smoothstep(.05,.64,abs(wrinkle-2.46)));
		crease*=dorsal*(1.-smoothstep(3.,10.,abs(p.x)));
		pigment*=vec3(1.)-vec3(.134,.175,.168)*crease;
		float edge=1.-smoothstep(-.86,-.70,v-.05*u*u);
		float halfmoon=smoothstep(.49,.61,v+.31*u*u);
		polish=dorsal*(1.-smoothstep(.90,1.02,bed));
		vec3 plate=vec3(.872,.642,.565)+vec3(.048,.169,.151)*(edge+.31*halfmoon);
		plate+=.022*cos(u*3.14)+.006*sin(u*49.);
		pigment=mix(pigment,plate,polish);
		float rim=(1.-smoothstep(.03,.138,abs(bed-1.07)))*dorsal;
		pigment*=1.-.174*rim;
		finish=mix(.647,.329,polish);
		height+=2.5*polish-.56*rim-.47*crease;
		normal_power=mix(.000115,.000048,polish);
	}
	if(silk) finish=.52;
	if(type==13.){
		vec2 f=(vec2(UV.x+UV.y,UV.x-UV.y))*36.36;
		vec2 dist=abs(fract(f+.5)-.5);
		vec2 aa=clamp(fwidth(f)*.48,vec2(.01),vec2(.5));
		vec2 mesh=vec2(1.)-smoothstep(.055-aa,.055+aa,dist);
		float embroidery=max(mesh.x,mesh.y);
		pigment*=1.-.63*embroidery;
		height+=.48*embroidery;
		finish=.55;
	}
	if(type==10.){
		height+=.2*sin(UV.x*2000.);
	}
	if(type==11.){
		vec2 print_uv=(UV-vec2(.244,-1.826))/vec2(-.107,.045)+.5;
		if(all(greaterThan(print_uv,vec2(0.))) && all(lessThan(print_uv,vec2(1.)))){
			float ink=texture(emblem,print_uv).r;
			pigment=mix(pigment,vec3(.63,.69,.33),.93*ink);
		}
	}
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
	float det=dot(a,dx);
	vec3 slope=(dFdx(height)*a+dFdy(height)*b)*sign(det)/max(abs(det),1.e-9);
	NORMAL=normalize(NORMAL-normal_power*slope);
	float contact=clamp(UV2.y,.13,1.);
	pigment*=1.+tone*(skin?.085:.158)+.045*(texture_sample.g-.5);
	pigment*=mix(skin?.42:.33,1.,contact);
	ALBEDO=pigment*(metal?.81:.564);
	EMISSION=pigment*(metal?.135:(skin?.398:.328));
	SPECULAR=skin?.185:(hide?.42:.29);
	fuzz=wool?.17:(denim?.064:(skin?.0:.033));
	gloss=metal?.40:(hide?.145:(silk?.058:(skin?mix(.022,.078,polish):.018)));
	reflectance=metal?pigment:vec3(.92);
	METALLIC=metal?.64:0.;
	ROUGHNESS=clamp(finish+.155*(yarn.b-.5)+.076*(texture_sample.g-.5),.17,.98);
}


// The wardrobe has a warm fill at camera level. Roll it off before adding
// reflected colour, so the white cotton keeps its fold detail under the lamp.
void light(){
	float nl=dot(NORMAL,LIGHT);
	float nv=clamp(dot(NORMAL,VIEW),0.,1.);
	float nh=clamp(dot(NORMAL,normalize(LIGHT+VIEW)),0.,1.);
	float diffuse=max(0.,(nl+.105)/1.105);
	if(fuzz==0.) diffuse=max(0.,(nl+.395)/1.395);
	vec3 radiance=min(LIGHT_COLOR*.31831,vec3(.78))*ATTENUATION;
	DIFFUSE_LIGHT+=radiance*diffuse;
	float rim=pow(1.-nv,3.)*fuzz;
	float shine=pow(nh,mix(98.,7.,ROUGHNESS))*gloss;
	SPECULAR_LIGHT+=(shine*reflectance+rim)*radiance*max(nl,0.);
}
