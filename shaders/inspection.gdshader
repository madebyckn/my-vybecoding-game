shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform float focus;
uniform float echo_gain;
void fragment(){
	vec2 uv=SCREEN_UV;
	float edge=smoothstep(.2,.68,length(uv-.5));
	vec3 bg=textureLod(screen,uv,1.6+edge*1.4+focus).rgb;
	// A tinted double exposure converges as the memory comes into focus.
	vec2 offset=(uv-vec2(.31,.46))*.06*echo_gain;
	vec3 echo=textureLod(screen,clamp(uv-offset,vec2(0.),vec2(1.)),1.).rgb;
	float halo=exp(-16.*abs(length(uv-vec2(.31,.46))-.43*echo_gain));
	bg=mix(bg,echo,.42*echo_gain)+tint.rgb*halo*.18*echo_gain;
	bg*=mix(vec3(1.),tint.rgb,focus*.55);
	COLOR=vec4(bg*(.66-.18*edge)*(1.-.72*smoothstep(.51,.68,uv.x)),1.);
}
