shader_type spatial;
// Object-space patina stays fixed to the surface through inspection turns.
uniform vec4 pigment : source_color;
uniform float metal;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D mottling : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 face;

void vertex() {
	local = VERTEX;
	face = NORMAL;
}

float sample3(sampler2D image, vec3 p, vec3 w) {
	return dot(w,vec3(texture(image,p.yz).r,texture(image,p.xz).r,texture(image,p.xy).r));
}

void fragment() {
	vec3 w=pow(abs(face),vec3(5.));
	w/=max(dot(w,vec3(1.)),.001);
	float wear=sample3(mottling,local*1.42,w);
	float fibre=sample3(grain,local*vec3(1.2,2.,1.7),w);
	float cut=sample3(grain,local*vec3(.78,17.,2.7),w);
	float glint=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
	float scratch=smoothstep(.68,.86,cut)*smoothstep(.45,.7,wear);
	vec3 base=pigment.rgb*(.48+.54*fibre+.39*wear);
	base=mix(base,vec3(.055,.114,.09),metal*.65*(1.-smoothstep(.12,.43,wear)));
	ALBEDO=base+vec3(.13,.094,.061)*(scratch+glint*.69);
	METALLIC=metal;
	ROUGHNESS=clamp(.86-metal*.64+.25*(.5-wear)-scratch*.24,.23,.91);
	SPECULAR=.39;
}
