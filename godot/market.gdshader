shader_type spatial;
render_mode unshaded;
void fragment(){
	vec2 p = UV*vec2(8.,6.);
	vec2 edge = abs(fract(p)-.5);
	float grid = smoothstep(.47,.49,max(edge.x,edge.y));
	vec3 tile = mix(vec3(.021,.028,.09),vec3(.034,.046,.128),mod(floor(p.x)+floor(p.y),2.));
	ALBEDO = mix(tile,vec3(.06,.12,.24),grid);
}
