shader_type spatial;
render_mode unshaded;
uniform vec2 ball;
uniform vec2 paddles;
uniform float charge;
uniform float goal;
void fragment(){
	vec2 p = (UV-.5)*vec2(16.,12.);
	vec3 side = mix(vec3(.07,.58,1.),vec3(1.,.12,.28),smoothstep(-.7,.7,p.x));
	vec3 col = vec3(.035,.065,.185)+.09*side;
	vec2 g = abs(fract(p)-.5);
	col += side*.075*smoothstep(.479,.5,max(g.x,g.y));
	float r = length(p);
	float ring = 1.-smoothstep(.012,.035,abs(r-2.04));
	float stripe = 1.-smoothstep(.012,.032,abs(p.x));
	col += vec3(.46,.51,.73)*(ring+stripe*step(.42,fract(p.y*2.)));
	float wall = 8.-abs(p.x);
	float y = p.x<0.?paddles.x:paddles.y;
	float pad = length(vec2(wall-.42,max(0.,abs(p.y-y)-.88)));
	col += side*(.28*exp(-wall*.66)+.75*exp(-pad*2.8));
	col += side*.52*(1.-smoothstep(.013,.032,abs(length(vec2(wall,p.y))-3.17)));
	col += side*.38*exp(-(6.-abs(p.y))*3.);
	col += vec3(1.,.65,.16)*exp(-length(p-ball)*3.);
	col += side*(goal*sign(p.x)>0.?abs(goal):0.)*exp(-wall*.44);
	col += side*.16*charge*exp(-abs(r-mod(TIME*4.,8.))*4.);
	ALBEDO = col;
}
