// A single material transition across the photographed face and cranial vault.
vec3 common_normal(vec3 p) {
	return normalize((p-vec3(0.,.165,-.027))/vec3(.0196,.0388,.0306));
}
vec3 peripheral_skin(vec3 p,float pore) {
	float angle=abs(atan(p.x,p.z+.018));
	float temple=smoothstep(1.05,1.59,angle);
	float edge=mix(.202,.089,smoothstep(1.70,2.66,angle));
	edge-=.023*exp(-pow((angle-1.40)/.16,2.));
	float roots=temple*smoothstep(edge-.028,edge+.023,p.y);
	float underjaw=(1.-smoothstep(.010,.079,p.y))*.063;
	vec3 skin=vec3(.702,.529,.437)*(1.-underjaw+.046*pore);
	return mix(skin,vec3(.118,.105,.099)*(1.+.26*pore),roots*.85);
}
