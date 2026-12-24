shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D masks : repeat_enable, filter_linear_mipmap;
uniform float blood_amount;
uniform float dirt_amount;
uniform float crack_amount;
uniform float wallpaper_damage;
uniform float moisture_amount;
uniform float discoloration;
uniform float distortion_intensity;
uniform float memory;
uniform int surface; // 0 plaster, 1 parquet, 2 rug, 3 upholstery, 4 door, 5 porcelain
varying vec3 world;
varying vec3 local;
varying vec3 axis;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX;
	axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
float spill(vec2 p){
	return texture(masks, p+.5).b*(1.-smoothstep(.41,.5,max(abs(p.x),abs(p.y))));
}
void fragment(){
	bool ground=surface==1 || surface==2;
	vec2 uv=ground?world.xz:vec2(axis.x>axis.z?world.z:world.x,world.y);
	if(surface==3) uv=vec2(dot(world.xz-vec2(-4.7,-3.58),vec2(-.77,-.638)),world.y*.81-dot(world.xz-vec2(-4.7,-3.58),vec2(.638,-.77))*.66);
	if(surface==4) uv=local.xy;
	if(surface==5) uv=world.xz+world.y*.32;
	float ruin=smoothstep(.38,.96,distortion_intensity);
	float warp=distortion_intensity*distortion_intensity;
	vec2 p=uv*.41;
	p.x+=warp*.073*sin(uv.y*4.+uv.x);
	vec3 a=texture(masks,p).rgb;
	float grain=texture(masks,uv*2.7).r;
	float damp=texture(masks,uv*vec2(.84,.14)).r;
	float patch=texture(masks,p*.56+.21).r;
	float amount=max(memory,blood_amount);
	float stain=0.;
	if(ground){
		stain=spill((uv-vec2(-4.14,-3.21))/vec2(2.43,1.62));
		stain=max(stain,spill((uv-vec2(-3.51,-2.64))/vec2(1.16,.83))*.73);
		stain=max(stain,spill((uv-vec2(-1.03,.07))/vec2(2.08,.84))*.7);
		stain=max(stain,spill((uv-vec2(4.42,-4.04))/vec2(1.24,1.76))*.7);
	}else if(surface==3){
		stain=spill((uv-vec2(-.074,.46))/vec2(.89,1.07));
	}else if(surface==4){
		stain=spill((uv-vec2(.23,-.36))/vec2(.55,.79))*.74;
	}else if(surface==5){
		stain=spill((world.xz-vec2(-1.94,4.52))/vec2(1.,.81));
	}else{
		stain=spill((uv-vec2(-3.61,1.16))/vec2(1.42,1.12))*.75;
	}
	float dirty=smoothstep(.52,.89,patch*.6+a.r*.4+grain*.18);
	float wet=smoothstep(.61,.9,damp*.74+a.r*.35)*moisture_amount;
	float aged=dirty*dirt_amount*.79+wet*.38+discoloration*(.13+.24*patch);
	vec3 c=mix(vec3(.032,.026,.018),vec3(.12,.101,.061),damp);
	if(surface==0){
		float edge=patch*.54+a.r*.35+grain*.11;
		float pulse=.02*sin(TIME*.7+uv.y*3.)*ruin;
		float vein=abs(sin(7.*p.x+2.6*sin(4.*p.y+pulse)+a.r*3.1));
		float peel=smoothstep(.78,.81,edge+wallpaper_damage*.255)*wallpaper_damage;
		float split=smoothstep(.15,.56,a.g)*crack_amount;
		c=mix(c,vec3(.23,.162,.088)*(.44+grain),peel);
		c=mix(c,vec3(.006,.004,.009),split);
		float lattice=step(.86,fract(uv.x*2.6+grain*.08));
		c=mix(c,mix(vec3(.076,.031,.013)*grain,vec3(.01,.004,.003),lattice),ruin*peel);
		float roots=ruin*(1.-smoothstep(.012,.108,vein))*smoothstep(.36,.78,damp);
		float voids=ruin*smoothstep(.56,.75,a.g+grain*.12);
		c=mix(c,vec3(.002,.001,.003),max(roots,voids));
		aged=max(aged,max(max(roots,voids),max(peel*.95,split)));
	}
	float absorbed=smoothstep(.03,.25,stain-(1.-amount)*.57)*smoothstep(0.,.7,amount);
	vec3 rust=mix(vec3(.017,.014,.011),vec3(.105,.005,.004),smoothstep(.12,.79,blood_amount));
	rust*=.42+grain*.48+stain*.32;
	float tar=ruin*smoothstep(.61,.84,damp*.6+patch*.52+grain*.12+.05*sin(TIME*.45+p.x*4.));
	if(surface==2)aged+=dirty*.26*ruin;
	if(surface==3)aged+=smoothstep(.25,.5,a.g)*ruin*.5;
	ALBEDO=mix(mix(c,rust,absorbed),vec3(.004,.001,.006),tar);
	aged=max(aged,tar);
	ROUGHNESS=.96-wet*.41;
	ALPHA=clamp(max(aged,absorbed*.94),0.,.97);
}
