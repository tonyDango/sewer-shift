shader_type spatial;

uniform sampler2D color_scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_scan : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tile_metres = 2.2;
uniform float depth = 0.72;
uniform float saturation = 0.85;
uniform float metalness = 0.0;
uniform bool arch_coords = false;
uniform bool traffic_floor = false;
uniform bool conduit = false;
uniform bool painted = false;
varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 v) {
	vec3 p = fract(vec3(v.xyx) * 0.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float field(vec2 v) {
	vec2 i=floor(v), f=fract(v);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 w=world_pos;
	vec3 axis=abs(normalize(world_normal));
	vec2 across = axis.x>axis.z ? vec2(w.z,-w.y) : vec2(w.x,-w.y);
	vec2 metres = axis.y>max(axis.x,axis.z) ? w.xz : across;
	vec2 uv=(arch_coords ? UV : metres)/tile_metres;
	vec3 scan=texture(color_scan,uv).rgb;
	vec3 grain=texture(relief_scan,uv).rgb*2.0-1.0;
	float scuff=dot(scan,vec3(.27,.56,.17));
	vec3 col=mix(vec3(scuff),scan,saturation)*tint.rgb;
	if(painted){
		float damage=smoothstep(.24,.67,field(metres*1.26)*.67 + max(0.,scan.r-scan.g)*.59 + field(metres*9.7)*.16);
		col=mix(tint.rgb*(.42+.98*scuff),vec3(.153,.061,.026)*(.53+.83*scuff),damage*.36);
	}
	float seepage=smoothstep(.43,.76,field(across*vec2(1.3,.12))*.62+field(across*vec2(5.4,.38))*.38);
	float algae=(1.0-smoothstep(.18,1.6,w.y+.38*field(across*2.0)))*(.42+.58*seepage);
	float wet=clamp(seepage*.44+algae*.46,0.,1.);
	if(traffic_floor){
		float stain=field(w.xz*.31+1.3)*.66+field(w.xz*1.62)*.34;
		float pools=smoothstep(.35,.79,stain);
		float lip=1.0-smoothstep(.0,1.1,min(abs(w.x+6.85)-1.05,abs(w.z+2.8)-1.35));
		wet=clamp(.09+.66*pools+.10*lip,0.,1.);
		// Cast concrete has widely spaced expansion seams, staggered by pour.
		vec2 slab=w.xz/vec2(5.7,3.85);
		slab.x+=.31*floor(slab.y);
		vec2 edge=(.5-abs(fract(slab)-.5))*vec2(5.7,3.85);
		float seam=smoothstep(.008,.034,min(edge.x,edge.y));
		col*=mix(.74,1.,seam)*mix(1.0,.88,wet);
		// Reflections of the overhead work lights break across the wet aggregate.
		if(conduit){
			// Paint and pools share world coordinates so the stripes line up across chunks.
			vec2 channel=abs(mod(w.xz+16.,32.)-16.);
			float d=min(channel.x,channel.y);
			float along=channel.x<channel.y?w.z:w.x;
			float wear=smoothstep(.12,.56,field(w.xz*7.)*.58+scuff*.64+grain.y*.11);
			float stripe=1.-smoothstep(.09,.13,abs(d-1.65));
			float slash=smoothstep(.47,.53,fract((along+d)*1.36));
			float dash=1.-smoothstep(.025,.05,abs(d-1.97));
			col=mix(col,vec3(.95,.46,.078),(.24+.73*wear)*(stripe*slash+dash)*.79);
			float lamp=pow(max(0.,cos(w.x*.51+.32*grain.x)),24.)*pow(max(0.,cos(w.z*.39+.34*grain.y)),5.);
			col+=(1.-abs(dot(normalize(NORMAL),normalize(VIEW))))*(.12+lamp)*vec3(.04,.25,.25)*pools;
			col+=vec3(.028,.085,.092)*pow(1.-smoothstep(1.,4.,d),2.);
		}
		float beam=pow(max(0.,cos(w.x*.77+grain.x*1.5+sin(w.z*.47)*.65)),24.);
		float falloff=pow(1.-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),2.2);
		col+=mix(vec3(.060,.104,.098),vec3(.150,.089,.040),field(w.xz*.13))*pools*falloff*(.08+.24*beam);
	}else{
		col*=1.0-seepage*.16;
		col=mix(col,col*vec3(.48,.63,.43),clamp(algae,0.,1.)*.82);
	}
	vec3 n=normalize(NORMAL);
	vec3 a=dFdx(VERTEX), b=dFdy(VERTEX);
	vec2 du=dFdx(uv),dv=dFdy(uv);
	vec3 s=cross(b,n)*du.x+cross(n,a)*dv.x;
	vec3 t=cross(b,n)*du.y+cross(n,a)*dv.y;
	float lens=max(dot(s,s),dot(t,t));
	float gain=depth*(1.0-wet*.60)*inversesqrt(max(lens,.0000000001));
	NORMAL=normalize(n+gain*(s*grain.x-t*grain.y));
	ALBEDO=col;
	ROUGHNESS=mix(.93,.38,wet);
	METALLIC=metalness;
	SPECULAR=traffic_floor ? .28 : .26;
}