typedef struct { float dx,dy; int input,cool,hit,order,carry,corner; } Buyer;
static Buyer buyers[MAX_PLAYERS];
static int stock[16],layout[16],shop_ticks;
// Reserve space for two batches of products plus four carried items.
enum { MAX_DROPS=36 };
typedef struct { float x,y; int kind,life; } MarketDrop;
static MarketDrop dropped[MAX_DROPS];

static int home_x(int c) { return c%2?715:85; }
static int home_y(int c) { return c>=2?520:80; }

// Each quadrant contains one of every product in a random arrangement.
static void arrange_market(void) {
    for(int q=0;q<4;q++) {
        int base=q%2*2+q/2*8;
        for(int k=0;k<4;k++) {
            int j=rand()%(k+1);
            int a=base+k%2+4*(k/2), b=base+j%2+4*(j/2);
            stock[a]=stock[b];
            stock[b]=k;
        }
    }
}

static void refill_market(void) {
    for(int k=0;k<16;k++) if(stock[k]<0) stock[k]=layout[k];
}

static void shop_init(void) {
    memset(buyers,0,sizeof buyers);
    memset(dropped,0,sizeof dropped);
    arrange_market();
    memcpy(layout,stock,sizeof stock);
    shop_ticks=0;
    time_left=48;
    int corners[]={0,3,1,2},seat=0,start=rand()%4;
    for(int i=0;i<4;i++) if(players[i].active) {
        Buyer *b=buyers+i;
        b->order=(start+seat)%4;
        b->carry=-1;
        b->corner=corners[seat++];
        players[i].x=home_x(b->corner);
        players[i].y=home_y(b->corner);
    }
}

static int shelf_near(int i) {
    int nearest=-1;
    float best=68;
    for(int k=0;k<16;k++) if(stock[k]>=0) {
        float d=hypotf(players[i].x-(235+110*(k%4)),players[i].y-(150+100*(k/4)));
        if(d<best) { best=d; nearest=k; }
    }
    for(int k=0;k<MAX_DROPS;k++) if(dropped[k].life) {
        float d=hypotf(players[i].x-dropped[k].x,players[i].y-dropped[k].y);
        if(d<best) { best=d; nearest=16+k; }
    }
    return nearest;
}

static void shop_input(int i,const char *msg) {
    Buyer *b=buyers+i;
    float x,y;
    if(sscanf(msg,"x=%f,y=%f",&x,&y)==2 && isfinite(x) && isfinite(y) && fabsf(x)<=1 && fabsf(y)<=1) {
        float norm=fmaxf(1,hypotf(x,y));
        b->dx=x/norm; b->dy=y/norm; b->input=14;
    } else if(!strcmp(msg,"buy") && b->carry<0) {
        int k=shelf_near(i);
        if(k<0) return;
        if(k<16) {
            b->carry=stock[k];
            stock[k]=-1;
        } else {
            b->carry=dropped[k-16].kind;
            dropped[k-16].life=0;
        }
    } else if(!strcmp(msg,"drop") && b->carry>=0) {
        for(int k=0;k<MAX_DROPS;k++) if(!dropped[k].life) {
            dropped[k]=(MarketDrop){players[i].x,players[i].y,b->carry,360};
            b->carry=-1;
            break;
        }
    }
}

static void shop_tick(void) {
    for(int k=0;k<MAX_DROPS;k++) if(dropped[k].life) dropped[k].life--;
    for(int i=0;i<4;i++) if(players[i].active) {
        Buyer *b=buyers+i;
        if(b->cool) b->cool--;
        if(!b->input) continue;
        b->input--;
        players[i].x=fmaxf(26,fminf(774,players[i].x+5*b->dx));
        players[i].y=fmaxf(26,fminf(574,players[i].y+5*b->dy));
    }
    // Separate shoppers approaching the same stand.
    for(int i=0;i<4;i++) if(players[i].active)
        for(int j=0;j<i;j++) if(players[j].active) {
            Player *a=players+i,*b=players+j;
            float dx=a->x-b->x,dy=a->y-b->y,d=hypotf(dx,dy);
            if(d>=47) continue;
            float push=(47-d)*.5f;
            dx=d>0?dx/d:1; dy=d>0?dy/d:0;
            a->x=fminf(774,fmaxf(26,a->x+dx*push));
            b->x=fminf(774,fmaxf(26,b->x-dx*push));
            a->y=fminf(574,fmaxf(26,a->y+dy*push));
            b->y=fminf(574,fmaxf(26,b->y-dy*push));
        }
    for(int i=0;i<4;i++) if(players[i].active) {
        Buyer *b=buyers+i;
        if(b->carry<0 || hypotf(players[i].x-home_x(b->corner),players[i].y-home_y(b->corner))>74) continue;
        b->hit=b->carry==b->order?3:-2;
        if(b->hit>0) b->order=(b->order+1)%4;
        b->carry=-1;
        b->cool=35;
        if(!practice) players[i].score+=b->hit;
    }
    shop_ticks++;
    if(!practice) time_left=48-shop_ticks/60;
    if(!practice && !time_left) { finish_by_score(); finish_round(); }
    else if(shop_ticks%360==0) refill_market();
}

static int shop_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"shop\":{\"left\":%d,\"stock\":[",360-shop_ticks%360);
    for(int k=0;k<16;k++) n+=snprintf(buf+n,size-n,"%s%d",k?",":"",stock[k]);
    n+=snprintf(buf+n,size-n,"],\"drops\":[");
    int count=0;
    for(int k=0;k<MAX_DROPS;k++) if(dropped[k].life) {
        MarketDrop d=dropped[k];
        n+=snprintf(buf+n,size-n,"%s{\"id\":%d,\"x\":%.1f,\"y\":%.1f,\"kind\":%d}",count++?",":"",16+k,d.x,d.y,d.kind);
    }
    n+=snprintf(buf+n,size-n,"],\"buyers\":[");
    for(int i=0;i<4;i++) {
        Buyer b=buyers[i];
        n+=snprintf(buf+n,size-n,"%s{\"near\":%d,\"cool\":%d,\"hit\":%d,\"order\":%d,\"carry\":%d,\"corner\":%d}",
            i?",":"",shelf_near(i),b.cool,b.hit,b.order,b.carry,b.corner);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
