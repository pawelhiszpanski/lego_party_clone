shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color;
varying float height;
void vertex(){height=VERTEX.y+.5;}
void fragment(){
	ALBEDO = tint*(.4+.68*height)+vec3(.45)*smoothstep(.85,1.,height);
}
