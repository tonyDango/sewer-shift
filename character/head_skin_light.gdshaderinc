// Diffuse wrap represents soft tissue in the pump station's mixed light.
void light() {
	float facing = dot(normalize(NORMAL),LIGHT);
	float wrap = max(0.0,(facing + 0.26)/1.26);
	float luminance = dot(LIGHT_COLOR,vec3(0.2126,0.7152,0.0722));
	vec3 lamp = mix(vec3(luminance), LIGHT_COLOR, 0.64);
	DIFFUSE_LIGHT += lamp * ATTENUATION * wrap * 0.17;
	vec3 h = normalize(LIGHT+VIEW);
	float shine = pow(max(dot(NORMAL,h),0.0),40.0);
	SPECULAR_LIGHT += lamp * ATTENUATION * shine * 0.0018;
}
