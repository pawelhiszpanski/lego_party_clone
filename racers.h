// Moon Circuit. One unit of progress per Catmull-Rom span, not per packet.
// The same control points are used by the local rehearsal in moon.gd.
typedef struct { float x,y; } RoadPoint;
static const RoadPoint moon[] = {{410,495},{588,487},{691,470},{733,387},{688,304},{581,239},{543,168},{462,106},{328,114},{230,89},{101,129},{77,198},{119,251},{235,293},{272,346},{286,427},{323,481}};
enum { SPANS=sizeof moon/sizeof moon[0], LAPS=3 };
typedef struct {
    float progress, offset, speed, slide, steer, angle, target;
    int input, drift, charge, boost, rank, bump, pad;
    int item, gate, shield, spin, slip, immune, flash;
} Kart;
static Kart cars[MAX_PLAYERS];
static int race_ticks;
enum { EMPTY, ROCKET, MINE, OIL, SHIELD, NITRO };
typedef struct { int type, owner, target, life; float u, lane; } RaceObject;
static RaceObject objects[16];

static int next_kart(int id) {
    int target=-1;
    for (int j=0;j<MAX_PLAYERS;j++)
        if (cars[j].rank && cars[j].progress>cars[id].progress &&
            (target<0 || cars[j].progress<cars[target].progress)) target=j;
    return target;
}

static void use_item(int id) {
    Kart *c=&cars[id];
    if (!c->item || c->spin) return;
    if (c->item==SHIELD) c->shield=240;
    else if (c->item==NITRO) c->boost=120;
    else {
        int target=next_kart(id), slot=0;
        if (c->item==ROCKET && target<0) return;
        while (slot<16 && objects[slot].life) slot++;
        if (slot==16) return;
        int missile=c->item==ROCKET;
        objects[slot]=(RaceObject){c->item,id,target,missile?246:360,
            c->progress-(missile?0:.32f),c->offset};
    }
    c->item=EMPTY;
}

static void hit_kart(Kart *c,int type) {
    if (c->immune) return;
    c->immune=72;
    if (c->shield) { c->shield=0; c->flash=18; return; }
    c->boost=c->charge=0;
    if (type==OIL) { c->slip=45; c->slide=c->offset>0?-4:4; }
    else { c->spin=type==MINE?42:32; c->speed*=.24f; }
}

static void update_objects(void) {
    for (int k=0;k<16;k++) {
        RaceObject *o=&objects[k];
        if (!o->life) continue;
        o->life--;
        if (o->type==ROCKET) {
            // Telegraph the lock for 0.6 s even at point blank range.
            if (o->life>=210) {
                o->u=cars[o->owner].progress;
                o->lane=cars[o->owner].offset;
                continue;
            }
            Kart *target=&cars[o->target];
            o->u+=.108f;
            o->lane+=(target->offset-o->lane)*.25f;
            if (o->u>=target->progress) {
                hit_kart(target,ROCKET);
                o->life=0;
            }
        } else for (int i=0;i<MAX_PLAYERS;i++) {
            Kart *c=&cars[i];
            if (i==o->owner || !c->rank || c->immune) continue;
            if (fabsf(remainderf(c->progress-o->u,SPANS))<.195f &&
                fabsf(c->offset-o->lane)<(o->type==OIL?27:21)) {
                hit_kart(c,o->type);
                if (o->type==MINE) { o->life=0; break; }
            }
        }
    }
}

static void collect_item(int id) {
    Kart *c=&cars[id];
    int section=(int)floorf(c->progress);
    int s=section%SPANS;
    if (section==c->gate || (s!=2 && s!=8 && s!=14)) return;
    c->gate=section;
    if (!c->item) c->item=next_kart(id)<0 ? MINE+rand()%4 : ROCKET+rand()%5;
}

static RoadPoint road(float u) {
    int k=(int)floorf(u);
    float t=u-k, s=1-t;
    float w[]={-.5f*t*s*s,1-2.5f*t*t+1.5f*t*t*t,.5f*t+2*t*t-1.5f*t*t*t,-.5f*t*t*s};
    RoadPoint p={0};
    for (int i=0;i<4;i++) {
        RoadPoint a=moon[((k+i-1)%SPANS+SPANS)%SPANS];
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

    players[i].score=(int)fmaxf(0,floorf(c->progress/SPANS));
}

static void race_init(void) {
    memset(cars,0,sizeof cars);
    memset(objects,0,sizeof objects);
    race_ticks=0;
    int n=0;
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        cars[i]=(Kart){.rank=n+1,.progress=-.18f-.45f*(n/2),.offset=n%2?21:-21,.pad=-1};
        cars[i].angle=road_angle(cars[i].progress);
        locate_kart(i);
        n++;
    }
}

static void race_input(int i,const char *msg) {
    if (!strcmp(msg,"item")) { use_item(i); return; }
    float steer;
    int drift;
    if (sscanf(msg,"steer=%f,drift=%d",&steer,&drift)!=2 || !isfinite(steer)) return;
    Kart *c=&cars[i];
    c->target=fminf(1,fmaxf(-1,steer));
    c->drift=drift==1;
    c->input=12;
}

static void drive(Kart *c) {
    if (c->shield) c->shield--;
    if (c->immune) c->immune--;
    if (c->flash) c->flash--;
    if (c->spin) c->spin--;
    if (c->slip) c->slip--;
    if (c->input) --c->input;
    else { c->target=0; c->drift=0; }
    if (c->bump) c->bump--;
    if (c->boost) c->boost--;
    if (c->spin || c->slip) c->drift=c->charge=0;
    float control=c->spin?0:(c->slip?c->target*.17f:c->target);
    c->steer=control;
    float u=c->progress;
    RoadPoint a=road(u-.06f), b=road(u+.06f);
    float span=fmaxf(35,hypotf(b.x-a.x,b.y-a.y)/.12f);
    float curve=remainderf(road_angle(u+.06f)-road_angle(u-.06f),6.2831853f)/(.12f*span);
    curve=fmaxf(-.019f,fminf(.019f,curve));
    // Lateral inertia and corner load. Releasing a charged slide rewards turn-in.
    if (!c->drift) {
        if (c->charge>=15 && c->boost<45) c->boost=45;
        c->charge=0;
    } else if (curve*c->steer>.0018f && c->speed>1.5f && c->charge<30) c->charge++;
    float goal=(c->boost?5.25f:3.38f)-fabsf(curve)*(c->drift?14:42);
    if (c->drift && fabsf(curve)<.003f) goal-=.55f;
    if (c->spin) goal=.64f;
    if (c->slip) goal=2.2f;
    c->speed+=(goal-c->speed)*(c->speed>goal?.105f:.045f);
    // Integrate in world space. Project back onto the local track only for
    // boundaries and lap timing. A blocked car can still turn in place.
    c->angle+=control*(c->drift?.069f:.048f);
    c->slide*=.81f;
    if (c->slip) c->slide+=.49f*sinf(c->slip*.22f);
    float heading=road_angle(u);
    RoadPoint pos=road(u);
    pos.x+=cosf(c->angle)*c->speed-sinf(heading)*(c->offset+c->slide);
    pos.y+=sinf(c->angle)*c->speed+cosf(heading)*(c->offset+c->slide);
    float v=u;
    for (int step=0;step<4;step++) {
        RoadPoint center=road(v);
        float h=road_angle(v);
        float along=(pos.x-center.x)*cosf(h)+(pos.y-center.y)*sinf(h);
        v+=along/(span*fmaxf(.4f,1-curve*c->offset));
    }
    v=fmaxf(-1,fminf(u+.18f,fmaxf(u-.18f,v)));
    RoadPoint center=road(v);
    float h=road_angle(v);
    float lane=(pos.y-center.y)*cosf(h)-(pos.x-center.x)*sinf(h);
    if (fabsf(lane)>35) {
        c->slide=0;
        c->speed=0;
        c->bump=10;
        c->charge=0;
    } else {
        c->offset=lane;
        c->progress=v;
    }
    int section=(int)floorf(c->progress);
    int segment=section%SPANS;
    if (section!=c->pad && (segment==1 || segment==7 || segment==13) &&
        c->progress-section<.24f && fabsf(c->offset-(segment==7?18:-18))<15) {
        if (c->boost<40 && !c->spin && !c->slip) c->boost=40;
        c->pad=section;
    }
}

static void race_tick(void) {
    race_ticks++;
    for (int i=0;i<MAX_PLAYERS;i++) if (cars[i].rank) {
        drive(&cars[i]);
        collect_item(i);
        locate_kart(i);
    }
    update_objects();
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
        n+=snprintf(buf+n,size-n,"%s{\"angle\":%.4f,\"speed\":%.2f,\"rank\":%d,\"lap\":%d,\"boost\":%d,\"drift\":%d,\"charge\":%d,\"bump\":%d,\"item\":%d,\"shield\":%d,\"spin\":%d,\"slip\":%d,\"flash\":%d,\"aim\":%d}",
            i?",":"",c->angle,c->speed,c->rank,players[i].score>=3?3:players[i].score+1,c->boost,c->drift,c->charge,c->bump,c->item,c->shield,c->spin,c->slip,c->flash,next_kart(i));
    }
    n+=snprintf(buf+n,size-n,"],\"track\":[");
    for (int i=0;i<SPANS;i++)
        n+=snprintf(buf+n,size-n,"%s[%.0f,%.0f]",i?",":"",moon[i].x,moon[i].y);
    n+=snprintf(buf+n,size-n,"],\"objects\":[");
    int first=1;
    for (int i=0;i<16;i++) if (objects[i].life) {
        RaceObject o=objects[i];
        RoadPoint pos=road(o.u);
        float a=road_angle(o.u);
        n+=snprintf(buf+n,size-n,"%s{\"x\":%.0f,\"y\":%.0f,\"type\":%d,\"u\":%.4f,\"lane\":%.1f,\"target\":%d}",
                    first?"":",",pos.x-sinf(a)*o.lane,pos.y+cosf(a)*o.lane,o.type,o.u,o.lane,o.type==ROCKET?o.target:-1);
        first=0;
    }
    return n+snprintf(buf+n,size-n,"]}");
}
