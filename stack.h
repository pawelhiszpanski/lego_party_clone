// The last 12 floors are the visible part of each building.
enum { STACK_ROWS=12, STACK_TIME=45 };
typedef struct { int x,z,w,d; } Slab;
typedef struct {
    Slab rows[STACK_ROWS];
    int height, side, travel, cooldown, feedback;
} Skyline;
static Skyline skylines[MAX_PLAYERS];
static int stack_ticks;

static void stack_init(void) {
    memset(skylines,0,sizeof skylines);
    for (int i=0;i<MAX_PLAYERS;i++) skylines[i].rows[0]=(Slab){0,0,100,100};
    stack_ticks=0;
    time_left=STACK_TIME;
}

static int stack_offset(const Skyline *s) {
    int delta=abs(s->travel-240)-120;
    return s->side<2 ? -delta : delta;
}

static void stack_place(int i) {
    Skyline *s=&skylines[i];
    if (s->cooldown) return;
    Slab next=s->rows[s->height%STACK_ROWS];
    int *width=s->side%2 ? &next.d : &next.w;
    int *center=s->side%2 ? &next.z : &next.x;
    int delta=stack_offset(s);
    s->feedback=-1;
    if (abs(delta)<*width) {
        if (abs(delta)<=7) {
            s->feedback=2;
            *width+=fmin(8,100-*width);
            *center=fmax((*width-100)/2,fmin((100-*width)/2,*center));
        } else {
            s->feedback=1;
            int cut=fmin(abs(delta),*width-24);
            *center+=(delta<0 ? -cut : cut)/2;
            *width-=cut;
        }
        s->rows[++s->height%STACK_ROWS]=next;
        if (!practice) players[i].score=s->height;
        s->side=(s->side+1)%4;
    }
    s->cooldown=s->feedback<0 ? 32 : 12;
    s->travel=0;
}

static void stack_tick(void) {
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        Skyline *s=&skylines[i];
        if (s->cooldown) s->cooldown--;
        else s->travel=(s->travel+3+(s->height<24?s->height/6:4))%480;
    }
    if (!practice) {
        time_left=STACK_TIME-(++stack_ticks)/60;
        if (!time_left) { finish_by_score(); finish_round(); }
    }
}

static int stack_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"stack\":[");
    for (int i=0;i<MAX_PLAYERS;i++) {
        Skyline *s=&skylines[i];
        n+=snprintf(buf+n,size-n,"%s{\"height\":%d,\"side\":%d,\"offset\":%d,\"cool\":%d,\"hit\":%d,\"rows\":[",
            i?",":"",s->height,s->side,stack_offset(s),s->cooldown,s->feedback);
        int start=s->height>=STACK_ROWS?s->height-STACK_ROWS+1:0;
        for (int k=start;k<=s->height;k++) {
            Slab b=s->rows[k%STACK_ROWS];
            n+=snprintf(buf+n,size-n,"%s[%d,%d,%d,%d]",k==start?"":",",b.x,b.z,b.w,b.d);
        }
        n+=snprintf(buf+n,size-n,"]}");
    }
    return n+snprintf(buf+n,size-n,"]");
}
