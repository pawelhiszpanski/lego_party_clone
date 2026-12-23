shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color;
void fragment(){
	float r = length(UV-.5)*2.;
	ALBEDO = tint.rgb;
	ALPHA = tint.a*pow(max(0.,1.-r*r),2.);
}
