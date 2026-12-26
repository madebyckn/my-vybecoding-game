shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// COLOR_0 is linear in glTF. Compatibility shades in display space.
uniform float finish;
uniform bool velvet;
uniform sampler2D weave : hint_normal, filter_linear_mipmap;
uniform sampler2D grain : hint_default_white, filter_linear_mipmap;

void fragment() {
	vec3 pigment = max(COLOR.rgb, vec3(0.0));
	if (OUTPUT_IS_SRGB) {
		pigment = mix(12.92 * pigment, 1.055 * pow(pigment, vec3(1.0 / 2.4)) - 0.055,
			step(vec3(0.0031308), pigment));
		// Reserve headroom for overlapping apartment lights in LDR.
		pigment *= 0.73;
	}
	ALBEDO = pigment;
	ROUGHNESS = finish;
	if (velvet) {
		NORMAL_MAP = texture(weave, UV).rgb;
		ROUGHNESS *= texture(grain, UV).g;
	}
}
