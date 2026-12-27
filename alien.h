enum { FLOCK=13, GOLD_COW=12 };
typedef struct { float x,y,angle; int kind,owner,wait; } Animal;
typedef struct { float x,y,vx,vy; int input,beam,stun,target,lift,bonus,flash; } Saucer;
static Animal herd[FLOCK];
static Saucer craft[4];
static int farm_ticks;
static const int lift_time[]={38,63,88,119},price[]={1,2,3,7};

static void spawn_animal(int k) {
    Animal *a=herd+k;
    a->x=k==GOLD_COW?400:105+195*(k%4)+rand()%71-35;
    a->y=k==GOLD_COW?300:115+180*(k/4)+rand()%71-35;
    a->angle=(rand()%628)*.01f;
    a->kind=k==GOLD_COW?3:k%3;
    a->owner=-1;
    a->wait=0;
}

static void alien_init(void) {
    memset(craft,0,sizeof craft);
    for(int i=0;i<4;i++) {
        craft[i].target=-1;
        players[i].x=START_X[i]; players[i].y=START_Y[i];
    }
    for(int k=0;k<FLOCK;k++) spawn_animal(k);
    herd[GOLD_COW].wait=720;
    farm_ticks=0; time_left=45;
}

static void alien_input(int i,const char *msg) {
    Saucer *s=craft+i;
    float x,y;
    if(sscanf(msg,"x=%f,y=%f",&x,&y)==2 && isfinite(x) && isfinite(y) && fabsf(x)<=1 && fabsf(y)<=1) {
        float norm=fmaxf(1,hypotf(x,y));
        s->x=x/norm; s->y=y/norm; s->input=14;
    } else if(!strcmp(msg,"beam=1")) s->beam=18;
    else if(!strcmp(msg,"beam=0")) s->beam=0;
}

static void release_animal(Saucer *s) {
    if(s->target>=0) herd[s->target].owner=-1;
    s->target=-1; s->lift=0;
}

static void ram(int i,int j) {
    Player *a=players+i,*b=players+j;
    Saucer *p=craft+i,*q=craft+j;
    float x=a->x-b->x,y=a->y-b->y,d=hypotf(x,y);
    if(d>=71) return;
    x=d>0?x/d:1; y=d>0?y/d:0;
    float push=(71-d)*.5f;
    a->x+=x*push; a->y+=y*push;
    b->x-=x*push; b->y-=y*push;
    float speed=(p->vx-q->vx)*x+(p->vy-q->vy)*y;
    if(speed>=0 || p->stun || q->stun) return;
    float force=4-speed*.72f;
    p->vx+=force*x; p->vy+=force*y;
    q->vx-=force*x; q->vy-=force*y;
    p->stun=q->stun=19;
    release_animal(p);
    release_animal(q);
}

static void alien_tick(void) {
    farm_ticks++;
    for(int k=0;k<FLOCK;k++) {
        Animal *a=herd+k;
        if(a->wait) { if(!--a->wait) spawn_animal(k); continue; }
        if(a->owner>=0) continue;
        if((farm_ticks+k*37)%95==0) a->angle+=(rand()%301-150)*.01f;
        float speed=a->kind==0?1.18f:.72f;
        a->x+=cosf(a->angle)*speed; a->y+=sinf(a->angle)*speed;
        if(a->x<48 || a->x>752) a->angle=3.141593f-a->angle;
        if(a->y<48 || a->y>552) a->angle=-a->angle;
        a->x=fminf(752,fmaxf(48,a->x)); a->y=fminf(552,fmaxf(48,a->y));
    }
    for(int i=0;i<4;i++) {
        Saucer *s=craft+i;
        if(!players[i].active) { release_animal(s); continue; }
        if(s->flash) s->flash--;
        if(s->input) s->input--; else s->x=s->y=0;
        if(s->beam) s->beam--;
        if(s->stun) { s->stun--; s->vx*=.88f; s->vy*=.88f; }
        else {
            float v=s->target>=0?2.3f:5.7f;
            s->vx+=(s->x*v-s->vx)*.27f; s->vy+=(s->y*v-s->vy)*.27f;
        }
        players[i].x+=s->vx; players[i].y+=s->vy;
        for(int j=0;j<i;j++) if(players[j].active) ram(i,j);
    }
    for(int turn=0;turn<4;turn++) {
        int i=(turn+farm_ticks)%4;
        if(!players[i].active) continue;
        Player *p=players+i;
        Saucer *s=craft+i;
        p->x=fmaxf(35,fminf(765,p->x)); p->y=fmaxf(35,fminf(565,p->y));
        if(!s->beam || s->stun) { release_animal(s); continue; }
        if(s->target<0) {
            float best=62;
            for(int k=0;k<FLOCK;k++) {
                Animal *a=herd+k;
                if(a->wait || a->owner>=0) continue;
                float d=hypotf(a->x-p->x,a->y-p->y);
                if(d<best) { s->target=k; best=d; }
            }
        }
        if(s->target<0) continue;
        Animal *a=herd+s->target;
        if(hypotf(a->x-p->x,a->y-p->y)>78) { release_animal(s); continue; }
        a->owner=i;
        if(++s->lift>=lift_time[a->kind]) {
            s->bonus=price[a->kind]; s->flash=38;
            if(!practice) p->score+=s->bonus;
            a->wait=a->kind==3?840:125;
            release_animal(s);
        }
    }
    if(!practice) time_left=45-farm_ticks/60;
    if(!time_left && !practice) { finish_by_score(); finish_round(); }
}

static int alien_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"alien\":{\"craft\":[");
    for(int i=0;i<4;i++) {
        Saucer s=craft[i];
        int progress=s.target<0?0:100*s.lift/lift_time[herd[s.target].kind];
        n+=snprintf(buf+n,size-n,"%s{\"beam\":%d,\"stun\":%d,\"progress\":%d,\"bonus\":%d,\"flash\":%d}",
            i?",":"",s.beam && !s.stun,s.stun,progress,s.bonus,s.flash);
    }
    n+=snprintf(buf+n,size-n,"],\"animals\":[");
    for(int k=0;k<FLOCK;k++) {
        Animal a=herd[k];
        n+=snprintf(buf+n,size-n,"%s{\"x\":%.1f,\"y\":%.1f,\"angle\":%.2f,\"kind\":%d,\"owner\":%d,\"wait\":%d}",
            k?",":"",a.x,a.y,a.angle,a.kind,a.owner,a.wait);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
