shader_type spatial;
render_mode unshaded;
uniform vec3 zones[12];
void fragment(){
    vec2 p = UV*vec2(800.,600.);
    float near_d=2000., next_d=2000., points=0.;
    for(int i=0;i<12;i++){
        float d=distance(p,zones[i].xy);
        if(d<near_d){next_d=near_d;near_d=d;points=zones[i].z;}
        else next_d=min(next_d,d);
    }
    vec3 col=mix(vec3(.81,.96,1.),vec3(.11,.29,.88),points*.1);
    float seam=next_d-near_d;
    col+=.14*exp(-seam*.08)+.035*sin(p.x*.035+p.y*.021);
    col=mix(vec3(.97,1.,1.),col,smoothstep(1.,4.,seam));
    vec2 g=abs(fract(p/25.)-.5);
    col-=.043*smoothstep(.467,.5,max(g.x,g.y));
    col+=.06*pow(max(0.,cos(p.x*.022+p.y*.013+TIME*.65)),16.);
    ALBEDO=col;
}
