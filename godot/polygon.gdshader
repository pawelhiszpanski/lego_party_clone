shader_type spatial;
render_mode unshaded;
uniform vec4 edges[4];
uniform vec3 colors[4];
uniform int count;
uniform vec2 ball;
void fragment(){
	vec2 p = (UV-.5)*vec2(16.,12.);
	vec2 center = count==3 ? vec2(0.,1.8) : vec2(0.);
	float nearest = 100.;
	vec3 tint = vec3(0.);
	vec3 light = vec3(0.);
	for(int i=0;i<count;i++){
		float d = dot(p-edges[i].xy,edges[i].zw);
		if(d<-.54) discard;
		if(d<nearest){nearest=d;tint=colors[i];}
		light += colors[i]*.32*exp(-1.3*(d+.5));
	}
	vec2 grid = abs(fract(p)-.5);
	float r = length(p-center);
	float rings = abs(r-1.6);
	float pulse = exp(-abs(r-mod(TIME*2.,9.))*6.);
	vec3 col = vec3(.034,.06,.16)+light+tint*(.08+.07*pulse);
	col += vec3(.10,.12,.17)*smoothstep(.48,.5,max(grid.x,grid.y));
	col += tint*.6*(1.-smoothstep(.01,.038,abs(nearest-.45)));
	col += vec3(.38,.47,.77)*(1.-smoothstep(.01,.04,rings));
	col += vec3(.35,.52,.7)*exp(-r*3.);
	col += vec3(1.,.61,.12)*exp(-length(p-ball)*2.6);
	ALBEDO = col;
}
