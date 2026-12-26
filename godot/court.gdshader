shader_type spatial;
render_mode unshaded;
void fragment(){
    vec2 p=(UV-.5)*vec2(16.,12.);
    vec2 tile=abs(fract(p*.5)-.5);
    float r=length(p);
    vec3 col=mix(vec3(.085,.075,.22),vec3(.29,.2,.52),.5+.5*cos(r*.82));
    col+=.03*mod(floor(p.x*.5)+floor(p.y*.5),2.);
    col*=1.-.4*smoothstep(.48,.5,max(tile.x,tile.y));
    float line=min(abs(r-1.42),abs(r-1.65));
    line=min(line,abs(abs(p.x)+abs(p.y)-5.6));
    col=mix(col,vec3(1.,.72,.31),.83*(1.-smoothstep(.012,.036,line)));
    col+=.16*exp(-abs(r-1.42)*4.);
    ALBEDO=col;
}
