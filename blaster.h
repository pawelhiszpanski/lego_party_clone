// Cover coordinates in the same 800 x 600 space as player positions.
static const int cover[][3]={
    {205,100,43},{595,100,43},
    {80,220,43},{720,220,43},
    {400,300,61},
    {80,380,43},{720,380,43},
    {205,500,43},{595,500,43}
};
enum { COVER_COUNT=sizeof cover/sizeof cover[0] };
typedef struct {
    int hp, out, shield, dodge, cooldown, reload, beam, hit, aim, input, fire;
    float x,y,dx,dy,from_x,from_y,to_x,to_y;
} Gunner;
static Gunner guns[MAX_PLAYERS];
static int battle_ticks;

static void blaster_init(void) {
    battle_ticks=0;
    time_left=60;
    for (int i=0;i<MAX_PLAYERS;i++)
        guns[i]=(Gunner){.hp=4,.aim=-1,.dx=i%2?-1:1};
}

static void blaster_input(int i,const char *msg) {
    Gunner *g=&guns[i];
    if (g->out) return;
    if (!strcmp(msg,"fire")) { g->fire=9; return; }
    if (!strcmp(msg,"stop")) { if (g->fire>1) g->fire=1; return; }
    if (!strcmp(msg,"dodge")) {
        if (!g->cooldown) { g->cooldown=120; g->dodge=12; }
        return;
    }
    float x,y;
    if (sscanf(msg,"x=%f,y=%f",&x,&y)!=2 || !isfinite(x) || !isfinite(y)
        || fabsf(x)>1 || fabsf(y)>1) return;
    float d=hypotf(x,y);
    g->input=10;
    g->x=x/fmaxf(1,d); g->y=y/fmaxf(1,d);
    if (d>.1f && !g->dodge) { g->dx=x/d; g->dy=y/d; }
}

static int clear_shot(Player a,Player b) {
    float x=b.x-a.x,y=b.y-a.y;
    for (int k=0;k<COVER_COUNT;k++) {
        float u=cover[k][0]-a.x,v=cover[k][1]-a.y;
        float t=fmaxf(0,fminf(1,(u*x+v*y)/fmaxf(1,x*x+y*y)));
        if (hypotf(u-t*x,v-t*y)<=cover[k][2]) return 0;
    }
    return 1;
}

static void gunner_move(int i) {
    Gunner *g=&guns[i];
    Player *p=&players[i];
    if (g->out) {
        if (!--g->out) {
            p->x=START_X[i]; p->y=START_Y[i];
            g->hp=4; g->shield=90;
        }
        return;
    }
    if (g->input) --g->input;
    else g->x=g->y=0;
    p->x+=g->dodge?10*g->dx:4.2f*g->x;
    p->y+=g->dodge?10*g->dy:4.2f*g->y;
    p->x=fminf(780,fmaxf(20,p->x));
    p->y=fminf(580,fmaxf(20,p->y));
    for (int k=0;k<COVER_COUNT;k++) {
        float x=p->x-cover[k][0],y=p->y-cover[k][1],r=cover[k][2]+21;
        float d=hypotf(x,y);
        if (d<r) {
            p->x=cover[k][0]+(d?x/d:1)*r;
            p->y=cover[k][1]+(d?y/d:0)*r;
        }
    }
}

static void blaster_tick(void) {
    ++battle_ticks;
    time_left=practice ? 60 : (3600-battle_ticks+59)/60;
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) gunner_move(i);
    // Acquire all targets before applying damage so simultaneous KOs count.
    int shots[MAX_PLAYERS]={0};
    for (int i=0;i<MAX_PLAYERS;i++) {
        Gunner *g=&guns[i];
        g->aim=-1;
        if (!players[i].active || g->out || g->dodge) continue;
        float best=1100;
        for (int j=0;j<MAX_PLAYERS;j++) {
            if (i==j || !players[j].active || guns[j].out || guns[j].shield || guns[j].dodge) continue;
            float d=hypotf(players[i].x-players[j].x,players[i].y-players[j].y);
            if (d<best && clear_shot(players[i],players[j])) { best=d; g->aim=j; }
        }
        if (g->aim>=0 && g->fire && !g->reload) {
            shots[i]=1;
            g->beam=8; g->reload=23;
            g->from_x=players[i].x; g->from_y=players[i].y;
            g->to_x=players[g->aim].x; g->to_y=players[g->aim].y;
        }
    }
    for (int i=0;i<MAX_PLAYERS;i++) if (shots[i]) {
        Gunner *g=&guns[i], *v=&guns[g->aim];
        g->shield=0;
        if (!v->hp) continue;
        v->hit=10;
        if (--v->hp==0) {
            players[i].score++;
            v->out=91; v->fire=v->input=v->cooldown=0;
        }
    }
    for (int i=0;i<MAX_PLAYERS;i++) {
        Gunner *g=&guns[i];
        if (g->shield) g->shield--;
        if (g->dodge) g->dodge--;
        if (g->cooldown) g->cooldown--;
        if (g->reload) g->reload--;
        if (g->fire) g->fire--;
        if (g->hit) g->hit--;
        if (g->beam) g->beam--;
    }
    if (!time_left) { finish_by_score(); finish_round(); }
}

static int blaster_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"battle\":{\"cover\":[");
    for (int k=0;k<COVER_COUNT;k++)
        n+=snprintf(buf+n,size-n,"%s[%d,%d,%d]",k?",":"",cover[k][0],cover[k][1],cover[k][2]);
    n+=snprintf(buf+n,size-n,"],\"guns\":[");
    for (int i=0;i<MAX_PLAYERS;i++) {
        Gunner g=guns[i];
        n+=snprintf(buf+n,size-n,"%s{\"hp\":%d,\"out\":%d,\"shield\":%d,\"dodge\":%d,\"cooldown\":%d,"
            "\"aim\":%d,\"beam\":%d,\"hit\":%d,\"ray\":[%.0f,%.0f,%.0f,%.0f]}",
            i?",":"",g.hp,g.out,g.shield,g.dodge,g.cooldown,g.aim,g.beam,g.hit,g.from_x,g.from_y,g.to_x,g.to_y);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
