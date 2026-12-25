shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform float focus;
uniform float echo_gain;
void fragment(){
	vec2 uv=SCREEN_UV;
	float edge=smoothstep(.2,.68,length(uv-.5));
	vec3 bg=textureLod(screen,uv,3.1+edge*.85+focus*.6).rgb;
	// A tinted double exposure converges as the memory comes into focus.
	vec2 offset=(uv-vec2(.31,.46))*.06*echo_gain;
	vec3 echo=textureLod(screen,clamp(uv-offset,vec2(0.),vec2(1.)),1.).rgb;
	float halo=exp(-16.*abs(length(uv-vec2(.31,.46))-.43*echo_gain));
	bg=mix(bg,echo,.42*echo_gain)+tint.rgb*halo*.18*echo_gain;

	COLOR=vec4(bg,1.);
}
