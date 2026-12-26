shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
uniform vec3 shade:source_color;
void fragment(){
	float u=UV.x*2.-1.;
	float vein=pow(1.-abs(sin(19.*UV.y-4.*abs(u))),8.)*.085;
	float ridge=.15*exp(-abs(u)*24.);
	ALBEDO=shade*(.72+.48*UV.y+vein+ridge);
	ROUGHNESS=.56;
	EMISSION=shade*(.21+.28*UV.y);
	ALPHA=.9;
}
