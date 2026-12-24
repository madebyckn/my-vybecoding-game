shader_type spatial;
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform float uncertainty;
void fragment(){
	vec3 p = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float age = texture(patina, vec2(p.z+p.x,p.y)*vec2(1.4,.67)).r;
	float streak = sin((p.x+p.z)*143.+age*3.)*.5+.5;
	float veil = smoothstep(.419,.58,age)+.08*streak;
	ALBEDO = mix(vec3(.057,.086,.097), vec3(.23,.263,.285),veil);
	METALLIC = .79;
	ROUGHNESS = .39+veil*.38;
	NORMAL = normalize(NORMAL + vec3(.135*sin(p.y*8.+TIME*.31),.077*cos((p.x+p.z)*17.),0.)*uncertainty);
	SPECULAR = .7;
}
