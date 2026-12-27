#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    players[0].active=players[1].active=1;
    phase=PHASE_ALIEN;
    alien_init();
    players[0].x=herd[0].x; players[0].y=herd[0].y;
    alien_input(0,"beam=1");
    alien_tick();
    assert(herd[0].owner==0);
    alien_input(0,"beam=0");
    alien_tick();
    assert(herd[0].owner==-1 && !players[0].score);
    alien_input(0,"beam=1");
    alien_tick();
    players[1].x=players[0].x+70; players[1].y=players[0].y;
    alien_input(1,"x=-1,y=0");
    alien_tick();
    assert(craft[0].stun && craft[1].stun && herd[0].owner==-1 && !craft[0].lift);
    alien_init();
    practice=1;
    for(int k=0;k<720;k++) alien_tick();
    assert(!herd[GOLD_COW].wait);
    for(int k=0;k<GOLD_COW;k++) herd[k].wait=1000;
    players[0].x=400; players[0].y=300;
    for(int k=0;k<119;k++) { alien_input(0,"beam=1"); alien_tick(); }
    assert(!players[0].score && herd[GOLD_COW].wait);
    practice=0;
    farm_ticks=0;
    spawn_animal(GOLD_COW);
    for(int k=0;k<119;k++) { alien_input(0,"beam=1"); alien_tick(); }
    assert(players[0].score==7);
    while(phase==PHASE_ALIEN) alien_tick();
    assert(result.count==1 && result.winners[0]==0 && farm_ticks==3600);
    puts("Alien Abduction passed");
}
