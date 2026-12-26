shader_type spatial;
uniform vec3 alloy:source_color;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 p=pos;
	float pits=fract(sin(dot(floor(p*96.),vec3(4.52,7.65,2.94)))*3021.2);
	float grain=sin(p.y*8.+sin(p.z*12.))*cos(17.*p.x+sin(3.*p.y+p.z));
	float stain=smoothstep(.38,1.,grain+.23*pits);
	vec3 patina=OUTPUT_IS_SRGB?vec3(.09,.27,.24):vec3(.018,.091,.074);
	ALBEDO=mix(alloy*(.93+.07*pits),patina,.51*stain);
	ROUGHNESS=.31+.36*stain+.053*pits;
	METALLIC=.68-.33*stain;
}
