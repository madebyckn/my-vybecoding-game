shader_type canvas_item;
render_mode unshaded;
uniform float travel;
uniform bool still;
void fragment(){
	vec2 p=UV-.5;
	float r=length(p*vec2(1.45,1.));
	float w=still?0.:sin(atan(p.y,p.x)*12.+r*9.)*.045*sin(travel*3.14159);
	float fade=still?travel:smoothstep(-.32,.21,travel*1.58-r-.3+w);
	vec2 coord=UV+p*travel*(still?0.:.032);
	vec4 old=texture(TEXTURE,clamp(coord,vec2(0.),vec2(1.)));
	COLOR=vec4(old.rgb+vec3(.1,.03,.13)*sin(fade*3.14159),1.-fade);
}
