shader_type spatial;
// The runner ripples above the flat collision floor. Amplitude falls to zero at door sills.
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap;
uniform float amount;
varying vec2 grain;
void vertex(){
	vec2 p = VERTEX.xz;
	float margin = (1.-smoothstep(.46,1.,abs(p.y))) * (1.-smoothstep(6.1,7.2,abs(p.x)));
	float wave = sin(p.x*2.45+p.y*1.7);
	VERTEX.y += margin*amount*(.013+.012*wave);
	NORMAL = normalize(vec3(-.029*cos(p.x*2.45+p.y*1.7)*amount,1.,.023*p.y*amount));
	// Use a fixed world-space grain so boards do not slide when the viewer moves.
	float depth = abs(p.x);
	float far_weight = smoothstep(1.,10.,depth)*amount*margin;
	grain = vec2(p.x*(1.+.027*far_weight),p.y+.035*wave*far_weight)*.43;
}
void fragment(){
	ALBEDO = texture(oak,grain).rgb;
	ROUGHNESS = .77;
}
