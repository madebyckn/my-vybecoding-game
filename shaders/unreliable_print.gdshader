shader_type spatial;
uniform sampler2D original : source_color, filter_linear_mipmap;
uniform float warp;
void fragment(){
	vec2 p=UV-.5;
	float k=warp*warp;
	vec2 q=p;
	q.x+=k*(.084*sin(p.y*11.+p.x*4.)+.029*sin(p.y*23.));
	q.y+=k*(.43*abs(p.x)-.16)+warp*.03*sin(p.x*7.);
	q.x=mix(q.x,abs(q.x)-.18,smoothstep(.48,1.,warp));
	vec3 art=texture(original,clamp(q+.5,vec2(.003),vec2(.997))).rgb;
	ALBEDO=mix(art,art*vec3(1.1,.44,.41),warp);
	ROUGHNESS=.82;
}
