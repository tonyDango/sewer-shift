shader_type spatial;
render_mode cull_back;
varying vec3 local;
void vertex(){
	local=VERTEX;
	float pulse=sin(TIME*3.0+VERTEX.x*3.7+VERTEX.z*4.0);
	VERTEX.y+=.047*pulse*max(0.0,VERTEX.y);
}
void fragment(){
	float marble=.5+.5*sin(local.x*10.0+sin(local.z*8.0+TIME*.7)*2.0+local.y*6.0);
	float edge=pow(1.0-max(0.0,dot(normalize(NORMAL),normalize(VIEW))),2.0);
	ALBEDO=mix(vec3(.026,.24,.028),vec3(.32,.88,.053),marble*.54+edge*.36);
	EMISSION=vec3(.08,.39,.012)*(.36+marble*.44);
	ROUGHNESS=.16; SPECULAR=.94; METALLIC=.07;
}
