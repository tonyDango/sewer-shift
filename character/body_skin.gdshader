shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform sampler2D skin_detail : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 dermis : source_color = vec4(.7,.51,.42,1.);
uniform bool finger=false;
uniform bool palm=false;
uniform bool articulate=false;
uniform mat4 elbow_correction=mat4(1.0);
uniform bool nape=false;
#include "res://character/crop_turn.gdshaderinc"
#include "res://character/keeper_dermis.gdshaderinc"
uniform mat4 head_turn=mat4(1.);
uniform vec4 portrait_socket;
uniform vec4 wrist_spin=vec4(0.,0.,0.,1.);
uniform vec3 wrist_slide=vec3(0.);
varying vec3 local_point;
varying vec3 local_normal;
varying vec3 world_n;
void vertex(){
	local_point=VERTEX;
	local_normal=NORMAL;
	// Both animated parts share the same radial shading frame across the wrist.
	if(palm || articulate){
		float joint_y=local_point.y+(articulate?.34:0.);
		float patch=palm?smoothstep(-.044,-.014,joint_y):1.-smoothstep(.008,.036,joint_y);
		vec3 radial=vec3(local_point.x,.0015,local_point.z-.001);
		NORMAL=normalize(mix(NORMAL,normalize(radial),patch));
	}
	if(articulate){
		float shoulder_weight=smoothstep(-.061,.083,local_point.y);
		VERTEX=mix(VERTEX,(elbow_correction*vec4(VERTEX,1.)).xyz,shoulder_weight);
		NORMAL=normalize(mix(NORMAL,mat3(elbow_correction)*NORMAL,shoulder_weight));
		float w=1.-smoothstep(-.333,-.188,VERTEX.y);
		float angle=acos(clamp(wrist_spin.w,-1.,1.))*w;
		vec3 axis=wrist_spin.xyz/max(length(wrist_spin.xyz),.00001);
		vec4 q=vec4(axis*sin(angle),cos(angle));
		vec3 relative=VERTEX-vec3(0.,-.34,0.);
		VERTEX+=2.*cross(q.xyz,cross(q.xyz,relative)+q.w*relative)+w*wrist_slide;
		NORMAL=normalize(NORMAL+2.*cross(q.xyz,cross(q.xyz,NORMAL)+q.w*NORMAL));
	}
	if(nape){
		float w=smoothstep(2.083,portrait_socket.y+.032*portrait_socket.w,local_point.y);
		VERTEX=mix(VERTEX,(head_turn*vec4(VERTEX,1.)).xyz,w);
		NORMAL=normalize(mix(NORMAL,mat3(head_turn)*NORMAL,w));
	}
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
vec3 dermal_grain(vec2 uv) {
	return texture(skin_detail, vec2(uv.x,.035+.63*abs(fract(uv.y*1.58)-.5))).rgb;
}
void fragment(){
	vec3 n=normalize(world_n);
	vec3 local=local_point-vec3(0.,palm?.34:0.,0.);
	vec2 uv=vec2(local.x*3.8+local.z*2.27,local.y*4.91);
	vec3 grain_value=texture(grain,uv).rgb-.5;
	float key=dot(n,normalize(vec3(-.41,.67,.52)));
	float bounce=dot(n,normalize(vec3(.6,-.1,-.4)));
	float below_chin=smoothstep(2.082,2.158,local.y);
	float throat=smoothstep(2.03,2.09,local.y)*(1.0-smoothstep(2.105,2.156,local.y));
	float tendon=sin(local.x*47.+local.z*11.)*.016*throat;
	vec3 tint=dermis.rgb*(1.0+.105*key+.022*bounce+.017*n.y);
	tint*=1.0-.21*below_chin+tendon;
	tint+=vec3(.018,.003,-.002)*grain_value.g;
	tint*=1.0+.09*grain_value.r+.048*grain_value.b;
	float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.6);
	if(finger){
		float knuckle=exp(-pow((UV.y-.275)/.07,2.))+0.7*exp(-pow((UV.y-.575)/.055,2.));
		float crease=exp(-pow((UV.y-.301)/.015,2.))+.7*exp(-pow((UV.y-.604)/.013,2.));
		tint*=vec3(1.+knuckle*.046,1.-knuckle*.022,1.-knuckle*.028)*(1.-crease*.10);
	}
	if(!nape){
		vec3 weights=pow(abs(normalize(local_normal)),vec3(3.));
		weights/=max(dot(weights,vec3(1.)),.0001);
		vec3 detail=dermal_grain(local.zy*6.9)*weights.x
			+dermal_grain(local.xz*6.9)*weights.y
			+dermal_grain(local.xy*6.9)*weights.z-.50;
		float elbow=(articulate?1.:0.)*exp(-pow((local.y+.004)/.064,2.))*smoothstep(.25,.78,-local_normal.z);
		float hand=finger?1.:0.;
		tint*=1.+.18*detail.r+.070*detail.b;
		tint+=vec3(.054,.008,-.018)*detail.g+vec3(.012,-.009,-.010)*elbow;
		tint+=hand*vec3(.004,.001,.001);
	}
	ALBEDO=tint+vec3(.020,.012,.008)*rim;
	if(nape){
		// Rest positions are in torso space. At the moving jaw and nape the
		// two meshes must evaluate exactly the head's photographic pigment.
		vec3 head_local=(local-portrait_socket.xyz)/portrait_socket.w;
		float blend=smoothstep(-.073,-.005,head_local.y);
		vec3 dermal=keeper_dermis(head_local);
		vec4 short_hair=barber_crop(head_local);
		vec3 matched=mix(dermal,short_hair.rgb,short_hair.a*.96);
		ALBEDO=mix(ALBEDO,matched,blend);
	}
	float shade = articulate ? 1.-.26*smoothstep(-.031,.076,local.y) : 1.;
	ALBEDO *= shade;
	EMISSION = ALBEDO*.455;
	ALBEDO *= .535;
	SPECULAR = .205;
	ROUGHNESS = .69;
}
