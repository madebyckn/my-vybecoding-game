shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded;
uniform float amount;
uniform float phase;
uniform float seed;
uniform int pattern;
uniform int tier;
uniform vec3 extent;
uniform vec3 centre;
uniform bool circular;
uniform float identity;
varying vec3 point;

void vertex(){
	point=VERTEX;
}

void fragment(){
	// Fine capillaries grow out of a stain. The pattern stays on the material.
	vec3 local=(point-centre)/max(extent,vec3(.0001));
	vec2 p=circular ? local.xz : local.xy;
	if(pattern==3) p=point.xy;
	if(pattern==1) p=point.xy;
	if(pattern==2) p=circular ? local.xz : local.xy;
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
	float alpha=amount*stain*(.37+lines*.47);
	if(tier>=4 && pattern==0){
		float root=abs(sin(17.*a+35.*r+3.*sin(6.*a-t)+seed));
		float roots=(1.-smoothstep(.012,.06,root))*(1.-smoothstep(.36,.5,r));
		alpha+=amount*roots*.6;
		color+=roots*vec3(.28,.067,.018);
	}
	if(pattern==1){
		// Receding brass ledges seen under the velvet.
		float depth=max(abs(p.x)*2.22,abs(p.y)*3.56);
		float rail=pow(.5+.5*cos(31.*log(depth+.04)+t),14.);
		color=mix(vec3(.009,.003,.008),vec3(.57,.286,.079),rail*depth);
		alpha=amount*(1.-smoothstep(.86,.98,depth));
	}
	if(pattern==2){
		float line=sin(phase+p.y*15.+p.x*11.+sin(p.x*26.+phase));
		color=mix(vec3(.009,.005,.016),vec3(.66,.48,.31),pow(.5+.5*line,7.));
		alpha=amount*.59;
		if(tier==5){
			float fracture=abs(sin(27.*a+sin(47.*r+phase)+2.*cos(a*3.)));
			color*=.09+.91*smoothstep(.01,.11,fracture);
		}
	}
	if(pattern==3){
		float reach=.23+.12*sin(identity*4.+phase)+.08*cos(phase*1.7);
		float charred=1.-smoothstep(.0,.027,p.y+.275-reach*amount);
		if(extent.y<.2) charred=1.;
		color=mix(vec3(.009,.005,.003),vec3(.61,.092,.016),charred*(1.-charred)*3.);
		alpha=charred*smoothstep(.08,.45,amount);
		if(tier>=4 && extent.y<.2){
			float ember=pow(.5+.5*cos(phase*4.+identity*2.),3.);
			color+=vec3(.86,.115,.014)*ember;
		}
	}
	// Enamel and tea pools: rotating guilloche, a second dial or a receding iris.
	if(pattern>=4 && pattern<=6){
		float spin=t+identity;
		float petals=pattern==4 ? 12. : (pattern==5 ? 7. : 9.);
		float theta=a*petals+spin;
		float ridge=r+.026*sin(theta+sin(spin))+.013*cos(2.*theta-spin);
		float rim=1.-smoothstep(.002,.009,abs(ridge-.31));
		float arc=pow(.5+.5*cos(97.*ridge-2.*spin),13.);
		float spokes=pow(.5+.5*cos(2.*theta+sin(48.*r+spin)),14.);
		float bloom=1.-smoothstep(.19,.44,r);
		float relief=rim+.45*arc;
		if(tier>=4) relief+=spokes*smoothstep(.11,.36,r);
		if(tier==5){
			float deep=pow(.5+.5*cos(26.*log(.025+r)+spin*4.+.9*sin(theta)),9.);
			relief+=bloom*deep;
		}
		vec3 metal=pattern==5 ? vec3(.88,.22,.054) : vec3(.82,.5,.18);
		color=mix(vec3(.024,.003,.009),metal,clamp(relief,0.,1.));
		alpha=amount*(.16+.67*relief+.47*bloom)*(1.-smoothstep(.405,.50,r));
	}
	if(pattern==7){
		// Black tendrils travel around the cylinder, branching at the meniscus.
		float az=atan(point.z,point.x+.00001);
		float y=local.y+.5;
		float rhythm=phase*1.57+seed;
		float roots=az*7.+sin(y*7.+rhythm)+.43*cos(17.*y-rhythm);
		float reach=.5+.23*sin(3.*az+rhythm)+.14*sin(7.*az-phase);
		float stalk=abs(sin(roots));
		float bough=abs(sin(roots*2.+2.*cos(y*11.+phase)));
		float tips=1.-smoothstep(reach-.08,reach+.1,y);
		float growth=(1.-smoothstep(.01,.36,stalk))*tips;
		if(tier>=4) growth+=.64*(1.-smoothstep(.02,.15,bough))*tips;
		color=mix(vec3(.018,.002,.009),vec3(.78,.26,.061),clamp(pow(growth,4.)*.15,0.,1.));
		alpha=amount*min(.92,growth+.54*(1.-y)*tips)*smoothstep(0.,.08,y);
	}
	ALBEDO=color;
	ALPHA=clamp(alpha,0.,1.);
}
