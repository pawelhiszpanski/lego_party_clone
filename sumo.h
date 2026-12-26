// Authoritative 60 Hz simulation. Input packets carry direction, never distance.
static void sumo_action(int i, const char *payload) {
    Fighter *f = &fighters[i];
    float x,y;
    if (!f->lives || f->out || sscanf(payload,"x=%f,y=%f",&x,&y)!=2 ||
        !isfinite(x) || !isfinite(y) || fabsf(x)>1 || fabsf(y)>1) return;
    float length = fmaxf(1,hypotf(x,y));
    f->ax=x/length;
    f->ay=y/length;
    f->input=10;
    if (f->cooldown || !strstr(payload,",dash=1")) return;
    // With a neutral stick, aim at the closest vulnerable rival.
    if (hypotf(x,y)<.1f) {
        float best=1000;
        for (int j=0;j<MAX_PLAYERS;j++) {
            if (i==j || !fighters[j].lives || fighters[j].out || fighters[j].shield) continue;
            float dx=players[j].x-players[i].x, dy=players[j].y-players[i].y;
            if (hypotf(dx,dy)<best) {
                best=hypotf(dx,dy);
                x=dx; y=dy;
            }
        }
    }
    length=hypotf(x,y);
    if (length<.1f) return;
    f->shield=0;
    f->dash=11;
    f->cooldown=150;
    f->vx=12*x/length;
    f->vy=12*y/length;
}

static void sumo_contact(int i,int j) {
    Fighter *a=&fighters[i], *b=&fighters[j];
    if (!a->lives || !b->lives || a->out || b->out || a->shield || b->shield) return;
    float x=players[j].x-players[i].x, y=players[j].y-players[i].y;
    float d=hypotf(x,y);
    if (d>=48) return;
    if (d<.001f) { x=1; y=0; }
    else { x/=d; y/=d; }
    float shift=(48-d)*.5f;
    players[i].x-=x*shift; players[i].y-=y*shift;
    players[j].x+=x*shift; players[j].y+=y*shift;
    float closing=(a->vx-b->vx)*x+(a->vy-b->vy)*y;
    if (closing<=0) return;
    float impulse=closing*.58f;
    if (a->dash || b->dash) {
        impacts++;
        impulse+=9;
        a->dash=b->dash=0;
    }
    a->vx-=x*impulse; a->vy-=y*impulse;
    b->vx+=x*impulse; b->vy+=y*impulse;
}

static void sumo_tick(void) {
    ++sumo_ticks;
    time_left=(4500-sumo_ticks+59)/60;
    radius=fmaxf(62,275-fmaxf(0,sumo_ticks-300)*.065f);
    for (int i=0;i<MAX_PLAYERS;i++) {
        Fighter *f=&fighters[i];
        if (!f->lives) {
            if (f->out>1) f->out--;
            continue;
        }
        if (f->out) {
            if (!--f->out) {
                players[i].x=400+(i%2?24:-24);
                players[i].y=300+(i<2?24:-24);
                f->shield=60;
            }
            continue;
        }
        if (f->shield) f->shield--;
        if (f->cooldown) f->cooldown--;
        if (f->input) f->input--;
        else f->ax=f->ay=0;
        if (!f->dash) {
            float steering=hypotf(f->vx,f->vy)>5 ? .095f : .32f;
            f->vx+=(3.6f*f->ax-f->vx)*steering;
            f->vy+=(3.6f*f->ay-f->vy)*steering;
        }
        players[i].x+=f->vx;
        players[i].y+=f->vy;
    }
    for (int i=0;i<MAX_PLAYERS;i++)
        for (int j=i+1;j<MAX_PLAYERS;j++) sumo_contact(i,j);

    int alive=0, last=-1, fallen[MAX_PLAYERS], n=0, best=0;
    for (int i=0;i<MAX_PLAYERS;i++) {
        Fighter *f=&fighters[i];
        if (!f->lives) continue;
        if (f->dash && !--f->dash) { f->vx*=.25f; f->vy*=.25f; }
        if (!f->out && hypotf(players[i].x-400,players[i].y-300)>radius) {
            *f=(Fighter){.lives=f->lives-1,.out=48};
            if (!f->lives) fallen[n++]=i;
        }
        if (f->lives) { alive++; last=i; }
        if (f->lives>best) best=f->lives;
    }
    if (alive>1 && (practice || sumo_ticks<4500)) return;
    if (!alive) {
        memcpy(result.winners,fallen,n*sizeof(int));
        result.count=n;
    } else if (alive==1) result.winners[result.count++]=last;
    else {
        for (int i=0;i<MAX_PLAYERS;i++)
            if (fighters[i].lives==best) result.winners[result.count++]=i;
    }
    finish_round();
}
