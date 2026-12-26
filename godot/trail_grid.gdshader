shader_type spatial;
render_mode unshaded;
void fragment(){
	vec2 p = UV*vec2(40.,30.);
	vec2 edge = abs(fract(p)-.5);
	float line = smoothstep(.461,.495,max(edge.x,edge.y));
	float wave = pow(max(0.,cos(length(p-vec2(20.,15.))*.65-TIME*1.6)),9.);
	ALBEDO = vec3(.034,.048,.13)+vec3(.033,.06,.12)*(1.-length(UV-.5))
		+vec3(.06,.14,.24)*line*(.66+.6*wave);
}
