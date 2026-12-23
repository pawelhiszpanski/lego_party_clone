shader_type spatial;
render_mode unshaded;
void fragment(){
	float a = UV.x*6.283185+TIME*.045;
	float y = UV.y+.013*sin(a*3.+UV.y*20.)+.006*sin(a*7.+UV.y*32.);
	float bands = .5+.27*sin(y*34.)+.13*cos(y*83.)+.08*sin(y*153.)+.03*sin(y*364.);
	vec3 col = mix(vec3(.57,.19,.53),vec3(1.,.79,.45),bands);
	float sun = dot(NORMAL,normalize(vec3(.76,.49,.25)));
	col = mix(vec3(.065,.04,.22),col,smoothstep(-.32,.62,sun));
	ALBEDO = col+vec3(.45,.56,.98)*pow(1.-max(dot(NORMAL,VIEW),0.),2.2);
}
