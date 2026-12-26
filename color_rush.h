// The last stick position expires after 10 ticks if the phone stops sending.
static void rush_input(int id, const char *payload) {
    float x,y;
    if (sscanf(payload,"x=%f,y=%f",&x,&y)!=2 || !isfinite(x) || !isfinite(y)
            || fabsf(x)>1 || fabsf(y)>1) return;
    float length=fmaxf(1,hypotf(x,y));
    rush.dx[id]=x/length;
    rush.dy[id]=y/length;
    rush.input[id]=10;
}

static void rush_tick(void) {
    unsigned claims[RUSH_SIZE]={0};
    ++rush.ticks;
    time_left=practice ? RUSH_SECONDS : (RUSH_SECONDS*60-rush.ticks+59)/60;
    // One pickup every seven seconds. Positive boost ticks mean speed, negative mean wide brush.
    if (rush.ticks%420==180) {
        rush.pickup=(1+rand()%(RUSH_ROWS-2))*RUSH_COLS+1+rand()%(RUSH_COLS-2);
        rush.kind=rand()%2 ? 1 : -1;
    }
    unsigned collecting=0;
    for (int i=0;i<MAX_PLAYERS;i++) {
        Player *p=&players[i];
        if (!p->active) continue;
        if (rush.input[i]>0) {
            --rush.input[i];
            float speed=rush.boost[i]>0 ? 6.5f : 4.25f;
            p->x=fminf(780,fmaxf(20,p->x+speed*rush.dx[i]));
            p->y=fminf(580,fmaxf(20,p->y+speed*rush.dy[i]));
        }
        int col=(int)p->x/50, row=(int)p->y/50;
        int k=row*RUSH_COLS+col;
        unsigned bit=1u<<i;
        if (k==rush.pickup) collecting|=bit;
        claims[k]|=bit;
        if (rush.boost[i]<0) {
            if (col>0) claims[k-1]|=bit;
            if (col<RUSH_COLS-1) claims[k+1]|=bit;
            if (row>0) claims[k-RUSH_COLS]|=bit;
            if (row<RUSH_ROWS-1) claims[k+RUSH_COLS]|=bit;
        }
        rush.boost[i]+=(rush.boost[i]<0)-(rush.boost[i]>0);
    }
    for (int i=0;i<MAX_PLAYERS;i++) {
        if (collecting==(1u<<i)) {
            rush.boost[i]=rush.kind*240;
            rush.pickup=-1;
        }
        players[i].score=0;
    }
    for (int k=0;k<RUSH_SIZE;k++) {
        // Contested tiles keep their previous owner.
        for (int i=0;i<MAX_PLAYERS;i++)
            if (claims[k]==(1u<<i)) rush.cells[k]='0'+i;
        if (rush.cells[k]!='.') players[rush.cells[k]-'0'].score++;
    }
    if (!time_left) {
        finish_by_score();
        finish_round();
    }
}
