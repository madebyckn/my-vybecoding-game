// Shared display-space finish. No time-based noise or extra screen reads here.
uniform float art_gain;
uniform float poster;
uniform float levels;
uniform float pixels;
uniform float block_size;
uniform float retro;
uniform float dither;
uniform int matrix_size;
uniform float grain;
uniform float contrast;
uniform float saturation;
uniform float warmth;

float rank2(vec2 p) {
	vec2 b = mod(floor(p), 2.0);
	return 2.0 * abs(b.x - b.y) + b.y;
}

float paper_order(vec2 p) {
	float rank = 4.0 * rank2(p) + rank2(p * 0.5);
	if (matrix_size == 8) {
		return (4.0 * rank + rank2(p * 0.25) + 0.5) / 64.0 - 0.5;
	}
	return (rank + 0.5) / 16.0 - 0.5;
}

// The sample lattice stays anchored to display pixels even as the camera moves.
vec2 block_offset(vec2 position, vec2 texel) {
	float cell = max(1.0, block_size / (1080.0 * texel.y));
	return (floor(position / cell) * cell + 0.5 * cell - position) * texel;
}

vec3 illustrate(vec3 src, vec2 position) {
	vec3 weights = vec3(0.2126, 0.7152, 0.0722);
	float luma = dot(src, weights);
	float dark = 1.0 - smoothstep(0.06, 0.58, luma);
	float room = smoothstep(0.0, 0.09, luma) * (1.0 - smoothstep(0.84, 1.0, luma));
	vec3 c = mix(vec3(luma), src, saturation * (1.0 + 0.085 * retro));
	c += (contrast - 1.0) * (luma - 0.39) * room;
	c += room * (warmth * vec3(0.085, 0.01, -0.092) +
		retro * mix(vec3(0.064, 0.019, -0.038), vec3(-0.023, 0.004, 0.075), dark));
	float steps = max(2.0, levels - 1.0);
	float pattern = paper_order(position) * dither * (0.39 + 1.6 * dark);
	// Continuous threshold noise also works with posterization switched off.
	vec3 bands = floor(c * steps + 0.5 + pattern) / steps;
	c = mix(c, bands, poster * (0.76 + 0.24 * dark));
	float fleck = fract(52.982 * fract(dot(floor(position), vec2(0.06711056, 0.00583715)))) - 0.5;
	c += room * (pattern * 0.045 + fleck * grain * (0.18 + 0.22 * dark));
	return mix(src, clamp(c, vec3(0.0), vec3(1.0)), art_gain);
}
