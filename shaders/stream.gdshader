shader_type spatial;
render_mode cull_disabled;
void fragment(){
	float ripple = sin(UV.y*41.-TIME*21.+sin(UV.x*25.));
	ALBEDO = vec3(.41,.62,.71)+ripple*.085;
	ROUGHNESS = .14;
	ALPHA = .62+.15*ripple;
}
