shader_type spatial;
render_mode cull_disabled;
uniform sampler2D age : repeat_enable, filter_linear_mipmap;
uniform float tarnish;
uniform float growth = 1.;
void fragment(){
	vec3 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float dust=texture(age,vec2(p.x+p.z,p.y)*.85).r;
	if (growth<1. && p.y > 8.2*growth+.24*(dust-.5)) discard;
	float metal=smoothstep(.15,.48,COLOR.r);
	float oxide=smoothstep(.54,.74,dust)*tarnish;
	ALBEDO=mix(COLOR.rgb*(.57+.55*dust),vec3(.034,.11,.094),oxide*metal);
	ROUGHNESS=.42+.46*oxide;
	METALLIC=.53*metal;
	EMISSION=COLOR.rgb*(.105+.28*metal)*(1.-.69*oxide);
}
