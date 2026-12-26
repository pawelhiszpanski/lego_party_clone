// Moon Circuit. One unit of progress per Catmull-Rom span, not per packet.
// The same control points are used by the local rehearsal in moon.gd.
typedef struct { float x,y; } RoadPoint;
static const RoadPoint moon[] = {{410,495},{588,487},{691,470},{733,387},{688,304},{581,239},{543,168},{462,106},{328,114},{230,89},{101,129},{77,198},{119,251},{235,293},{272,346},{286,427},{323,481}};
enum { SPANS=sizeof moon/sizeof moon[0], LAPS=3 };
typedef struct {
    float progress, offset, speed, slide, steer, angle, target;
    int input, drift, charge, boost, rank, bump, pad;
} Kart;
static Kart cars[MAX_PLAYERS];
static int race_ticks;

static RoadPoint road(float u) {
    int k=(int)floorf(u);
    float t=u-k, s=1-t;
    float w[]={-.5f*t*s*s,1-2.5f*t*t+1.5f*t*t*t,.5f*t+2*t*t-1.5f*t*t*t,-.5f*t*t*s};
    RoadPoint p={0};
    for (int i=0;i<4;i++) {
        RoadPoint a=moon[(k+i-1+SPANS)%SPANS];
        p.x+=w[i]*a.x; p.y+=w[i]*a.y;
    }
    return p;
}

static float road_angle(float u) {
    RoadPoint a=road(u-.01f), b=road(u+.01f);
    return atan2f(b.y-a.y,b.x-a.x);
}

static void locate_kart(int i) {
    Kart *c=&cars[i];
    RoadPoint p=road(c->progress);
    float a=road_angle(c->progress);
    players[i].x=p.x-sinf(a)*c->offset;
    players[i].y=p.y+cosf(a)*c->offset;
    c->angle=a+c->slide*.13f+c->steer*(c->drift?.43f:.12f);
    players[i].score=(int)fmaxf(0,floorf(c->progress/SPANS));
}

static void race_init(void) {
    memset(cars,0,sizeof cars);
    race_ticks=0;
    int n=0;
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        cars[i]=(Kart){.rank=n+1,.progress=-.18f-.45f*(n/2),.offset=n%2?21:-21,.pad=-1};
        locate_kart(i);
        n++;
    }
}

static void race_input(int i,const char *msg) {
    float steer;
    int drift;
    if (sscanf(msg,"steer=%f,drift=%d",&steer,&drift)!=2 || !isfinite(steer)) return;
    Kart *c=&cars[i];
    c->target=fminf(1,fmaxf(-1,steer));
    c->drift=drift==1;
    c->input=12;
}

static void drive(Kart *c) {
    if (c->input) --c->input;
    else { c->target=0; c->drift=0; }
    if (c->bump) c->bump--;
    if (c->boost) c->boost--;
    c->steer+=(c->target-c->steer)*.24f;
    float u=c->progress;
    RoadPoint a=road(u-.06f), b=road(u+.06f);
    float span=fmaxf(35,hypotf(b.x-a.x,b.y-a.y)/.12f);
    float curve=remainderf(road_angle(u+.06f)-road_angle(u-.06f),6.2831853f)/(.12f*span);
    curve=fmaxf(-.019f,fminf(.019f,curve));
    // Lateral inertia and corner load. Releasing a charged slide rewards turn-in.
    if (!c->drift) {
        if (c->charge>=15) c->boost=45;
        c->charge=0;
    } else if (curve*c->steer>.0018f && c->speed>1.5f && c->charge<30) c->charge++;
    float goal=(c->boost?5.25f:3.38f)-fabsf(curve)*(c->drift?14:42);
    if (c->drift && fabsf(curve)<.003f) goal-=.55f;
    c->speed+=(goal-c->speed)*(c->speed>goal?.105f:.045f);
    c->slide+=(c->steer*(c->drift?2.45f:1.87f)-curve*c->speed*c->speed*11-c->slide)*(c->drift?.085f:.19f);
    c->offset+=c->slide;
    if (fabsf(c->offset)>35) {
        c->offset=copysignf(35,c->offset);
        c->slide*=-.4f;
        if (!c->bump) { c->speed*=.58f; c->bump=17; c->charge=0; }
    }
    // Inside lines are shorter. A lap can only be completed in track order.
    c->progress+=c->speed/(span*fmaxf(.66f,1-curve*c->offset));
    int section=(int)floorf(c->progress);
    int segment=section%SPANS;
    if (section!=c->pad && (segment==1 || segment==7 || segment==13) &&
        c->progress-section<.24f && fabsf(c->offset-(segment==7?18:-18))<15) {
        c->boost=40;
        c->pad=section;
    }
}

static void race_tick(void) {
    race_ticks++;
    for (int i=0;i<MAX_PLAYERS;i++) if (cars[i].rank) {
        drive(&cars[i]);
        locate_kart(i);
    }
    for (int i=0;i<MAX_PLAYERS;i++) for (int j=i+1;j<MAX_PLAYERS;j++) {
        Kart *a=&cars[i], *b=&cars[j];
        if (!a->rank || !b->rank || hypotf(players[i].x-players[j].x,players[i].y-players[j].y)>=33) continue;
        float sign=a->offset<b->offset?-1:1;
        a->slide=sign*2.7f; b->slide=-a->slide;
        if (!a->bump && !b->bump) {
            float impulse=(a->speed-b->speed)*.65f;
            a->speed-=impulse; b->speed+=impulse;
            a->bump=b->bump=10;
        }
    }
    for (int i=0;i<MAX_PLAYERS;i++) if (cars[i].rank) {
        Kart *c=&cars[i];
        c->rank=1;
        for (int j=0;j<MAX_PLAYERS;j++)
            if (cars[j].rank && cars[j].progress>c->progress) c->rank++;
        if (c->rank==1 && c->progress>=SPANS*LAPS) result.winners[result.count++]=i;
    }
    if (result.count) finish_round();
}

static int race_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"race\":{\"ticks\":%d,\"cars\":[",race_ticks);
    for (int i=0;i<MAX_PLAYERS;i++) {
        Kart *c=&cars[i];
        n+=snprintf(buf+n,size-n,"%s{\"angle\":%.4f,\"speed\":%.2f,\"rank\":%d,\"lap\":%d,\"boost\":%d,\"drift\":%d,\"charge\":%d,\"bump\":%d}",
            i?",":"",c->angle,c->speed,c->rank,players[i].score>=3?3:players[i].score+1,c->boost,c->drift,c->charge,c->bump);
    }
    n+=snprintf(buf+n,size-n,"],\"track\":[");
    for (int i=0;i<SPANS;i++)
        n+=snprintf(buf+n,size-n,"%s[%.0f,%.0f]",i?",":"",moon[i].x,moon[i].y);
    return n+snprintf(buf+n,size-n,"]}");
}
