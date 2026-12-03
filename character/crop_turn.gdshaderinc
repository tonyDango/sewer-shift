// Orthographic samples contain only the cropped hair and the short fade.
uniform sampler2D clipper : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
vec4 barber_crop(vec3 p) {
    float height=(410.-700.*p.y-128.)/256.;
    float side_x=clamp((1011.-713.*p.z-896.)/256.,.006,.994);
    float back_x=clamp((1602.+710.*p.x-1472.)/256.,.006,.994);
    vec4 side=texture(clipper,vec2(.5*side_x,clamp(height,.006,.994)));
    vec4 back=texture(clipper,vec2(.5+.5*back_x,clamp(height,.006,.994)));
    float bearing=abs(atan(p.x,p.z+.018));
    vec4 sample_tint=mix(side,back,smoothstep(1.89,2.74,bearing));
    sample_tint.a*=smoothstep(.87,1.32,bearing)*(1.-smoothstep(.978,1.0,height));
    return sample_tint;
}
