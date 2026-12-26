shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
void fragment(){
	float cone=pow(max(0.,sin(UV.x*3.14159)),2.)*sin(UV.y*3.14159);
	float rays=.6+.18*sin(UV.x*47.)+.14*cos(UV.x*73.);
	ALBEDO=mix(vec3(.25,.48,.83),vec3(.84,.41,.71),UV.x);
	ALPHA=.122*rays*cone;
}
