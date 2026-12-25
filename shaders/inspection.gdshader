shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform float focus;
void fragment(){
	vec2 uv=SCREEN_UV;
	float edge=smoothstep(.2,.68,length(uv-.5));
	vec3 bg=textureLod(screen,uv,1.6+edge*1.4+focus).rgb;
	bg*=mix(vec3(1.),tint.rgb,focus*.55);
	COLOR=vec4(bg*(.66-.18*edge)*(1.-.72*smoothstep(.51,.68,uv.x)),1.);
}
