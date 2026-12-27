enum { AIM_ICE, SLIDE_ICE, LAND_ICE };
typedef struct { int x,y,value; } IceZone;
typedef struct { float dx,dy,vx,vy; int power,locked,award; } Skater;
static IceZone zones[12];
static Skater skaters[MAX_PLAYERS];
static int ice_turn, ice_mode, ice_ticks, ice_hits;

static int ice_power(int tick) { return 100-abs(tick%120-60)*90/60; }

static void ice_setup(int turn) {
    ice_turn=turn;
    ice_mode=AIM_ICE;
    ice_ticks=0;
    for (int k=0;k<12;k++) {
        zones[k]=(IceZone){60+200*(k%4)+rand()%81,60+200*(k/4)+rand()%81,k==11?5:k};
        // Leave the starting corners clear of zone labels.
        if (k%4==0) zones[k].x=145+rand()%30;
        if (k%4==3) zones[k].x=626+rand()%30;
        int j=rand()%(k+1), temp=zones[j].value;
        zones[j].value=zones[k].value;
        zones[k].value=temp;
    }
    for (int i=0;i<MAX_PLAYERS;i++) {
        if(turn==1) {
            players[i].x=START_X[i];
            players[i].y=START_Y[i];
        }
        skaters[i]=(Skater){.dx=i%2?-.8f:.8f,.dy=i<2?.6f:-.6f,.power=10};
    }
}

static void ice_init(void) { ice_hits=0; ice_setup(1); }

static void ice_input(int i,const char *msg) {
    Skater *s=&skaters[i];
    if (ice_mode!=AIM_ICE || s->locked) return;
    float x,y;
    int tick,turn;
    if (sscanf(msg,"x=%f,y=%f",&x,&y)==2 && isfinite(x) && isfinite(y) && fabsf(x)<=1 && fabsf(y)<=1) {
        float d=hypotf(x,y);
        if (d>.05f) { s->dx=x/d; s->dy=y/d; }
    } else if (sscanf(msg,"lock=%d,%d",&turn,&tick)==2 && turn==ice_turn &&
               tick>=0 && tick<=ice_ticks && tick>=ice_ticks-15) {
        // Use the sample visible on the phone, allowing for network latency.
        s->power=ice_power(tick);
        s->locked=1;
    }
}

static int ice_points(float x,float y) {
    float best=1e9f;
    int points=0;
    for (int k=0;k<12;k++) {
        float dx=x-zones[k].x,dy=y-zones[k].y,d=dx*dx+dy*dy;
        if (d<best) { best=d; points=zones[k].value; }
    }
    return points;
}

static void ice_wall(float *pos,float *speed,float limit) {
    if (*pos<24 || *pos>limit-24) {
        *pos=fmaxf(24,fminf(limit-24,*pos));
        if ((*pos==24 && *speed<0) || (*pos>24 && *speed>0)) {
            *speed*=-.88f;
            ice_hits++;
        }
    }
}

static void ice_collide(int i,int j) {
    float x=players[j].x-players[i].x,y=players[j].y-players[i].y,d=hypotf(x,y);
    if (d>=48) return;
    float nx=d?x/d:1,ny=d?y/d:0,shift=(48-d)*.5f;
    players[i].x-=nx*shift; players[i].y-=ny*shift;
    players[j].x+=nx*shift; players[j].y+=ny*shift;
    Skater *a=&skaters[i],*b=&skaters[j];
    float impulse=.97f*((a->vx-b->vx)*nx+(a->vy-b->vy)*ny);
    if (impulse<=0) return;
    a->vx-=nx*impulse; a->vy-=ny*impulse;
    b->vx+=nx*impulse; b->vy+=ny*impulse;
    ice_hits++;
}

static void ice_tick(void) {
    ice_ticks++;
    if (ice_mode==AIM_ICE) {
        int waiting=0;
        for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active && !skaters[i].locked) {
            skaters[i].power=ice_power(ice_ticks);
            waiting++;
        }
        if (waiting) return;
        for (int i=0;i<MAX_PLAYERS;i++) {
            Skater *s=&skaters[i];
            float speed=1+s->power*.19f;
            s->vx=s->dx*speed; s->vy=s->dy*speed;
        }
        ice_ticks=0;
        ice_mode=SLIDE_ICE;
        return;
    }
    if (ice_mode==LAND_ICE) {
        if (ice_ticks<108) return;
        if (ice_turn<3) ice_setup(ice_turn+1);
        else { finish_by_score(); finish_round(); }
        return;
    }
    int moving=0;
    for (int step=0;step<2;step++) {
        for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
            players[i].x+=skaters[i].vx*.5f;
            players[i].y+=skaters[i].vy*.5f;
        }
        for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active)
            for (int j=i+1;j<MAX_PLAYERS;j++) if (players[j].active) ice_collide(i,j);
        for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
            ice_wall(&players[i].x,&skaters[i].vx,800);
            ice_wall(&players[i].y,&skaters[i].vy,600);
        }
    }
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        Skater *s=&skaters[i];
        s->vx*=.982f; s->vy*=.982f;
        if (hypotf(s->vx,s->vy)>.24f) moving=1;
        else s->vx=s->vy=0;
    }
    if (moving) return;
    ice_mode=LAND_ICE;
    ice_ticks=0;
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        skaters[i].award=ice_points(players[i].x,players[i].y);
        if (!practice) players[i].score+=skaters[i].award;
    }
}

static int ice_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"ice\":{\"turn\":%d,\"mode\":%d,\"ticks\":%d,\"hits\":%d,\"zones\":[",ice_turn,ice_mode,ice_ticks,ice_hits);
    for (int k=0;k<12;k++)
        n+=snprintf(buf+n,size-n,"%s[%d,%d,%d]",k?",":"",zones[k].x,zones[k].y,zones[k].value);
    n+=snprintf(buf+n,size-n,"],\"skaters\":[");
    for (int i=0;i<MAX_PLAYERS;i++) {
        Skater *s=&skaters[i];
        n+=snprintf(buf+n,size-n,"%s{\"dx\":%.4f,\"dy\":%.4f,\"power\":%d,\"locked\":%d,\"award\":%d}",
            i?",":"",s->dx,s->dy,s->power,s->locked,s->award);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
