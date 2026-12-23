shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D view_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float frost : hint_range(0.0, 1.0) = 0.0;

float hash(float n) {
	return fract(sin(n * 43.31) * 471.37);
}

void fragment() {
	vec2 uv = UV;
	float x = uv.x * 52.0;
	float seed = hash(floor(x));
	float trail = fract(uv.y * 1.6 - TIME * (0.09 + seed * 0.27) + seed * 9.0);
	float ridge = 1.0 - smoothstep(0.0, 0.065, abs(fract(x) - 0.5 + 0.035 * sin(uv.y * 44.0)));
	float rain = ridge * smoothstep(0.81, 1.0, trail);
	float grain = hash(dot(floor(uv * 143.0), vec2(1.0, 163.0))) - 0.5;
	vec2 offset = vec2(rain * 0.003, -rain * 0.005) + frost * grain * 0.034;
	vec2 pane = uv * vec2(67.0, 49.0);
	float key = hash(dot(floor(pane), vec2(23.0, 173.0)));
	vec2 lens = fract(pane) - vec2(0.25 + key * 0.5, 0.5 + 0.18 * sin(TIME * 0.6 + key * 73.0));
	lens.y *= 0.78;
	float drop = (1.0 - smoothstep(0.045, 0.105, length(lens))) * step(0.61, key);
	offset += lens * drop * 0.048;
	vec3 street = textureLod(view_tex, SCREEN_UV + offset, 0.0).rgb;
	ALBEDO = mix(street, vec3(0.23, 0.33, 0.42), 0.055 + frost * 0.44) + rain * 0.036 + drop * max(0.0, lens.y) * 0.81;
	ALPHA = 0.79;
}
