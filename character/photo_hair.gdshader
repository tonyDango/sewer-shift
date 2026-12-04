shader_type spatial;
render_mode cull_disabled, unshaded, depth_prepass_alpha;

// The UV chart is the same one embedded in the editable Blender groom.
uniform sampler2D pigment : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flow : repeat_enable, filter_linear_mipmap_anisotropic;
// The cap hides the groom inside its crown while retaining bangs and nape.
uniform bool under_crown = false;
varying float under_band;
varying vec3 oriented_normal;

void vertex() {
    under_band = VERTEX.y - (.240 + .065*(VERTEX.z+.05));
    oriented_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
    if (under_crown && under_band > 0.0) {discard;}
    vec4 cut=texture(pigment,UV);
    vec3 base=cut.rgb;
    float a=(UV.x-.5)*6.2831853;
    float height=1.-UV.y;
    float turn=.12+.105*cos(a)+.020*sin(3.*a);
    float root_sweep=turn*pow(clamp((height-.37)/.62,0.,1.),1.65);
    vec2 comb=vec2(UV.x-root_sweep+.011*sin(2.*a+height*4.),UV.y);
    vec3 strand=texture(flow,comb).rgb;
    float fine=strand.g-.50;
    float broad=strand.r-.44;
    float threshold=.23+.38*strand.g+.085*sin(291.*a+19.*UV.y);
    float card=smoothstep(.21,.45,COLOR.b);
    float feather=pow(abs(COLOR.g*2.-1.),2.8);
    float coverage=COLOR.a*(1.-card*.64*feather);
    coverage*=mix(cut.a,1.,card);
    float front=(1.-smoothstep(.80,1.45,abs(a)))*(1.-smoothstep(.66,.86,height));
    float binary=step(threshold,coverage);
    float alpha=smoothstep(.05,.81,coverage);
    ALPHA=mix(binary,alpha,front);
    if(ALPHA<.015){discard;}
    vec3 n=normalize(oriented_normal);
    float glint=.5+.5*dot(n,normalize(vec3(-.40,.80,.43)));
    float tips=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),3.2);
    float tufts=smoothstep(.22,.83,COLOR.b);
    float sheen=(.010*glint+.007*tips)*(.28+.72*height)*(.86+fine*.58);
    float drift=sin(53.*a-28.*root_sweep+sin(9.*a+4.*UV.y));
    vec3 dye=base*(.965+.29*fine+.44*broad+tufts*(COLOR.r-.49)*.17+.024*drift);
    ALBEDO=dye+vec3(.93,.97,1.)*sheen;
}
