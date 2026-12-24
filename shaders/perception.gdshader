shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float loss;
uniform float distortion_intensity;
uniform float corridor;
uniform float peripheral;
void fragment(){
	vec2 d=SCREEN_UV-.5;
	float edge=smoothstep(.04,.51,dot(d,d));
	float power=distortion_intensity;
	vec2 q=d*(1.-power*edge*(.058+.13*corridor));
	float collapse=smoothstep(.55,1.,power);
	q.y+=collapse*(.074*sin(d.x*6.)*d.y+.029*sin(d.x*11.)*edge);
	q.x+=collapse*.117*d.y*d.x;
	q.y+=power*edge*(.007*sin(d.x*13.+TIME*.34)+peripheral*.019*sin(TIME*2.+d.y*17.));
	q.x+=power*edge*.008*cos(d.y*15.+TIME*.27);
	vec2 uv=.5+q;
	vec2 fringe=d*(power*.004+peripheral*.002)*edge;
	vec3 color=texture(screen,uv).rgb;
	color.r=texture(screen,uv+fringe).r;
	color.b=texture(screen,uv-fringe).b;
	float luma=dot(color,vec3(.299,.587,.114));
	color=mix(color,vec3(luma),loss*.23);
	color*=mix(vec3(1.),vec3(.94,.956,1.066),loss);
	COLOR=vec4(color*(1.-edge*(loss*.36+peripheral*.17)),1.);
}
