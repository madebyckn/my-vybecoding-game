shader_type spatial;
render_mode cull_disabled;
uniform sampler2D base_map:source_color,hint_default_white;
uniform sampler2D weave:hint_normal;
uniform sampler2D grain:hint_default_white;
uniform vec4 factor:source_color=vec4(1.);
uniform bool pigment;
uniform bool cloth;
uniform float rough;
uniform float metallic;
uniform float phase;
uniform vec3 centre;
uniform bool brooch;
varying vec3 relative;

float hash3(vec3 p) {
	p=fract(p*.1031);
	p+=dot(p,p.zyx+31.32);
	return fract((p.x+p.y)*p.z);
}
float cloud(vec3 p) {
	vec3 a=floor(p),q=fract(p);
	q=q*q*(3.-2.*q);
	return mix(mix(mix(hash3(a),hash3(a+vec3(1,0,0)),q.x),
		mix(hash3(a+vec3(0,1,0)),hash3(a+vec3(1,1,0)),q.x),q.y),
		mix(mix(hash3(a+vec3(0,0,1)),hash3(a+vec3(1,0,1)),q.x),
		mix(hash3(a+vec3(0,1,1)),hash3(a+vec3(1,1,1)),q.x),q.y),q.z);
}
void vertex(){
	relative=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-centre;
}
void fragment(){
	float field=cloud(relative*7.1)*.20+cloud(relative*29.)*.053;
	// Close both fronts on the collar, so the head cannot outlive the shoulders.
	float band=.704-.65*abs(relative.y-1.04)+.081*relative.x+field*.81;
	band-=.11*smoothstep(.13,.39,length(relative.xz));
	band=clamp(band,.022,.91);
	if(brooch) band=.896+.34*field;
	float edge=band-phase;
	if(edge<0.||phase>=.9999)discard;
	vec3 tint=pigment?COLOR.rgb:vec3(1.);
	if(pigment && OUTPUT_IS_SRGB) {
		tint=.73*mix(tint*12.92,1.055*pow(tint,vec3(1./2.4))-.055,step(vec3(.0031308),tint));
	}
	ALBEDO=tint*factor.rgb*texture(base_map,UV).rgb;
	ROUGHNESS=rough;
	METALLIC=metallic;
	if(cloth){
		NORMAL_MAP=texture(weave,UV).rgb;
		ROUGHNESS*=texture(grain,UV).g;
	}
	float rim=1.-smoothstep(.002,.042,edge);
	EMISSION=mix(vec3(.44,.10,.67),vec3(1.,.58,.17),rim*rim)*rim*.89;
}
