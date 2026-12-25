shader_type spatial;
// Warp only the selected print inside the existing 4 x 2 miniature atlas.
uniform sampler2D plate : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 tile;
uniform float amount;
uniform float phase;
uniform float gaze;
uniform int image_kind;
uniform int tier;

float oval(vec2 p, vec2 centre, vec2 size) {
	return 1.0 - smoothstep(.35,1.,length((p-centre)/size));
}

void fragment(){
	vec2 p=UV*vec2(4.,2.)-tile;
	vec2 q=p;
	float eyes=0.;
	float vanish=0.;
	float pupil=0.;
	float shade=0.;
	if(image_kind==0){
		float mask=oval(p,vec2(.49,.43),vec2(.32,.34));
		q.x-=mask*amount*(.034*gaze+.009*sin(phase));
		eyes=oval(p,vec2(.435,.35),vec2(.067,.039))+oval(p,vec2(.62,.303),vec2(.063,.038));
		q.y+=amount*oval(p,vec2(.562,.484),vec2(.14,.065))*(.036-.64*abs(p.x-.562));
		q.x+=eyes*amount*.023*gaze;
		if(tier>=3){
			vec2 follow=vec2(.028*gaze+.008*sin(phase),.006*cos(phase));
			pupil=oval(p-follow,vec2(.435,.35),vec2(.012,.009))+oval(p-follow,vec2(.62,.303),vec2(.012,.009));
		}
		if(tier>=4) vanish=mask*smoothstep(-.3,.6,sin(phase*.78))*amount;
		if(tier==5) shade=oval(p,vec2(.52+.03*sin(phase+p.y*9.),.41),vec2(.23,.26));
	} else if(image_kind==1){
		float bird=oval(p,vec2(.33,.47),vec2(.36,.305));
		q+=amount*bird*vec2(.096*sin(phase),.094*cos(phase*1.38));
		if(tier>=4) q.y+=amount*bird*.13*sin(phase*3.+p.x*8.);
	} else if(image_kind==2){
		float a=oval(p,vec2(.35,.35),vec2(.145,.21));
		float b=oval(p,vec2(.678,.376),vec2(.15,.19));
		q.y+=(a-b)*amount*(.047+.065*sin(phase*.6));
		eyes=oval(p,vec2(.35,.365),vec2(.106,.046))+oval(p,vec2(.681,.349),vec2(.1,.042));
		vanish=b*smoothstep(.37,.87,amount);
	} else {
		vec2 d=p-.5;
		q+=d*amount*.13*sin(length(d)*19.-phase*1.65);
		if(tier>=4) q.y+=amount*.066*sin(phase*2.+8.*p.x)*sin(p.y*3.14);
	}
	vec3 ink=texture(plate,(tile+clamp(q,vec2(.013),vec2(.987)))/vec2(4.,2.)).rgb;
	ink=mix(ink,vec3(.023,.008,.01),vanish);
	ink*=1.-.93*eyes*smoothstep(.3,.77,amount);
	if(tier==5){
		float crack=abs(sin(24.*p.x+sin(14.*p.y+phase)+sin(33.*p.y-phase*.5)));
		ink*=1.-.71*amount*(1.-smoothstep(.01,.055,crack));
		ink=mix(ink,vec3(.014,.005,.01),shade*amount*.96);
		if(image_kind==3){
			vec2 offset=p-.5;
			float petals=abs(sin(6.*atan(offset.y,offset.x+.0001)+phase*1.5+length(offset)*15.));
			float bloom=1.-smoothstep(.12,.43,length(offset));
			ink=mix(ink,vec3(.19,.005,.015),bloom*petals*amount*.83);
		}
	}
	ALBEDO=ink+pupil*vec3(.87,.42,.15)*amount;
	ROUGHNESS=.64;
}
