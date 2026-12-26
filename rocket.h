enum { GATES=14, DOCK=3000 };
typedef struct { float stick,vx,vy; int input,jet,dead,bump; } Pilot;
static Pilot pilots[4];
static int gaps[GATES],flight_time;
static float floor_line;

static void rocket_init(void) {
    memset(pilots,0,sizeof pilots);
    flight_time=0; floor_line=-65; time_left=60;
    int x=400;
    for(int k=0;k<GATES;k++) {
        int step=65+rand()%86;
        x+=(x<290 || (x<=510 && rand()%2)) ? step : -step;
        gaps[k]=x;
    }
    int seat=0;
    for(int i=0;i<4;i++) if(players[i].active) {
        players[i].x=400+(seat++-(active_players()-1)*.5f)*80;
        players[i].y=0;
    }
}

static void rocket_input(int i,const char *msg) {
    Pilot *p=pilots+i;
    float x,y;
    if(sscanf(msg,"x=%f,y=%f",&x,&y)==2 && isfinite(x) && fabsf(x)<=1) {
        p->stick=x; p->input=14;
    } else if(!strcmp(msg,"jet=1")) p->jet=18;
    else if(!strcmp(msg,"jet=0")) p->jet=0;
}

static float gate_x(int k) {
    return gaps[k]+(k%3==2 ? 18*sinf(flight_time*.035f+k) : 0);
}

static void rocket_tick(void) {
    flight_time++;
    float lead=0;
    int alive=0;
    for(int i=0;i<4;i++) if(players[i].active && !pilots[i].dead) {
        Pilot *p=pilots+i;
        Player *a=players+i;
        if(p->bump) p->bump--;
        if(p->input) p->input--; else p->stick=0;
        p->vx+=(p->stick*5.6f-p->vx)*.27f;
        p->vy=fminf(2.45f,fmaxf(-2.2f,p->vy+(p->jet?.29f:-.19f)));
        if(p->jet) p->jet--;
        a->x=fminf(782,fmaxf(18,a->x+p->vx));
        a->y=fminf(DOCK,fmaxf(0,a->y+p->vy));
        for(int k=0;k<GATES;k++) {
            float dy=a->y-200*(k+1);
            if(fabsf(dy)>52) continue;
            float gap=gate_x(k);
            for(int sign=-1;sign<=1;sign+=2) for(int j=0;j<10;j++) {
                float dx=a->x-(gap+sign*(126+j*68));
                float d=hypotf(dx,dy);
                if(d>=52 || d<.001f) continue;
                a->x+=dx*(52/d-1); a->y+=dy*(52/d-1);
                p->vy=dy<0?-1.5f:1.5f;
                p->bump=9;
            }
        }
        lead=fmaxf(lead,a->y);
        if(!practice) a->score=(int)a->y;
        if(a->y>=DOCK && fabsf(a->x-400)<=67)
            result.winners[result.count++]=i;
    }
    floor_line=fmaxf(floor_line,lead-255);
    for(int i=0;i<4;i++) if(players[i].active && !pilots[i].dead) {
        if(players[i].y<floor_line) { pilots[i].dead=1; players[i].score=0; }
        else alive++;
    }
    if(!alive) for(int i=0;i<4;i++)
        if(players[i].active && players[i].y==lead) result.winners[result.count++]=i;
    if(!practice) time_left=60-flight_time/60;
    if(result.count || !alive || (!practice && !time_left)) {
        if(!result.count) finish_by_score();
        finish_round();
    }
}

static int rocket_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"rocket\":{\"floor\":%.1f,\"gaps\":[",floor_line);
    for(int k=0;k<GATES;k++) n+=snprintf(buf+n,size-n,"%s%.1f",k?",":"",gate_x(k));
    n+=snprintf(buf+n,size-n,"],\"pilots\":[");
    for(int i=0;i<4;i++) {
        Pilot p=pilots[i];
        n+=snprintf(buf+n,size-n,"%s{\"dead\":%d,\"jet\":%d,\"vx\":%.2f,\"bump\":%d}",i?",":"",p.dead,!!p.jet,p.vx,p.bump);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
