shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float expand = 0.0;

void fragment() {
    vec2 origin = mix(vec2(328.,176.)/vec2(1600.,900.),vec2(0.),expand);
    vec2 extent = mix(vec2(1248.,702.)/vec2(1600.,900.),vec2(1.),expand);
    vec2 uv = (UV-origin)/extent;
    vec3 arena = textureLod(screen,clamp(uv,vec2(.001),vec2(.999)),0.).rgb;
    vec3 tint = mix(vec3(.021,.036,.108),vec3(.11,.083,.26),UV.x*.66+UV.y*.34);
    vec3 backdrop = tint + textureLod(screen,UV,0.).rgb*.035;
    vec2 q = abs(uv-.5)*extent*vec2(1600.,900.);
    float radius = 24.*(1.-expand);
    vec2 edge = q-extent*vec2(800.,450.)+radius;
    float d = length(max(edge,0.))+min(max(edge.x,edge.y),0.)-radius;
    vec3 rim = mix(vec3(.23,.41,.8),vec3(.36,.97,1.),UV.x);
    vec3 col = mix(arena,rim,smoothstep(-1.,0.,d));
    COLOR = vec4(mix(col,backdrop,smoothstep(1.,3.,d)),1.);
}
