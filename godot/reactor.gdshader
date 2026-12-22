shader_type spatial;
render_mode unshaded;
uniform float alarm = 0.;
uniform vec2 source_position = vec2(0.);
void fragment() {
	vec2 p = (UV-.5)*vec2(16.,12.);
	// Hexagonal steel plates with illuminated coolant channels.
	vec2 cell = vec2(1.,1.73205)*1.32;
	vec2 a = mod(p+cell*.5,cell)-cell*.5;
	vec2 b = mod(p,cell)-cell*.5;
	vec2 q = abs(dot(a,a)<dot(b,b)?a:b);
	float d = max(q.x,dot(q,vec2(.5,.866025)));
	float r = length(p);
	float edge = min(8.-abs(p.x),6.-abs(p.y));
	float wave = .5+.5*sin(p.x*1.6+p.y*1.4+TIME*2.);
	vec3 c = mix(vec3(.09,.07,.19),vec3(.29,.17,.34),.6+.35*cos(r*.9));
	c += vec3(.1,.07,.12)*smoothstep(.59,.62,d);
	c *= 1.-.7*smoothstep(.625,.646,d);
	vec3 heat = vec3(1.,.23,.035);
	c += heat*smoothstep(.642,.665,d)*(.14+.24*wave+.32*alarm);
	c += heat*exp(-edge*3.)*(.7+alarm*.4);
	c += heat*.75*(1.-smoothstep(.015,.033,abs(edge-.18)));
	c += vec3(.3,.15,.13)*(1.-smoothstep(.012,.036,abs(r-2.04)));
	float angle = atan(p.y,p.x+.0001);
	float blades = smoothstep(.3,.37,cos(angle*3.));
	float mark = max(1.-smoothstep(.33,.36,r),blades*smoothstep(.51,.54,r)*(1.-smoothstep(1.69,1.72,r)));
	c += vec3(.17,.072,.036)*mark;
	c += heat*(.35+.3*alarm)*exp(-length(p-source_position)*1.4);
	ALBEDO = c;
}
