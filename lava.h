enum { SUMMIT=36 };
typedef struct {
    float x,h,vy,stick;
    int input,ground,buffer,grace,high,boost,dead,best;
} Climber;
static Climber climbers[MAX_PLAYERS];
static int ledges[SUMMIT+1], lava_ticks;
static float magma;

static int lava_bonus(int k) { return k>0 && k<SUMMIT && k%4==0 ? (k%8?1:2) : 0; }

static void lava_init(void) {
    ledges[0]=120;
    for (int k=1;k<=SUMMIT;k++) {
        int dx=58+rand()%44;
        int dir=ledges[k-1]<120?1:-1;
        ledges[k]=ledges[k-1]+dir*dx;
        ledges[k]=ledges[k]<48?48:ledges[k]>192?192:ledges[k];
    }
    for (int i=0;i<MAX_PLAYERS;i++) climbers[i]=(Climber){.x=120,.grace=6};
    lava_ticks=0;
    magma=-145;
}

static void lava_input(int i,const char *msg) {
    Climber *s=&climbers[i];
    float x;
    if (s->dead) return;
    if (!strcmp(msg,"jump")) s->buffer=10;
    else if (sscanf(msg,"x=%f",&x)==1 && isfinite(x) && fabsf(x)<=1) {
        s->stick=x;
        s->input=12;
    }
}

static void lava_tick(void) {
    magma+=.65f+.0011f*++lava_ticks;
    int alive=0,last=-1;
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active && !climbers[i].dead) {
        Climber *s=&climbers[i];
        if (s->input) s->input--; else s->stick=0;
        if (s->boost) s->boost--;
        if (s->buffer && s->grace) {
            s->vy=s->high?11.5f:8.5f;
            s->high=s->grace=s->buffer=0;
            s->ground=-1;
        }
        if (s->buffer) s->buffer--;
        s->x=fminf(228,fmaxf(12,s->x+s->stick*(s->boost?5.8f:4.2f)));
        if (s->ground>=0 && fabsf(s->x-ledges[s->ground])>48) s->ground=-1;
        if (s->ground<0) {
            if (s->grace) s->grace--;
            float old=s->h;
            s->vy-=.32f;
            s->h+=s->vy;
            int k=(int)floorf(old/80);
            if (k>=0 && k<=SUMMIT && s->vy<=0 && s->h<=k*80 && fabsf(s->x-ledges[k])<=48) {
                s->ground=k; s->grace=6; s->vy=0; s->h=k*80;
                if (k>s->best) {
                    s->best=k;
                    if (!practice) players[i].score=k;
                    if (lava_bonus(k)==1) s->high=1;
                    if (lava_bonus(k)==2) s->boost=240;
                }
            }
        }
        if (s->h<=magma) { s->dead=1; continue; }
        alive++; last=i;
        if (s->best==SUMMIT) result.winners[result.count++]=i;
    }
    if (!result.count && alive>1) return;
    if (!result.count && alive==1) result.winners[result.count++]=last;
    if (!result.count) finish_by_score();
    finish_round();
}

static int lava_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"lava\":{\"height\":%.1f,\"ticks\":%d,\"ledges\":[",magma,lava_ticks);
    for (int k=0;k<=SUMMIT;k++) n+=snprintf(buf+n,size-n,"%s%d",k?",":"",ledges[k]);
    n+=snprintf(buf+n,size-n,"],\"climbers\":[");
    for (int i=0;i<MAX_PLAYERS;i++) {
        Climber *s=&climbers[i];
        n+=snprintf(buf+n,size-n,"%s{\"x\":%.1f,\"h\":%.1f,\"ground\":%d,\"high\":%d,\"boost\":%d,\"dead\":%d,\"best\":%d}",
            i?",":"",s->x,s->h,s->ground,s->high,s->boost,s->dead,s->best);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
