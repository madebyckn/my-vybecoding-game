shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap;
uniform int mode;
uniform float breath;
uniform float study_light = 1.;
uniform float salon_light = 1.;
uniform vec4 tint : source_color;
uniform float strength;
uniform float phase;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float t = TIME + phase;
	float gust = .21+.79*smoothstep(.24,.92,sin(t*.414)+.35*sin(t*.783));
	float wind = sin(t*1.31+p.x*.88+p.y*.57)*gust;
	if (mode < 2) {
		float hem = smoothstep(0.,2.9,3.63-p.y);
		VERTEX.z += breath*.24*sin(t*.81+p.y)*sin(hem*3.14);
		float free = mode == 0 ? .17*abs(p.y-1.91) : .078;
		VERTEX.z += hem*wind*free;
		VERTEX.x += hem*free*.54*sin(t*1.22+p.y);
	} else if (mode == 2) {
		VERTEX.x += smoothstep(-5.,2.5,p.y)*(.09*wind+.014*sin(4.*t+p.x*5.));
	} else if (mode == 3) {
		float tip = clamp((p.y-3.43)*9.,0.,1.);
		VERTEX.x += tip*.016*sin(t*4.9+p.x*14.+p.z);
		VERTEX.y += tip*.012*sin(t*9.1+p.x*4.);
	} else if (mode == 4) {
		float k = smoothstep(0.,.15, (p.y < 2.87 ? 2.79 : 3.015)-p.y);
		VERTEX.x += k*.021*sin(t*2.49+p.x*2.1+p.z);
		VERTEX.z += k*.013*sin(t*2.21+p.z);
	} else {
		VERTEX.x += .41*max(VERTEX.y,0.)*sin(t*5.+p.z);
	}
}
void fragment() {
	ALBEDO = mode == 0 ? texture(cloth,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xy).rgb : tint.rgb;
	ROUGHNESS = mode == 4 ? .14 : .69;
	// Both chandeliers share one imported batch, split at the party wall.
	float brightness = mode == 3 ? ((INV_VIEW_MATRIX*vec4(VERTEX,1.)).x < 0. ? study_light : salon_light) : 1.;
	ALBEDO *= mix(.3,1.,brightness);
	EMISSION = tint.rgb*brightness*strength*(.93+.07*sin(TIME*7.+phase+VERTEX.x));
}
