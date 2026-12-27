enum { PAD_COUNT=7, LAND_HOLD=60 };
static const int cliffs[PAD_COUNT]={168,108,144,195,120,92,162};
typedef struct {
    float stick,vx,vy,tilt;
    int input,jet,bump,hold,ground;
} Lander;
static Lander landers[MAX_PLAYERS];
static int rescue_ticks,beacon,rescuer,delay_ticks;

static void rescue_init(void) {
    memset(landers,0,sizeof landers);
    rescue_ticks=0; beacon=rescuer=-1; delay_ticks=90;
    time_left=60;
    int seat=0;
    for(int i=0;i<MAX_PLAYERS;i++) if(players[i].active) {
        landers[i].ground=-1;
        players[i].x=400+(seat++-(active_players()-1)*.5f)*155;
        players[i].y=325;
    }
}

static void rescue_input(int i,const char *msg) {
    Lander *s=landers+i;
    float x,y;
    if(sscanf(msg,"x=%f,y=%f",&x,&y)==2 && isfinite(x) && fabsf(x)<=1) {
        s->stick=x; s->input=14;
    } else if(!strcmp(msg,"jet=1")) s->jet=18;
    else if(!strcmp(msg,"jet=0")) s->jet=0;
}

static void lander_contact(int i,int j) {
    Player *a=players+i,*b=players+j;
    Lander *p=landers+i,*q=landers+j;
    float dx=a->x-b->x,dy=a->y-b->y,d=hypotf(dx,dy);
    if(d>=40) return;
    dx=d>0?dx/d:1; dy=d>0?dy/d:0;
    float push=(40-d)*.5f;
    a->x+=dx*push; b->x-=dx*push;
    a->y+=dy*push; b->y-=dy*push;
    float speed=(p->vx-q->vx)*dx+(p->vy-q->vy)*dy;
    if(speed>=0) return;
    float force=1.5f-.85f*speed;
    p->vx+=dx*force; p->vy+=dy*force;
    q->vx-=dx*force; q->vy-=dy*force;
    // Glancing deflection breaks vertical stacks above a busy pad.
    if(fabsf(dx)<.35f) {
        float deflect=a->x>=b->x?3.8f:-3.8f;
        p->vx+=deflect; q->vx-=deflect;
    }
    p->bump=q->bump=8;
}

static void rescue_tick(void) {
    float old[4]={0};
    rescue_ticks++;
    if(delay_ticks && !--delay_ticks) {
        int candidates[PAD_COUNT],n=0;
        for(int k=0;k<PAD_COUNT;k++) {
            int free_pad=k!=beacon;
            for(int i=0;i<4;i++) if(players[i].active && landers[i].ground==k) free_pad=0;
            if(free_pad) candidates[n++]=k;
        }
        beacon=candidates[rand()%n]; rescuer=-1;
        for(int i=0;i<4;i++) landers[i].hold=0;
    }
    for(int i=0;i<4;i++) if(players[i].active) {
        Lander *s=landers+i;
        Player *a=players+i;
        old[i]=a->y;
        if(s->bump) s->bump--;
        if(s->input) s->input--; else s->stick=0;
        s->tilt=fmaxf(-1.12f,fminf(1.12f,s->tilt+s->stick*.046f));
        s->vx+=(sinf(s->tilt)*(s->jet?6.2f:2.8f)-s->vx)*.19f;
        s->vy=fminf(4.5f,fmaxf(-3.8f,s->vy+(s->jet?.4f*cosf(s->tilt*.6f):0)-.16f));
        if(s->jet) s->jet--;
        a->x+=s->vx; a->y+=s->vy;
    }
    for(int i=0;i<4;i++) if(players[i].active)
        for(int j=0;j<i;j++) if(players[j].active) lander_contact(i,j);
    for(int i=0;i<4;i++) if(players[i].active) {
        Lander *s=landers+i;
        Player *a=players+i;
        s->ground=-1;
        a->x=fminf(780,fmaxf(20,a->x));
        if(a->y>365) { a->y=365; s->vy=0; }
        for(int k=0;k<PAD_COUNT;k++) {
            float dx=a->x-(64+k*112),top=cliffs[k]+24;
            if(fabsf(dx)>=60 || a->y>top) continue;
            if(old[i]<top-.01f) {
                a->x=64+k*112+copysignf(60,dx);
                s->vx*=-.42f;
            } else {
                a->y=top;
                // Both feet must be inside the pad on a vertical touchdown.
                if(fabsf(dx)<=31 && fabsf(s->tilt)<=.14f && fabsf(s->vx)<=.8f && s->vy<=0 && !s->bump) {
                    s->ground=k; s->vy=0; s->vx=0;
                } else {
                    s->vy=2.35f;
                    if(fabsf(dx)>31) s->vx=-copysignf(1.7f,dx);
                    s->bump=6;
                }
            }
        }
        if(delay_ticks) continue;
        s->hold=s->ground==beacon ? s->hold+1 : 0;
        if(s->hold==LAND_HOLD) {
            rescuer=i; delay_ticks=60;
            if(!practice) a->score++;
        }
    }
    if(!practice) time_left=60-rescue_ticks/60;
    if(!practice && time_left==0) {
        finish_by_score();
        finish_round();
    }
}

static int rescue_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"rescue\":{\"target\":%d,\"winner\":%d,\"pads\":[",beacon,rescuer);
    for(int i=0;i<PAD_COUNT;i++) n+=snprintf(buf+n,size-n,"%s%d",i?",":"",cliffs[i]);
    n+=snprintf(buf+n,size-n,"],\"ships\":[");
    for(int i=0;i<4;i++) {
        Lander s=landers[i];
        n+=snprintf(buf+n,size-n,"%s{\"tilt\":%.3f,\"jet\":%d,\"bump\":%d,\"hold\":%d}",i?",":"",s.tilt,!!s.jet,s.bump,s.hold);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
