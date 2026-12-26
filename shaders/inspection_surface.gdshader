shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/storybook.gdshaderinc"

void fragment() {
	// The built-in sampled color retains the parent inspection fade.
	vec4 original = COLOR;
	vec3 pigment = original.rgb;
	if (art_gain > 0.0) {
		if (pixels > 0.0) {
			vec2 shift = block_offset(FRAGCOORD.xy, SCREEN_PIXEL_SIZE) / SCREEN_PIXEL_SIZE;
			vec2 displaced = UV + dFdx(UV) * shift.x + dFdy(UV) * shift.y;
			vec4 nearby = texture(TEXTURE, displaced);
			pigment = mix(pigment, nearby.rgb, pixels * nearby.a);
		}
		pigment = illustrate(pigment, FRAGCOORD.xy);
	}
	COLOR = vec4(pigment, original.a);
}
