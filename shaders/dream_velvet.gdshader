shader_type spatial;
render_mode cull_disabled;
uniform float clock;
uniform sampler2D nap:source_color,repeat_enable;
void vertex(){
	float fold = sin(UV.x*39.0+UV.y*1.2);
	VERTEX.z+=.17*fold+.16*UV.y*sin(clock*.78+NODE_POSITION_WORLD.z+UV.y*4.);
	VERTEX.y+=UV.y*(.13*fold+.37*sin(4.*UV.x));
	NORMAL=normalize(vec3(-1.9*cos(UV.x*39.+UV.y*1.2),0.,1.));
}
void fragment(){
	vec3 tex=texture(nap,UV*vec2(1.,3.)).rgb;
	ALBEDO=vec3(.31,.012,.048)*(.38+tex.r);
	if(abs(UV.y-.94)<.006 || abs(UV.y-.96)<.003) ALBEDO=vec3(.56,.32,.09);
	ROUGHNESS=.84;
}
