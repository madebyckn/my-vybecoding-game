shader_type spatial;
uniform bool ebony;
varying vec3 p;
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	float lines = sin(p.x*2.+59.*p.z+sin(p.x*3.+p.z)*.38);
	float scratches = pow(abs(sin(p.z*81.+sin(p.x*5.)*.32)),45.);
	float stains = sin(p.z*5.+sin(p.x*2.))*cos(p.x*2.4+p.z);
	float age = .94+.025*lines-.055*scratches+.045*stains;
	vec3 bone = OUTPUT_IS_SRGB ? vec3(.76,.65,.51) : vec3(.68,.52,.36);
	vec3 black = OUTPUT_IS_SRGB ? vec3(.106,.061,.104) : vec3(.023,.009,.025);
	ALBEDO = (ebony ? black : bone)*age;
	if(!ebony){
		// Broken pools of ruby, teal and amethyst cast by the rose.
		vec2 pane=vec2(p.x+.28*p.z,p.z*.46+4.);
		float radius=length(pane);
		float ray=cos(12.*atan(pane.y,pane.x));
		float pool=smoothstep(.18,.96,ray)*(1.-smoothstep(1.1,3.9,radius));
		ALBEDO*=mix(vec3(1.),mix(vec3(.58,.62,1.34),vec3(1.22,.47,.74),.5+.5*sin(radius*4.)),pool*.76);
		float seam=abs(fract((4.-p.z)*1.5)-.5);
		ALBEDO*=1.-.78*smoothstep(.436,.484,seam);
		if(abs(abs(p.x)-2.82)<.012) ALBEDO=vec3(.39,.18,.042);
	}
	ROUGHNESS = (ebony ? .26 : .39)+.11*scratches;
	SPECULAR=OUTPUT_IS_SRGB?.16:.36;
}
