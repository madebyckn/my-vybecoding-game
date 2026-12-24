shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float t = TIME + VERTEX.x * .37;
	float hem = smoothstep(0., 2.9, 3.63 - VERTEX.y);
	float wind = .043 + .055 * smoothstep(.1, .9, sin(t*.47));
	VERTEX.z += hem * wind * sin(t*1.69+VERTEX.y*1.54);
	VERTEX.x += hem * wind * .45 * cos(t*1.23);
}
void fragment() {
	ALBEDO = vec3(.8,.83,.95);
	ALPHA = .23;
}
