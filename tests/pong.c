#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    srand(1234);
    for (int n=2; n<=4; n++) {
        for (int i=0; i<4; i++) players[i].active = i<n;
        pong_init();
        assert(pong.count==n);
        for (int i=0; i<n; i++) assert(players[i].team==i);
        if (n==2) {
            pong.bx=799; pong.by=40; pong.vx=7;
            pong_tick();
            assert(pong.score0==1);
            continue;
        }
        for (int i=0; i<n; i++) {
            PongSide *s=&pong.sides[i];
            for (int life=3; life>=0; life--) {
                s->lives=life;
                pong.delay=0;
                float along=life==3 ? s->length/2 : 90;
                pong.bx=s->x+s->tx*along+s->nx;
                pong.by=s->y+s->ty*along+s->ny;
                pong.vx=-s->nx*12; pong.vy=-s->ny*12;
                pong_tick();
                if (life==3 || !life) {
                    assert(s->lives==life);
                    assert(pong.vx*s->nx+pong.vy*s->ny>0);
                } else assert(s->lives==life-1);
            }
            s->lives=3;
        }
        for (int game=0; game<200; game++) {
            pong_init();
            for (int t=0; t<20000 && pong.winner<0; t++) {
                if (t%32==0)
                    for (int i=0;i<n;i++) pong.target[i]=44+rand()%513;
                pong_tick();
                for(int i=0;i<n;i++) {
                    PongSide *s=&pong.sides[i];
                    assert((pong.bx-s->x)*s->nx+(pong.by-s->y)*s->ny>=-.01f);
                    assert(s->lives>=0 && s->lives<=3 && s->pad>=44 && s->pad<=556);
                }
            }
            assert(pong.winner>=0);
            for (int i=0;i<n;i++) assert((pong.sides[i].lives>0)==(i==pong.winner));
        }
    }
    puts("Pong OK");
}
