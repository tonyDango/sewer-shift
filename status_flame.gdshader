shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
varying float phase;
void vertex() {
 phase=MODEL_MATRIX[3].x*2.1+MODEL_MATRIX[3].z;
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
 float h=1.0-UV.y;
 float t=TIME*5.0+phase;
 float x=(UV.x-.5)*2.0+.17*h*sin(t-h*8.0)+.14*h*sin(1.7*t-h*12.0);
 float tips=.12*sin(10.0*x+t)+.065*sin(19.0*x-2.0*t);
 float width=pow(max(0.0,1.0-h+tips),.85)*smoothstep(-.08,.17,h);
 float mask=1.0-smoothstep(width-.11,width+.04,abs(x));
 float core=1.0-smoothstep(.04,.42,abs(x)+h*.58);
 ALBEDO=mix(mix(vec3(1.,.09,.012),vec3(1.,.47,.02),mask),vec3(1.,.92,.39),core);
 ALPHA=mask*smoothstep(.0,.13,h)*(1.0-smoothstep(.88,1.,h))*.91;
}
