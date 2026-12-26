typedef struct {
    float x,y,dx,dy;
    int input,dash,cooldown,air,gate;
} Chaser;
static Chaser chasers[MAX_PLAYERS];
static int carrier, protection, crown_ticks;
static const int pillars[4][2]={{245,175},{555,175},{245,425},{555,425}};

static void crown_init(void) {
    memset(chasers,0,sizeof chasers);
    carrier=-1;
    protection=crown_ticks=0;
    time_left=60;
}

static void crown_input(int i,const char *msg) {
    Chaser *s=&chasers[i];
    float x,y;
    if (sscanf(msg,"x=%f,y=%f",&x,&y)==2 && isfinite(x) && isfinite(y) && fabsf(x)<=1 && fabsf(y)<=1) {
        float norm=fmaxf(1,hypotf(x,y));
        s->x=x/norm; s->y=y/norm; s->input=12;
    } else if (!strcmp(msg,"dash") && !s->cooldown && !s->air) {
        x=s->x; y=s->y;
        if (hypotf(x,y)<.1f) {
            x=(carrier<0?400:players[carrier].x)-players[i].x;
            y=(carrier<0?300:players[carrier].y)-players[i].y;
        }
        float d=hypotf(x,y);
        if (d<.01f) return;
        s->dx=x/d; s->dy=y/d; s->dash=11; s->cooldown=120;
    }
}

static void crown_tick(void) {
    crown_ticks++;
    if (protection) protection--;
    int next=-1;
    float best=carrier<0?40:48;
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        Chaser *s=&chasers[i];
        if (s->cooldown) s->cooldown--;
        if (s->gate) s->gate--;
        if (s->input) s->input--; else s->x=s->y=0;
        float speed=i==carrier?4.1f:4.7f;
        float x=players[i].x+(s->air||s->dash?s->dx*(s->air?8:13):s->x*speed);
        float y=players[i].y+(s->air||s->dash?s->dy*(s->air?8:13):s->y*speed);
        if (s->air) s->air--;
        if (!s->air) {
            for (int j=0;j<4;j++) {
                float dx=x-pillars[j][0],dy=y-pillars[j][1],d=hypotf(dx,dy);
                if (d<63 && d>0) { x+=dx*(63/d-1); y+=dy*(63/d-1); }
            }
            if (!s->gate && hypotf(fabsf(x-400)-323,y-300)<34) {
                x=x<400?680:120; y=300; s->gate=50;
            }
            if (hypotf(x-400,fabsf(y-300)-210)<33) {
                s->dy=y<300?1:-1; s->dx=0; s->air=38; s->dash=0;
            }
        }
        players[i].x=fmaxf(23,fminf(777,x));
        players[i].y=fmaxf(23,fminf(577,y));
    }
    // Evaluate contact after all players have moved; rotate exact distance ties.
    for (int k=0;k<MAX_PLAYERS;k++) {
        int i=(crown_ticks+k)%MAX_PLAYERS;
        Chaser *s=&chasers[i];
        if (players[i].active && !protection && !s->air && i!=carrier &&
            (carrier<0 || (s->dash && !chasers[carrier].air))) {
            float d=hypotf(players[i].x-(carrier<0?400:players[carrier].x),
                           players[i].y-(carrier<0?300:players[carrier].y));
            if (d<best) { best=d; next=i; }
        }
        if (s->dash) s->dash--;
    }
    if (next>=0) { carrier=next; protection=90; chasers[next].dash=0; }
    if (!practice) {
        if (carrier>=0) players[carrier].score++;
        time_left=(3600-crown_ticks+59)/60;
        if (!time_left) { finish_by_score(); finish_round(); }
    }
}

static int crown_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"crown\":{\"owner\":%d,\"shield\":%d,\"chasers\":[",carrier,protection);
    for (int i=0;i<MAX_PLAYERS;i++) {
        Chaser *s=&chasers[i];
        n+=snprintf(buf+n,size-n,"%s{\"dash\":%d,\"cool\":%d,\"air\":%d,\"gate\":%d}",i?",":"",s->dash,s->cooldown,s->air,s->gate);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
