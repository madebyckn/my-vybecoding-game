shader_type spatial;
uniform sampler2D brass : source_color, repeat_enable, filter_linear_mipmap;
uniform float patina;
uniform float turn;
varying vec3 p;
void vertex(){
	p=VERTEX;
	// Supper10 batches the handle with the rest of the tableware.
	if(turn>0. && abs(p.x-6.09)<.016 && abs(p.y-.836)<.021 && abs(p.z-3.725)<.15){
		float c=cos(turn), s=sin(turn);
		vec2 pivot=vec2(6.09,3.855);
		VERTEX.y+=turn*.149*clamp((pivot.y-p.z)/.289,0.,1.);
		VERTEX.xz=pivot+mat2(vec2(c,-s),vec2(s,c))*(p.xz-pivot);
	}
}
void fragment(){
	vec3 n=abs(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 m=texture(brass,p.xy).rgb*n.z+texture(brass,p.yz).rgb*n.x+texture(brass,p.xz).rgb*n.y;
	float worn=patina*(1.-smoothstep(.14,.41,m.r));
	ALBEDO=mix(m,vec3(.024,.071,.059),worn);
	ROUGHNESS=.47+.41*worn;
	METALLIC=.56-.39*worn;
}
