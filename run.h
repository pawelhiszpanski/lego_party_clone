// Three 640-unit straights connected by two 190-unit bends.
enum { RUN_END=2300, RUN_JUMP=44 };
typedef struct {
    float distance, lane, steer;
    int input, queued, jump, stun, guard, boost, pad;
} Sprinter;
static Sprinter sprinters[MAX_PLAYERS];
static int run_ticks;

static void run_place(int i) {
    Sprinter *s=&sprinters[i];
    int row=(int)s->distance/830;
    float d=s->distance-830*row;
    players[i].x=row==1?720-fminf(d,640):80+fminf(d,640);
    players[i].y=110+190*row+fmaxf(0,d-640)+s->lane;
    players[i].score=(int)s->distance;
}

static void run_init(void) {
    run_ticks=0;
    time_left=45;
    for (int i=0;i<MAX_PLAYERS;i++) {
        sprinters[i]=(Sprinter){.lane=(i-1.5f)*34,.pad=-1};
        run_place(i);
    }
}

static void run_input(int i,const char *msg) {
    Sprinter *s=&sprinters[i];
    if (!strcmp(msg,"jump")) { s->queued=9; return; }
    float x,y;
    if (sscanf(msg,"x=%f,y=%f",&x,&y)==2 && isfinite(y) && fabsf(y)<=1) {
        s->steer=y;
        s->input=12;
    }
}

static void run_tick(void) {
    time_left=(2700-++run_ticks+59)/60;
    int done=!practice && !time_left;
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        Sprinter *s=&sprinters[i];
        if (s->input) s->input--; else s->steer=0;
        if (s->guard) s->guard--;
        if (s->jump) s->jump--;
        if (s->queued) s->queued--;
        if (s->stun) { s->stun--; continue; }
        if (s->queued && !s->jump) { s->jump=RUN_JUMP; s->queued=0; }
        int row=(int)s->distance/830;
        float d=s->distance-row*830, lane=s->lane+s->steer*3.4f;
        float angle=run_ticks*.044f+row;
        float dx=d-320;
        if (!s->jump && hypotf(dx,lane)<70) lane-=dx*.044f*(row==1?-1:1);
        s->lane=lane=fmaxf(-52,fminf(52,lane));
        if (s->pad!=row && fabsf(d-222)<19 && fabsf(lane-(row==1?38:-38))<20 && !s->jump) {
            s->pad=row;
            s->boost=52;
        }
        int low=s->jump<6 || s->jump>38;
        int hammer=fabsf(d-120)<25 && fabsf(lane-52*sinf(run_ticks*.058f+row*2))<30;
        int sweep=hypotf(dx,lane)<72 && fabsf(lane*cosf(angle)+dx*(row==1?-1:1)*sinf(angle))<16;
        if (!s->guard && ((hammer && (s->jump<12 || s->jump>32)) ||
                          (low && (sweep || fabsf(d-512)<13)))) {
            s->stun=46;
            s->guard=154;
            s->jump=s->boost=0;
            s->distance-=20;
        } else {
            s->distance=fminf(RUN_END,s->distance+(s->boost?2.65f:1.65f));
            if (s->boost) s->boost--;
        }
        run_place(i);
        if (players[i].score==RUN_END) done=1;
    }
    if (done) { finish_by_score(); finish_round(); }
}

static int run_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"run\":{\"ticks\":%d,\"runners\":[",run_ticks);
    for (int i=0;i<MAX_PLAYERS;i++) {
        Sprinter *s=&sprinters[i];
        n+=snprintf(buf+n,size-n,"%s{\"jump\":%d,\"stun\":%d,\"guard\":%d,\"boost\":%d}",
            i?",":"",s->jump,s->stun,s->guard,s->boost);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
