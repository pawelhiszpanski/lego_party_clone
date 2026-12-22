shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 p = (UV-.5)*vec2(16.,12.);
	vec2 g = abs(fract(p*.5)-.5);
	float seam = max(max(g.x,g.y),.5*(g.x+g.y+.07));
	float r = length(p);
	float edge = min(8.-abs(p.x),6.-abs(p.y));
	vec3 c = mix(vec3(.115,.19,.35),vec3(.255,.32,.55),.5+.5*sin(p.x*.44+p.y*.63));
	c += .028*cos(floor(p.x*.5)*7.+floor(p.y*.5)*3.);
	c *= 1.-.49*smoothstep(.489,.498,seam);
	c += .093*smoothstep(.48,.49,seam)*(1.-smoothstep(.49,.495,seam));
	c += vec3(.08,.14,.22)*(1.-smoothstep(.01,.026,abs(r-2.27)));
	c += vec3(.065,.11,.17)*(1.-smoothstep(.01,.026,abs(r-2.13)));
	float star = abs(p.x)*.71+abs(p.y)*.71+abs(p.x*p.y)*2.1;
	c += vec3(.08,.13,.2)*(1.-smoothstep(1.,1.02,star));
	c += vec3(.0,.24,.34)*exp(-edge*3.);
	c += vec3(.16,.53,.58)*(1.-smoothstep(.012,.029,abs(edge-.16)));
	ALBEDO = c;
}
