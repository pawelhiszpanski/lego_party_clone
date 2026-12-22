shader_type spatial;
render_mode unshaded;
uniform bool unstable = false;
uniform float progress = 0.;
uniform float variation = 0.;
varying vec2 tile;
void vertex() { tile = MODEL_MATRIX[3].xz; }

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p,vec2(71.3,17.1)),dot(p,vec2(41.8,98.1))))*1453.72);
}

float crack(vec2 p) {
	vec2 f = fract(p);
	float first = 8.;
	float second = 8.;
	for (int x=-1; x<=1; x++) {
		for (int y=-1; y<=1; y++) {
			vec2 cell = vec2(float(x),float(y));
			vec2 delta = cell+.16+.68*hash(floor(p)+cell)-f;
			float d = dot(delta,delta);
			second = min(second,max(first,d));
			first = min(first,d);
		}
	}
	return second-first;
}

void fragment() {
	vec2 p = abs(UV-.5);
	float edge = .5-max(max(p.x,p.y),(p.x+p.y+.09)*.5);
	float outline = 1.-smoothstep(.005,.014,abs(edge-.042));
	float light = .5+.5*sin(TIME*1.6+tile.x*.4+tile.y*.3);
	vec3 base = mix(vec3(.13,.21,.46),vec3(.31,.24,.58),variation);
	vec3 accent = mix(vec3(.25,.78,1.),vec3(.74,.52,1.),variation);
	vec3 c = base + .12*UV.y + accent*.16*exp(-edge*9.);
	c += accent*.07*smoothstep(.35,.38,UV.x+.45*UV.y)*(1.-smoothstep(.59,.62,UV.x+.45*UV.y));
	c += accent*outline*(.55+.24*light);
	float diamond = abs(p.x+p.y-.108);
	c += accent*.24*(1.-smoothstep(.004,.013,diamond));
	if (unstable) {
		float beat = .5+.5*cos(progress*31.);
		c = mix(vec3(.76,.15,.035),vec3(1.,.57,.055),beat*.3+progress*.28+UV.y*.3);
		c += vec3(.24,.17,.03)*exp(-edge*12.);
		c += outline*vec3(.1,.45,.28);
		float gap = crack(UV*3.1+tile);
		float width = .032+.096*progress;
		float reveal = 1.-smoothstep(.18+progress,.32+progress,length(p));
		c = mix(c,vec3(.23,.035,.075),reveal*(1.-smoothstep(width,width+.035,gap)));
		c += vec3(.94,.8,.29)*reveal*(1.-smoothstep(.0,width*.57,gap));
	}
	ALBEDO = c;
}
