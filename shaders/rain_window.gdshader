shader_type spatial;
render_mode cull_back, fog_disabled, blend_mix, depth_draw_never;
uniform sampler2D view_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float downpour;
uniform float dream_time;
uniform bool altered;
uniform float glyph;
varying vec2 pane_position;
void vertex(){
	pane_position=VERTEX.xy;
}
uniform float frost : hint_range(0.0,1.0) = 0.0;

float hash(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(.1031, .103, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// XY refractive slope, Z wetness. The wake clears smaller beads on its route.
vec3 rivulet(vec2 uv, float time, float scale) {
	vec2 p = uv * vec2(36., 5.) * scale;
	float lane = hash(vec2(floor(p.x),scale));
	p.y -= time * (.23 + .59 * lane) + 37. * lane;
	float seed = hash(floor(p));
	vec2 q = fract(p) - .5;
	q.x += .5*(seed-.5) + .059*sin(uv.y*59.+lane*35.);
	float tail = smoothstep(-.47,-.04,q.y)*(1.-smoothstep(.0,.018,q.y));
	vec2 lens = q * vec2(1.,4.1);
	float bead = 1.-smoothstep(.023,.127,length(lens));
	float film = (1.-smoothstep(.008,.047,abs(q.x)))*tail;
	return vec3(lens*bead + vec2(q.x*film,0.), max(film*.72,bead));
}

void fragment() {
	float t = altered ? dream_time : TIME;
	float surge = smoothstep(.54,.94,sin(t*.147)+.23*sin(t*.51));
	surge += downpour * 1.38;
	vec3 flow = rivulet(UV,t,1.) + (.32+.6*surge)*rivulet(UV+.37,t*.8,1.63);
	vec2 pane = UV*vec2(103.,81.);
	float key = hash(floor(pane));
	vec2 lens = fract(pane)-.5+vec2(key-.5,hash(floor(pane)+7.)-.5)*.58;
	float size = .034+.127*fract(key+t*(.016+key*.019));
	float drop = (1.-smoothstep(.12*size,size,length(lens))) * step(.33,key)*(1.-min(flow.z,1.));
	vec2 edge = min(UV,1.-UV);
	float mist = frost+.48*(1.-smoothstep(.0,.082,min(edge.x,edge.y)));
	vec2 knot=pane_position*.52;
	float angle=atan(knot.y,knot.x+.00001);
	float rune=abs(length(knot)-.162-.036*cos(6.*angle+.15*sin(3.*angle))-.007*sin(9.*angle)-.003*sin(37.*angle));
	float signum=glyph*(1.-smoothstep(.001,.018,rune))*(.49+.28*sin(angle*4.)+.23*flow.z);
	mist+=signum*.96;
	vec2 slope = flow.xy + lens*drop;
	vec3 ray = mat3(INV_VIEW_MATRIX) * VIEW;
	vec2 far = (ray.xy / max(abs(ray.z),.3)) * vec2(132.,7.);
	far.x += far.y*1.67;
	float line = hash(vec2(floor(far.x),1.));
	float rain = step(.966,fract(far.x))*step(.86,fract(far.y+t*(2.+line)*2.+line*31.));
	vec3 street = textureLod(view_tex,SCREEN_UV + slope*.064,clamp(mist*4.,0.,4.)).rgb;
	float glint = max(0.,dot(slope,vec2(-.56,.84)));
	float sheen = pow(1.-abs(dot(VIEW,NORMAL)),3.);
	ALBEDO = vec3(.026,.039,.054);
	SPECULAR = .105;
	ROUGHNESS = .31+.36*mist;
	NORMAL = normalize(NORMAL + vec3(slope*3.,0.));
	EMISSION = vec3(.09,.145,.18)*signum + mix(street,vec3(.19,.246,.31),.032+.29*mist) + glint*1.17 + rain*(.027+.036*surge) + sheen*vec3(.06,.045,.031);
	ALPHA = .88;
}
