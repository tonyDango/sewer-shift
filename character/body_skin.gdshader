shader_type spatial;
render_mode unshaded;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 dermis : source_color = vec4(.7,.51,.42,1.);
uniform bool finger=false;
uniform bool articulate=false;
uniform vec4 wrist_spin=vec4(0.,0.,0.,1.);
uniform vec3 wrist_slide=vec3(0.);
varying vec3 local_point;
varying vec3 local_normal;
varying vec3 world_n;
void vertex(){
	local_point=VERTEX;
	local_normal=NORMAL;
	if(articulate){
		float w=1.-smoothstep(-.333,-.188,VERTEX.y);
		float angle=acos(clamp(wrist_spin.w,-1.,1.))*w;
		vec3 axis=wrist_spin.xyz/max(length(wrist_spin.xyz),.00001);
		vec4 q=vec4(axis*sin(angle),cos(angle));
		vec3 relative=VERTEX-vec3(0.,-.34,0.);
		VERTEX+=2.*cross(q.xyz,cross(q.xyz,relative)+q.w*relative)+w*wrist_slide;
		NORMAL=normalize(NORMAL+2.*cross(q.xyz,cross(q.xyz,NORMAL)+q.w*NORMAL));
	}
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 n=normalize(world_n);
	vec3 local=local_point;
	vec2 uv=vec2(local.x*3.8+local.z*2.27,local.y*4.91);
	vec3 grain_value=texture(grain,uv).rgb-.5;
	float key=dot(n,normalize(vec3(-.41,.67,.52)));
	float bounce=dot(n,normalize(vec3(.6,-.1,-.4)));
	float below_chin=smoothstep(2.082,2.158,local.y);
	float throat=smoothstep(2.03,2.09,local.y)*(1.0-smoothstep(2.105,2.156,local.y));
	float tendon=sin(local.x*47.+local.z*11.)*.016*throat;
	vec3 tint=dermis.rgb*(1.0+.32*key+.06*bounce+.048*n.y);
	tint*=1.0-.21*below_chin+tendon;
	tint+=vec3(.018,.003,-.002)*grain_value.g;
	tint*=1.0+.09*grain_value.r+.048*grain_value.b;
	float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.6);
	if(finger){
		float knuckle=exp(-pow((UV.y-.275)/.07,2.))+0.7*exp(-pow((UV.y-.575)/.055,2.));
		float crease=exp(-pow((UV.y-.301)/.015,2.))+.7*exp(-pow((UV.y-.604)/.013,2.));
		tint*=vec3(1.+knuckle*.046,1.-knuckle*.022,1.-knuckle*.028)*(1.-crease*.10);
	}
	ALBEDO=tint+vec3(.020,.012,.008)*rim;
}
