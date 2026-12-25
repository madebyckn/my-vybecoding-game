shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded;
uniform float amount;
uniform float phase;
uniform float seed;
uniform int pattern;
varying vec3 point;

void vertex(){
	point=VERTEX;
}

void fragment(){
	// Fine capillaries grow out of a stain. The pattern stays on the material.
	vec2 p=point.xy+point.z*vec2(.37,-.72);
	float t=phase*.49+seed;
	float a=atan(p.y,p.x+.00001);
	float r=length(p);
	float vein=abs(sin(a*6.+r*12.+sin(9.*a+t)*.78+sin(47.*r+seed)*.41));
	float branch=abs(sin(a*13.-r*24.+sin(6.*a-t)));
	float edge=.32+.05*sin(5.*a+t)+.024*cos(17.*a+seed);
	float stain=1.-smoothstep(edge*amount,edge*amount+.11,r);
	float lines=1.-smoothstep(.012,.075,vein);
	lines+=.58*(1.-smoothstep(.0,.06,branch))*(1.-smoothstep(.0,.5,vein));
	vec3 color=mix(vec3(.018,.003,.008),vec3(.33,.064,.032),lines);
	float alpha=amount*stain*(.57+lines*.52);
	if(pattern==1){
		// Receding brass ledges seen under the velvet.
		float depth=max(abs(p.x)*2.22,abs(p.y)*3.56);
		float rail=pow(.5+.5*cos(31.*log(depth+.04)+t),14.);
		color=mix(vec3(.009,.003,.008),vec3(.57,.286,.079),rail*depth);
		alpha=amount*(1.-smoothstep(.86,.98,depth));
	}
	if(pattern==2){
		float line=sin(phase+point.y*15.+point.x*11.+sin(point.x*26.+phase));
		color=mix(vec3(.009,.005,.016),vec3(.66,.48,.31),pow(.5+.5*line,7.));
		alpha=amount*.76;
	}
	if(pattern==3){
		float charred=1.-smoothstep(.0,.027,point.y+.275-.36*amount);
		color=mix(vec3(.009,.005,.003),vec3(.61,.092,.016),charred*(1.-charred)*3.);
		alpha=charred*smoothstep(.1,.45,amount);
	}
	ALBEDO=color;
	ALPHA=clamp(alpha,0.,1.);
}
