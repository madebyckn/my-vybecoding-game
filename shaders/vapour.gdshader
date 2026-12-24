shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p = UV-.5;
	float h = 1.-UV.y;
	float t = TIME*1.73+MODEL_MATRIX[3].x;
	p.x += h*.15*sin(h*6.-t)+.048*cos(t*1.7-13.*h);
	float v = exp(-p.x*p.x/(.009+.027*h))*smoothstep(.0,.12,h)*(1.-smoothstep(.13,1.,h));
	ALBEDO = vec3(.88,.9,.95);
	ALPHA = v*(.071+.038*sin(h*19.-t*2.4));
}
