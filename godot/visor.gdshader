shader_type spatial;
render_mode unshaded;
void fragment(){
	vec3 n = normalize(NORMAL);
	float edge = pow(1.0-max(dot(n,VIEW),0.0),2.3);
	vec3 c = mix(vec3(.012,.026,.102),vec3(.11,.29,.49),smoothstep(.15,.83,n.y));
	c += vec3(.24,.42,.94)*edge;
	c += vec3(.15,.24,.31)*smoothstep(.47,.49,n.y+.16*n.x);
	c += vec3(.52,.73,.85)*smoothstep(.966,.998,dot(n,normalize(vec3(-.44,.44,.77))));
	c += vec3(.3,.15,.4)*smoothstep(.5,.96,-n.y);
	ALBEDO = c;
}
