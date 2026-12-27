// Bricks 1-4 are standard colors. Gold (5) adds three height units.
enum { GOLD_BRICK=5, SUPPLY=8, BRICKS=SUPPLY+MAX_PLAYERS+1, MISSILE=6 };
typedef struct { float x,y; int kind, timer; } Brick;
typedef struct {
    float x,y,dx,dy;
    int input, carry, grab, dash, cooldown, stun, guard, lock, count;
    int flight, victim;
    float launch_x,launch_y;
    char stack[129];
} Builder;
static Brick bricks[BRICKS];
static Builder builders[MAX_PLAYERS];
static int tower_ticks;

static int brick_height(int kind) { return kind==GOLD_BRICK?3:1; }

static void supply_brick(int k) {
    bricks[k]=(Brick){270+85*(k%4)+rand()%17,225+130*(k/4)+rand()%21,
                      rand()%6==0?GOLD_BRICK:1+rand()%4,0};
}

static void tower_init(void) {
    tower_ticks=0;
    time_left=60;
    memset(builders,0,sizeof builders);
    memset(bricks,0,sizeof bricks);
    for (int k=0;k<SUPPLY;k++) supply_brick(k);
    bricks[rand()%SUPPLY].kind=GOLD_BRICK;
    for (int i=0;i<MAX_PLAYERS;i++) {
        builders[i].dx=i%2?-.8f:.8f;
        builders[i].dy=i<2?.6f:-.6f;
    }
}

static int tower_target(int i) {
    Builder *b=&builders[i];
    int target=-1;
    float best=-2;
    for(int j=0;j<MAX_PLAYERS;j++) if(j!=i && players[j].active && builders[j].count) {
        float x=START_X[j]-players[i].x, y=START_Y[j]-players[i].y;
        float dot=(x*b->dx+y*b->dy)/fmaxf(1,hypotf(x,y));
        if(dot>best) { best=dot; target=j; }
    }
    return target;
}

static void tower_input(int i,const char *msg) {
    Builder *b=&builders[i];
    if (b->stun) return;
    if (!strcmp(msg,"fire") && b->carry==MISSILE && !b->flight) {
        int target=tower_target(i);
        if(target<0) return;
        b->victim=target;
        b->launch_x=players[i].x;
        b->launch_y=players[i].y;
        b->flight=30;
        b->carry=0;
        return;
    }
    if (!strcmp(msg,"grab")) { if (!b->carry) b->grab=12; return; }
    if (!strcmp(msg,"dash")) {
        if (!b->cooldown) { b->dash=11; b->cooldown=150; }
        return;
    }
    float x,y;
    if (sscanf(msg,"x=%f,y=%f",&x,&y)!=2 || !isfinite(x) || !isfinite(y)
            || fabsf(x)>1 || fabsf(y)>1) return;
    float d=hypotf(x,y);
    b->input=10;
    b->x=x/fmaxf(1,d); b->y=y/fmaxf(1,d);
    if (!b->dash && d>.1f) { b->dx=x/d; b->dy=y/d; }
}

static int at_base(int i,int base) {
    return hypotf(players[i].x-START_X[base],players[i].y-START_Y[base])<=69;
}

static void tower_grab(int i) {
    Builder *b=&builders[i];
    int nearest=-1;
    float best=56;
    for (int k=0;k<BRICKS;k++) if (bricks[k].kind) {
        float d=hypotf(players[i].x-bricks[k].x,players[i].y-bricks[k].y);
        if (d<best) { best=d; nearest=k; }
    }
    if (nearest>=0) {
        b->carry=bricks[nearest].kind;
        bricks[nearest].kind=0;
        bricks[nearest].timer=45;
    } else for (int j=0;j<MAX_PLAYERS;j++) {
        Builder *other=&builders[j];
        if (i==j || !players[j].active || !other->count || other->lock || !at_base(i,j)) continue;
        b->carry=other->stack[--other->count]-'0';
        other->stack[other->count]=0;
        players[j].score-=brick_height(b->carry);
        other->lock=120;
        break;
    }
    if (b->carry) b->grab=0;
}

static void tower_tick(void) {
    ++tower_ticks;
    time_left=practice ? 60 : (3600-tower_ticks+59)/60;
    for (int k=0;k<BRICKS;k++) if (bricks[k].timer && !--bricks[k].timer) {
        if (k<SUPPLY) supply_brick(k);
        else bricks[k].kind=0;
    }
    if(tower_ticks%900==600) bricks[BRICKS-1]=(Brick){400,300,MISSILE,840};
    unsigned hits=0;
    for (int i=0;i<MAX_PLAYERS;i++) {
        Builder *b=&builders[i];
        if (b->flight && !--b->flight) {
            Builder *victim=&builders[b->victim];
            for(int j=0;j<5 && victim->count;j++) {
                int kind=victim->stack[--victim->count]-'0';
                victim->stack[victim->count]=0;
                players[b->victim].score-=brick_height(kind);
            }
        }
        if (b->lock) b->lock--;
        if (b->cooldown) b->cooldown--;
        if (b->guard) b->guard--;
        if (b->stun) { b->stun--; continue; }
        if (!players[i].active) continue;
        if (b->input) --b->input;
        else b->x=b->y=0;
        players[i].x=fminf(780,fmaxf(20,players[i].x+(b->dash?11*b->dx:4.7f*b->x)));
        players[i].y=fminf(580,fmaxf(20,players[i].y+(b->dash?11*b->dy:4.7f*b->y)));
    }
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active && builders[i].dash) {
        builders[i].dash--;
        for (int j=0;j<MAX_PLAYERS;j++) if (j!=i && players[j].active && !builders[j].guard &&
            hypotf(players[i].x-players[j].x,players[i].y-players[j].y)<46) hits|=1u<<j;
    }
    // Rotate priority when multiple players reach the same brick together.
    for (int k=0;k<MAX_PLAYERS;k++) {
        int i=(tower_ticks+k)%MAX_PLAYERS;
        if (!players[i].active) continue;
        Builder *b=&builders[i];
        if (hits&(1u<<i)) {
            b->stun=33; b->guard=90; b->dash=b->input=b->grab=0;
            if (b->carry==MISSILE) bricks[SUPPLY+i]=(Brick){players[i].x,players[i].y,b->carry,360};
            b->carry=0;
        }
        if (b->stun) continue;
        if (b->grab && !b->carry) { b->grab--; tower_grab(i); }
        if (b->carry && b->carry!=MISSILE && at_base(i,i) && b->count<128) {
            b->stack[b->count++]='0'+b->carry;
            players[i].score+=brick_height(b->carry);
            b->carry=0;
        }
    }
    if (!time_left) { finish_by_score(); finish_round(); }
}

static int tower_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"tower\":{\"bricks\":[");
    for (int k=0;k<BRICKS;k++)
        n+=snprintf(buf+n,size-n,"%s{\"x\":%.0f,\"y\":%.0f,\"kind\":%d}",k?",":"",bricks[k].x,bricks[k].y,bricks[k].kind);
    n+=snprintf(buf+n,size-n,"],\"builders\":[");
    for (int i=0;i<MAX_PLAYERS;i++) {
        Builder *b=&builders[i];
        n+=snprintf(buf+n,size-n,"%s{\"x\":%d,\"y\":%d,\"stack\":\"%s\",\"carry\":%d,\"dash\":%d,\"cooldown\":%d,\"stun\":%d,\"lock\":%d,\"aim\":%d,\"flight\":%d,\"victim\":%d,\"launch\":{\"x\":%.1f,\"y\":%.1f}}",
            i?",":"",START_X[i],START_Y[i],b->stack,b->carry,b->dash,b->cooldown,b->stun,b->lock,b->carry==MISSILE?tower_target(i):-1,b->flight,b->victim,b->launch_x,b->launch_y);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
