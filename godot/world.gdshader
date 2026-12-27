shader_type spatial;
render_mode unshaded;
uniform int mode;
uniform vec3 tint : source_color;
varying vec3 local;
void vertex(){ local = VERTEX * 2.; }

float hash(vec3 p){
	p = fract(p*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p){
	vec3 i = floor(p), f = fract(p);
	f = f*f*(3.-2.*f);
	vec2 z = vec2(0.,1.);
	return mix(mix(mix(hash(i),hash(i+z.yxx),f.x),mix(hash(i+z.xyx),hash(i+z.yyx),f.x),f.y),
		mix(mix(hash(i+z.xxy),hash(i+z.yxy),f.x),mix(hash(i+z.xyy),hash(i+1.),f.x),f.y),f.z);
}
void fragment(){
	vec3 p = normalize(local);
	float h = noise3(p*3.)*.57+noise3(p*7.)*.28+noise3(p*19.)*.1+noise3(p*44.)*.05;
	float bands = .5+.5*sin(29.*p.y+11.*h);
	vec3 col = tint;
	vec3 lava = vec3(0.);
	if(mode==0){
		col = mix(vec3(.82,.24,.055),vec3(1.,.93,.44),h*.6+bands*.4);
		col += .14*smoothstep(.92,1.,bands);
	}else if(mode==1){
		col = mix(vec3(.04,.19,.68),vec3(.04,.88,.97),h);
		col = mix(col,vec3(.84,.99,1.),smoothstep(.515,.56,h+.17*p.y*p.y));
	}else if(mode==2){
		float heat = 1.-smoothstep(.0,.064,abs(h-.5));
		col = mix(vec3(.12,.035,.16),vec3(.84,.16,.09),heat+bands*.16);
		lava = vec3(1.,.33,.012)*heat*heat;
	}else if(mode==14){
		col = mix(vec3(.18,.04,.48),vec3(1.,.72,.05),smoothstep(.59,.62,bands));
	}else if(mode==18){
		float stripe = step(.5,fract(UV.x*12.));
		col = mix(vec3(.44,.015,.23),vec3(1.,.23,.54),bands);
		col = mix(col,mix(vec3(.98,.68,.38),vec3(.98,.88,1.),stripe),1.-smoothstep(.15,.21,abs(p.y)));
	}else if(mode==16){
		col = mix(vec3(.03,.16,.37),vec3(.13,.96,.78),step(.5,fract(p.y*6.)));
	}else if(mode==15){
		col = mix(vec3(.16,.02,.08),vec3(1.,.24,.015),h);
		lava = vec3(1.,.42,.03)*(1.-smoothstep(.01,.08,abs(h-.5)));
	}else if(mode==13){
		col = mix(vec3(.045,.31,.81),vec3(.69,.98,1.),h+bands*.32);
		col = mix(col,vec3(.93,1.,1.),smoothstep(.48,.6,abs(p.y)+.22*h));
	}else if(mode==12){
		vec2 uv = UV*vec2(24.,12.);
		col = mix(vec3(.09,.02,.22),tint.rgb,step(.51,hash(vec3(floor(uv),.7))));
		col *= 1.-.6*step(.44,max(abs(fract(uv.x)-.5),abs(fract(uv.y)-.5)));
	}else if(mode==11){
		vec2 tile = floor(UV*vec2(24.,12.));
		col = mix(vec3(.03,.07,.18),vec3(.39,.98,.08),mod(tile.x+tile.y,2.));
		if(abs(p.y)>.45) col = mix(vec3(.015,.24,.31),tint.rgb,bands);
	}else if(mode==10){
		vec2 brick = UV*vec2(12.,12.);
		brick.x += mod(floor(brick.y),2.)*.5;
		vec2 seam = abs(fract(brick)-.5);
		col = mix(vec3(1.,.26,.04),vec3(1.,.89,.18),hash(vec3(floor(brick),.3)));
		col *= 1.-.63*smoothstep(.43,.5,max(seam.x,seam.y));
	}else if(mode==9){
		vec2 grid = abs(fract(UV*vec2(32.,16.))-.5);
		col = vec3(.035,.05,.18);
		lava = smoothstep(.44,.49,max(grid.x,grid.y))*mix(vec3(.12,1.,.88),vec3(1.,.1,.65),bands);
	}else if(mode==8){
		float line = smoothstep(.8,1.,cos(p.y*38.+p.x*16.));
		col = mix(vec3(.12,.06,.24),vec3(.82,.08,.29),h);
		lava = line*vec3(.9,.06,.22);
	}else if(mode==7){
		vec2 flag = floor(UV*vec2(24.,12.));
		col = mix(vec3(.09,.1,.18),vec3(.73,1.,.22),mod(flag.x+flag.y,2.));
	}else if(mode==6){
		float wave = p.y*7.+h*4.+p.x*2.;
		col = .5+.48*cos(wave+vec3(0.,2.1,4.2));
		lava = .16*col;
	}else if(mode==5){
		float stripe = smoothstep(.44,.55,sin(p.y*26.+h*5.));
		col = mix(vec3(.32,.045,.18),vec3(1.,.38,.06),stripe);
		lava = vec3(.6,.27,.03)*bands;
	}else if(mode==4){
		vec2 cell = UV*vec2(24.,12.);
		float tile = hash(vec3(floor(cell),.5));
		vec2 edge = abs(fract(cell)-.5);
		col = mix(vec3(.22,.08,.51),vec3(1.,.58,1.),tile);
		lava = vec3(.32,.23,.7)*smoothstep(.44,.49,max(edge.x,edge.y));
	}else{
		col = mix(vec3(.04,.28,.61),vec3(.29,1.,.62),h*.7+.3*bands);
	}
	float light = smoothstep(-.55,.9,dot(NORMAL,normalize(vec3(-.6,.7,.42))));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	ALBEDO = mix(vec3(.045,.033,.15)+col*.15,col,light)+lava+(tint+.48)*rim;
}
