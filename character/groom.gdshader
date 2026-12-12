shader_type spatial;
render_mode cull_disabled;
uniform bool brow = false;
void vertex(){
	// Settle the fine layer into the scalp before its distance cull.
	float distant = smoothstep(7.0,10.6,length((MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz));
	float seat = smoothstep(.07,.8,UV2.y);
	VERTEX -= NORMAL*((brow?.004:.033)*distant+(brow?.005:.0015)*seat);
}
void fragment(){
	float seed = UV2.y;
	float fiber = .5 + .5 * sin(UV.x*24.0 + seed*9.0 + .41*sin(UV.y*5.7));
	float tone = (.56+UV2.x*.62+fiber*.205) * (.77+.27*UV.y);
	vec3 shade = (brow?vec3(.292,.216,.194):vec3(.137,.126,.133))*tone;
	ALBEDO = shade * .76;
	EMISSION = shade * .32;
	SPECULAR = brow?.04:.127;
	ROUGHNESS = .48 + .12*seed;
}
void light(){
	float diffuse = max(0.,dot(NORMAL,LIGHT));
	float gloss = pow(max(0.,dot(NORMAL,normalize(LIGHT+VIEW))),19.);
	vec3 flux = LIGHT_COLOR*.31831*ATTENUATION;
	DIFFUSE_LIGHT += diffuse * flux;
	SPECULAR_LIGHT += gloss*flux*(brow?.012:.031);
}
