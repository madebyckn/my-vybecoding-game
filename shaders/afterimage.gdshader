shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	vec2 p=UV-.5;
	p.x+=.23*p.y;
	float body=length(p*vec2(2.56,2.25));
	float arm=length(vec2((abs(p.x)-.285)*10.,p.y*3.2));
	ALBEDO=vec3(.004,.001,.007);
	ALPHA=.86*(1.-smoothstep(.55,1.,min(body,arm)));
}
