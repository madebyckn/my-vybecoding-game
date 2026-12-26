shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float loss;
uniform vec3 extra;
uniform float architecture;
uniform float distortion_intensity;
uniform float corridor;
uniform float peripheral;
uniform bool disturbed;
#include "res://shaders/storybook.gdshaderinc"

vec3 perception(vec2 coord, out vec2 sample_uv) {
	vec2 d=coord-.5;
	float edge=smoothstep(.04,.51,dot(d,d));
	float power=distortion_intensity;
	vec2 q=d*(1.-power*edge*(.058+.13*corridor));
	float collapse=smoothstep(.55,1.,power);
	q.y+=collapse*(.074*sin(d.x*6.)*d.y+.029*sin(d.x*11.)*edge);
	q.x+=collapse*.117*d.y*d.x;
	q.y+=power*edge*(.007*sin(d.x*13.+TIME*.34)+peripheral*.019*sin(TIME*2.+d.y*17.));
	q.x+=power*edge*.008*cos(d.y*15.+TIME*.27);
	float wave=sin(TIME*1.12+length(d)*13.);
	q+=d*edge*.066*extra.z*wave;
	q*=1.+architecture*corridor*.31*exp(-dot(d,d)*14.);
	q.x+=architecture*(.17*d.x*d.y+.092*d.x*sin(d.y*8.));
	// Taper displacement into the original image, never sample a clamped border.
	vec2 margin=min(coord,1.-coord);
	vec2 safe=smoothstep(vec2(0.),vec2(.14),margin);
	vec2 uv=coord+(q-d)*safe*.51;
	sample_uv=uv;
	vec2 fringe=d*(power*.002+peripheral*.001+extra.y*.009)*edge*safe;
	vec3 color=texture(screen,uv).rgb;
	color.r=texture(screen,uv+fringe).r;
	color.b=texture(screen,uv-fringe).b;
	color=mix(color,texture(screen,uv+vec2(.009,.0015)*extra.x*safe).rgb,.25*extra.x);
	float luma=dot(color,vec3(.299,.587,.114));
	color=mix(color,vec3(luma),loss*.23);
	color*=mix(vec3(1.),vec3(.94,.956,1.066),loss);
	return color*(1.-edge*(loss*.36+peripheral*.17));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 color;
	if (disturbed) {
		color = perception(SCREEN_UV, uv);
	} else {
		color = texture(screen, uv).rgb;
	}
	if (art_gain > 0.0) {
		if (pixels > 0.0) {
			vec2 delta = block_offset(FRAGCOORD.xy, SCREEN_PIXEL_SIZE);
			vec3 nearby = texture(screen, uv + delta).rgb;
			vec3 center = disturbed ? texture(screen, uv).rgb : color;
			color += (nearby - center) * pixels;
		}
		color = illustrate(color, FRAGCOORD.xy);
	}
	COLOR = vec4(color,1.);
}
