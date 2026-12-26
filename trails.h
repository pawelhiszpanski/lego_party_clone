// The path stores one direction per completed cell. Every visited cell stays solid.
enum { TRAIL_W=40, TRAIL_H=30 };
typedef struct {
    int sx,sy,x,y,dir,turn,alive,length,crash;
    char path[TRAIL_W*TRAIL_H+1];
} Rider;
static Rider riders[MAX_PLAYERS];
static unsigned char occupied[TRAIL_H][TRAIL_W];
static int trail_ticks, trail_step, trail_period;
static const int trail_dx[]={1,0,-1,0},trail_dy[]={0,1,0,-1};

static void trails_init(void) {
    static const int grid[][3]={{5,5,0},{34,24,2},{34,5,1},{5,24,3}};
    memset(occupied,0,sizeof occupied);
    memset(riders,0,sizeof riders);
    trail_ticks=trail_step=0;
    trail_period=10;
    int seat=0;
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        const int *s=grid[seat++];
        Rider *r=&riders[i];
        r->alive=1;
        r->sx=r->x=s[0]; r->sy=r->y=s[1]; r->dir=s[2];
        occupied[r->y][r->x]=1;
        players[i].x=20*r->x+10;
        players[i].y=20*r->y+10;
    }
}

static void trails_input(int i,const char *msg) {
    Rider *r=&riders[i];
    if (!r->alive || r->turn) return;
    if (!strcmp(msg,"left")) r->turn=-1;
    if (!strcmp(msg,"right")) r->turn=1;
}

static void trails_tick(void) {
    int nx[MAX_PLAYERS],ny[MAX_PLAYERS];
    trail_ticks++;
    trail_step++;
    for (int i=0;i<MAX_PLAYERS;i++) {
        Rider *r=&riders[i];
        if (!r->alive) continue;
        nx[i]=r->x+trail_dx[r->dir];
        ny[i]=r->y+trail_dy[r->dir];
        float f=20.f*trail_step/trail_period;
        players[i].x=10+20*r->x+f*trail_dx[r->dir];
        players[i].y=10+20*r->y+f*trail_dy[r->dir];
    }
    if (trail_step<trail_period) return;
    trail_step=0;
    trail_period=10-(trail_ticks/360<5?trail_ticks/360:5);
    // Resolve against the same snapshot. Swapping cells also hits both old heads.
    unsigned dead=0;
    for (int i=0;i<MAX_PLAYERS;i++) if (riders[i].alive) {
        int x=nx[i],y=ny[i];
        if (x<0 || y<0 || x>=TRAIL_W || y>=TRAIL_H || occupied[y][x]) dead|=1u<<i;
        for (int j=0;j<i;j++)
            if (riders[j].alive && nx[j]==x && ny[j]==y) dead|=(1u<<i)|(1u<<j);
    }
    int alive=0;
    for (int i=0;i<MAX_PLAYERS;i++) {
        Rider *r=&riders[i];
        if (!r->alive) continue;
        if (dead&(1u<<i)) {
            r->alive=0; r->crash=trail_ticks;
            players[i].x=10+20*r->x;
            players[i].y=10+20*r->y;
            continue;
        }
        r->path[r->length++]='0'+r->dir;
        r->x=nx[i]; r->y=ny[i];
        occupied[r->y][r->x]=1;
        r->dir=(r->dir+r->turn+4)%4;
        r->turn=0;
        alive++;
    }
    if (alive<=1) {
        for (int i=0;i<MAX_PLAYERS;i++)
            if (riders[i].alive || (!alive && (dead&(1u<<i)))) result.winners[result.count++]=i;
        finish_round();
    }
}

static int trails_json(char *buf,int size) {
    int n=snprintf(buf,size,",\"trails\":{\"ticks\":%d,\"period\":%d,\"riders\":[",trail_ticks,trail_period);
    for (int i=0;i<MAX_PLAYERS;i++) {
        Rider *r=&riders[i];
        n+=snprintf(buf+n,size-n,"%s{\"sx\":%d,\"sy\":%d,\"dir\":%d,\"alive\":%d,\"crash\":%d,\"path\":\"%s\"}",
            i?",":"",r->sx,r->sy,r->dir,r->alive,r->crash,r->path);
    }
    return n+snprintf(buf+n,size-n,"]}");
}
