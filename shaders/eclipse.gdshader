shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D mask : repeat_enable;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float clouds=texture(mask,UV*1.2).r+texture(mask,UV*4.).r*.34;
	float light=clamp(1.-r*r,0.,1.);
	vec3 disc=mix(vec3(.55,.132,.052),vec3(2.5,1.42,.68),sqrt(light)*clouds);
	ALBEDO=disc+vec3(.72,.23,.08)*smoothstep(.943,.993,r);
	if(r>1.)discard;
}
