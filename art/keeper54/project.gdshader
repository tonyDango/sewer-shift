shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D ref : source_color, filter_linear, repeat_disable;
uniform sampler2D oblique : source_color, filter_linear, repeat_disable;
uniform sampler2D base : source_color, filter_linear, repeat_disable;
varying vec3 rest;
void vertex(){
	rest=VERTEX;
	POSITION=vec4(UV.x*2.-1.,UV.y*2.-1.,.5,1.);
}
float band(float a,float b,float w,float x){
	return smoothstep(a-w,a,x)*(1.-smoothstep(b,b+w,x));
}
float oval(vec2 p, vec2 center, vec2 radii){
	return 1.-smoothstep(.76,1.,length((p-center)/radii));
}
float rim(vec2 pixel,vec2 anchor,vec2 half_size,float tilt){
	vec2 q=pixel-anchor;
	q.y+=q.x*tilt;
	q.x/=1.-q.y*.0035;
	float norm=pow(dot(pow(abs(q/half_size),vec2(2.65)),vec2(1.)),1./2.65);
	return band(.90,1.11,.096,norm);
}
// The frame is a separate model. The inherited material supplies colour below
// its rims, hinges and nose pads instead of projecting the acetate twice.
float frame(vec2 p){
	float left=rim(p,vec2(212.5,176.6),vec2(32.8,27.5),.026);
	float right=rim(p,vec2(304.2,172.3),vec2(34.8,28.2),.056);
	float f=max(left,right);
	f=max(f,band(239.,275.,3.,p.x)*band(156.,161.,3.,p.y));
	f=max(f,oval(p,vec2(244.,175.),vec2(6.2,11.)));
	f=max(f,oval(p,vec2(274.,173.),vec2(6.1,10.)));
	f=max(f,band(155.,184.,5.,p.x)*band(153.,162.,4.,p.y+.32*(p.x-175.)));
	f=max(f,band(334.,373.,3.,p.x)*band(145.,154.,4.,p.y-.32*(p.x-339.)));
	return f;
}
vec3 sample_sheet(vec2 px){
	return texture(ref,(px+.5)/vec2(1536.,1024.)).rgb;
}
float inside(vec3 c){
	float hair=1.-smoothstep(.32,.69,c.r);
	return max(hair,smoothstep(.04,.117,c.r-c.b));
}
void fragment(){
	vec3 old=texture(base,UV).rgb;
	float theta=abs(UV.x-.5)*360.;
	float y=312.-rest.y*750.;
	float x=261.+rest.x*750.;
	float z=774.-rest.z*750.;
	vec2 fp=vec2(x,y);
	vec3 front=sample_sheet(fp);
	// In the crown the cameras see different hair directions. Select by
	// azimuth so a single static UV map carries the cut from part to nape.
	float hair=1.-smoothstep(111.,138.,y);
	float frontal=1.-smoothstep(mix(38.,29.,hair),mix(64.,57.,hair),theta);
	float central=band(191.,333.,10.,x)*band(133.,280.,17.,y);
	float crop=band(10.,334.,8.,y);
	float use_front=max(frontal,central*(1.-smoothstep(40.,61.,theta)));
	float aperture=max(oval(fp,vec2(217.,171.),vec2(23.,9.)),oval(fp,vec2(304.,167.),vec2(23.,9.)));
	float blocked=frame(fp)*(1.-aperture);
	front=mix(front,old,blocked);
	float side=band(59.,118.,27.,theta);
	vec2 profile=vec2(z,y);
	vec3 cheek=sample_sheet(profile);
	float temple=band(156.,163.,6.,y-.061*(z-736.));
	float ear=oval(profile,vec2(823.,207.),vec2(42.,51.));
	float edge=smoothstep(687.,734.,z);
	// Use the oblique plate for skin below the temple; the eyes, nose and
	// smile stay entirely in the frontal domain.
	vec2 px=vec2((z-747.)*1.254+216.,y*1.271+2.);
	vec3 bridge=texture(oblique,(px+vec2(512.,0.))/vec2(1536.,1024.)).rgb;
	float secondary=band(182.,270.,16.,y)*band(716.,770.,16.,z)*inside(bridge);
	cheek=mix(cheek,bridge,secondary*.52);
	float edge_weight=mix(1.,edge,smoothstep(99.,146.,y));
	vec2 temple_px=px+vec2(17.-14.*smoothstep(139.,182.,y),0.);
	vec3 root=texture(oblique,(temple_px+vec2(512.,0.))/vec2(1536.,1024.)).rgb;
	float sideburn=band(714.,784.,29.,z)*band(98.,191.,23.,y);
	float hair_weight=(1.-smoothstep(.31,.65,root.r))*sideburn*smoothstep(35.,52.,theta);
	float strand_mask=band(52.,80.,10.,theta)*band(104.,159.,29.,y);
	float apply_side=side*inside(cheek)*edge_weight*(1.-ear)*(1.-temple);
	vec2 back_uv=vec2(1285.-rest.x*750.,y);
	vec3 back=sample_sheet(back_uv);
	float rear=smoothstep(116.,153.,theta)*inside(back);
	// Preserve the back neckline at the lower edge of the rear projection.
	vec3 nape=sample_sheet(vec2(1285.-rest.x*696.,min(344.,y)));
	float below_fade=smoothstep(294.,334.,y)*(1.-smoothstep(340.,366.,y));
	back=mix(back,nape,below_fade*inside(nape));
	rear=max(rear,below_fade*inside(nape)*smoothstep(112.,153.,theta));
	vec3 out_color=mix(old,cheek,apply_side*crop*.96);
	out_color=mix(out_color,back,rear*max(crop,below_fade));
	out_color=mix(out_color,front,use_front*crop*max(inside(front),central));
	out_color=mix(out_color,root,max(hair_weight*.98,strand_mask*sideburn*inside(root)*.76));
	// Smooth the underside of the jaw into the neck where the front photo
	// sees the same shadow at a different slope to the side shot.
	float neck_x = 264.+(x-264.)*mix(.93,.806,smoothstep(326.,384.,y));
	vec3 neck=sample_sheet(vec2(neck_x, min(y,385.-.0052*(x-261.)*(x-261.))));
	float throat=smoothstep(296.,340.,y)*(1.-smoothstep(44.,99.,theta));
	// Sample inside the neck, avoiding the white shirt's curved edge.
	// The lower, shorter neck exposes a little more of this transition.
	vec2 lateral=vec2(clamp(772.+.62*(z-770.),730.,846.),clamp(320.+(y-320.)*.53,311.,343.));
	vec3 neck_side=sample_sheet(lateral);
	out_color=mix(out_color,neck_side,smoothstep(318.,368.,y)*band(78.,119.,34.,theta)*inside(neck_side)*.9);
	neck=mix(neck,neck_side,inside(neck_side)*smoothstep(354.,391.,y)*.85);
	out_color=mix(out_color,neck,throat*inside(neck));
	// Register the sides by angle so the contour of the old jaw and
	// collar cannot be projected onto the exposed side of the neck.
	vec2 low_uv=vec2(741.+73.*smoothstep(32.,155.,theta),clamp(302.+(y-302.)*.66,302.,345.));
	vec3 low=sample_sheet(low_uv);
	// Use the full nape projection beyond the mastoids. Extending a
	// single side texel over the back creates horizontal streaks.
	vec2 rear_neck=vec2(1285.-rest.x*632.,min(343.,301.+(y-301.)*.55));
	low=mix(low,sample_sheet(rear_neck),smoothstep(108.,148.,theta));
	out_color=mix(out_color,low,smoothstep(299.,331.,y)*smoothstep(39.,61.,theta));
	// Give finer forelocks precedence over the much darker roots beneath.
	float fringe=band(55.,114.,19.,y)*(1.-smoothstep(27.,51.,theta));
	out_color=mix(out_color,front,fringe*inside(front)*.78);
	// Use only the registered axes on the crown. No older atlas in the
	// transition: its parting would be visible as a second, moving streak.
	float top=1.-smoothstep(100.,138.,y);
	float across=smoothstep(33.,57.,theta);
	float around=smoothstep(122.,145.,theta);
	vec3 forelock=sample_sheet(vec2(x, y+.55*band(84.,107.,27.,y)));
	vec3 side_lock=sample_sheet(vec2(z+3.*(1.-smoothstep(697.,753.,z)),y+1.5));
	// Keep a continuous band of short hairs between fringe and sideburn.
	vec2 fade_px=vec2(742.+(z-695.)*.57,clamp(y-5.,73.,141.));
	vec3 fade=sample_sheet(fade_px);
	float fade_mix=band(51.,65.,13.,theta)*band(87.,109.,21.,y)*.52;
	side_lock=mix(side_lock,fade,fade_mix);
	forelock=mix(forelock,fade,fade_mix);
	vec3 cap=mix(forelock,side_lock,across);
	cap=mix(cap,back,around);
	out_color=mix(out_color,cap,top*inside(cap));
	// Preserve the contrast in small highlight bands across the hair.
	float dark=1.-smoothstep(.029,.116,out_color.r);
	out_color*=1.+dark*(.34*top+.09*band(70.,155.,29.,y)+.17*band(19.,49.,30.,y));
	// Match the warm forehead and neck with the neutral illumination of the sheet.
	float cheeks=band(151.,276.,29.,y)*band(20.,67.,17.,theta);
	out_color*=mix(vec3(.995,.999,1.052),vec3(1.),dark);
	out_color*=1.+.027*cheeks*(1.-dark);
	ALBEDO=clamp(out_color,vec3(0.),vec3(1.));
}
