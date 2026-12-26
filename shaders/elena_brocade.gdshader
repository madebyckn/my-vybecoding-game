shader_type spatial;
render_mode cull_disabled;
// Woven damask. UVs belong to the pattern pieces and follow the seated folds.
void fragment(){
	float v=UV.y;
	float az=UV.x*6.2831853;
	float panel=cos(az*12.);
	float seam=1.-smoothstep(.012,.042,abs(abs(sin(az))-.46));
	float trim=1.-smoothstep(.004,.014,abs(v-.29-.017*panel));
	float stem=sin(az*12.+.86*sin(v*25.));
	float leaf=sin(az*12.-.86*sin(v*25.));
	float vine=pow(max(0.,1.-abs(stem*leaf)),7.);
	float embroidery=vine*smoothstep(.27,.33,v)*(1.-smoothstep(.84,.97,v));
	vec3 velvet=mix(vec3(.005,.042,.034),vec3(.012,.114,.064),smoothstep(-.5,.3,panel));
	velvet+=embroidery*vec3(.018,.043,.013);
	vec3 thread=vec3(.31,.155,.042);
	ALBEDO=mix(velvet,thread,max(trim*.78,seam*.52))*COLOR.rgb;
	ROUGHNESS=.73-.24*embroidery;
	EMISSION=velvet*.12;
	RIM=.32;
	RIM_TINT=.81;
}
