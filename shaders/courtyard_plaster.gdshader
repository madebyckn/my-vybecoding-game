shader_type spatial;
uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz;
	vec2 wall = vec2(p.x+p.z,p.y);
	float mottling = texture(plaster,wall*.32).r;
	float run = texture(plaster,wall*vec2(.89,.056)).r;
	float damp = (1.-smoothstep(-9.,4.,p.y))*.48 + .4*(1.-smoothstep(.11,.45,run));
	vec3 base = mix(vec3(.51,.42,.32), vec3(.068,.121,.08), clamp(damp + .2*sin(p.y*1.85),0.,1.));
	ALBEDO = base*(.37+mottling);
	ROUGHNESS = .83 - damp*.34;
}
