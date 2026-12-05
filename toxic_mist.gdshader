shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 uv=UV*2.-1.;
	float edge=length(uv)+.10*sin(uv.x*10.+TIME*3.)*cos(uv.y*8.-TIME);
	float alpha=(1.-smoothstep(.24,1.,edge))*.66;
	ALBEDO=mix(vec3(.12,.47,.018),vec3(.57,.98,.15),smoothstep(-.72,.5,uv.y));
	ALPHA=alpha;
}
