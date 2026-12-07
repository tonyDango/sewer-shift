shader_type spatial;
uniform bool nether=false;
varying vec3 place;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
void vertex(){place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=place.xz;
	float grain=noise(p*15.)*.17+noise(p*.81)*.15;
	ROUGHNESS=.83;
	if(nether){
		vec2 c=p*.59+vec2(noise(p*.43),noise(p*.47+8.))*.68;
		float d=smoothstep(.014,.14,abs(sin(c.x*1.6+sin(c.y)*2.3)+.48*cos(c.y*2.5)));
		float patch=smoothstep(.39,.71,noise(p*.14));
		float hot=(1.-d)*patch*(.71+.23*sin(TIME*1.5+p.y));
		float block=hash(floor(p*2.));
		ALBEDO=mix(vec3(.14,.064,.076),vec3(.34,.15,.125),grain+block*.30);
		EMISSION=vec3(1.,.175,.015)*hot;
	}else{
		vec2 tile=p*vec2(.74,1.10);
		tile.x+=mod(floor(tile.y),2.)*.5;
		vec2 seam=min(fract(tile),1.-fract(tile));
		float grout=smoothstep(.012,.056,min(seam.x,seam.y));
		float runner=1.-smoothstep(1.45,1.52,abs(mod(p.x+16.,32.)-16.));
		float hem=1.-smoothstep(.016,.045,abs(abs(mod(p.x+16.,32.)-16.)-1.34));
		vec3 slab=mix(vec3(.14,.13,.17),vec3(.45,.40,.40),grain+hash(floor(tile))*.44);
		ALBEDO=mix(vec3(.08,.07,.09),slab,grout);
		ALBEDO=mix(ALBEDO,vec3(.27,.068,.103)*(1.+grain),runner*.8);
		ALBEDO=mix(ALBEDO,vec3(.64,.47,.24),hem*.83);
	}
}
