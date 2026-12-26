// Bit zero is the upper-left cell. Only the current target is sent per player.
typedef struct { unsigned board; int cursor, stage; } Painter;
static Painter painters[MAX_PLAYERS];
static unsigned patterns[3];

static void pixel_init(void) {
    for (int i=0;i<MAX_PLAYERS;i++) painters[i]=(Painter){.cursor=12};
    for (int stage=0; stage<3; stage++) {
        unsigned mask;
        int filled;
        do {
            mask=0;
            filled=0;
            for (int row=0;row<5;row++) {
                unsigned half=1+rand()%7;
                unsigned line=half | ((half&1)<<4) | ((half&2)<<2);
                mask |= line<<(row*5);
                for (int j=0;j<5;j++) filled+=(line>>j)&1;
            }
        } while (filled<7+3*stage || filled>9+3*stage);
        patterns[stage]=mask;
    }
}

static void pixel_input(int i,const char *action) {
    Painter *p=&painters[i];
    int k=p->cursor;
    if (!strcmp(action,"U") && k>=5) p->cursor-=5;
    else if (!strcmp(action,"D") && k<20) p->cursor+=5;
    else if (!strcmp(action,"L") && k%5>0) p->cursor--;
    else if (!strcmp(action,"R") && k%5<4) p->cursor++;
    else if (!strcmp(action,"paint") && p->stage<3) {
        p->board ^= 1u<<k;
        if (p->board!=patterns[p->stage]) return;
        p->stage++;
        if (!practice) players[i].score=p->stage;
        if (p->stage==3) {
            result.winners[result.count++]=i;
            finish_round();
        } else {
            p->board=0;
            p->cursor=12;
        }
    }
}

static int pixel_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"pixel\":[");
    for (int i=0;i<MAX_PLAYERS;i++) {
        Painter *p=&painters[i];
        n+=snprintf(buf+n,size-n,"%s{\"board\":%u,\"cursor\":%d,\"stage\":%d,\"target\":%u}",
            i?",":"",p->board,p->cursor,p->stage,patterns[p->stage<3?p->stage:2]);
    }
    return n+snprintf(buf+n,size-n,"]");
}
