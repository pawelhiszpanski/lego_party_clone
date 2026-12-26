shader_type spatial;
render_mode unshaded;
void fragment(){
    vec2 p=UV*vec2(9.,6.);
    float n=sin(p.x+TIME*1.6)+sin(p.y*2.+cos(p.x*1.4+TIME))+cos(p.x*2.3+p.y-TIME);
    float veins=1.-smoothstep(.04,.44,abs(n));
    vec3 base=mix(vec3(.57,.035,.06),vec3(1.,.32,.016),.5+.5*sin(n));
    ALBEDO=mix(base,vec3(1.,.84,.21),veins);
}
