shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec2 p=UV;
	float staff=step(fract(p.y*48.),.14)*step(.18,fract(p.y*8.));
	float row=floor(p.y*8.);
	vec2 note=vec2(fract(p.x*11.)-.5,fract(p.y*8.)-.53-.21*sin(row*3.+floor(p.x*11.)));
	float ink=max(staff,1.-smoothstep(.095,.13,length(note*vec2(.5,1.))));
	ALBEDO=vec3(.85,.66,.42)*(1.-.86*ink);
	if(p.y<.032*sin(103.*p.x))discard;
}
