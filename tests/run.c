#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    for(int i=0;i<4;i++) players[i].active=1;
    reset_round();
    choices[0]=GAME_RUN;
    players[0].vote=0;
    resolve_vote();
    assert(phase==PHASE_RUN && time_left==45);
    countdown_ticks=0;
    run_input(0,"x=0,y=1");
    run_input(0,"jump");
    run_tick();
    assert(sprinters[0].jump==44 && players[0].y>59);
    sprinters[0].distance=sprinters[1].distance=512;
    sprinters[0].jump=22;
    sprinters[2].distance=222;
    sprinters[2].lane=-38;
    sprinters[3].distance=120;
    sprinters[3].lane=6;
    run_tick();
    assert(!sprinters[0].stun && sprinters[1].stun && sprinters[2].boost && sprinters[3].stun);
    run_init();
    for(int t=0;t<2700 && phase==PHASE_RUN;t++) run_tick();
    assert(phase==PHASE_ENDED && time_left>0);
    puts("Cosmic Run passed");
}
