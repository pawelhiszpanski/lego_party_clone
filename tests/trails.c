#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

static void setup(int n) {
    for(int i=0;i<4;i++) players[i].active=i<n;
    reset_round();
    choices[0]=GAME_TRAILS;
    players[0].vote=0;
    resolve_vote();
    countdown_ticks=0;
    assert(phase==PHASE_TRAILS);
}
static void step(void) {
    do trails_tick(); while(trail_step);
}
int main(void) {
    setup(2);
    trails_input(0,"right");
    trails_input(0,"left");
    step();
    assert(riders[0].dir==1 && riders[0].x==6);
    for(int k=0;k<2;k++) { trails_input(0,"right"); step(); }
    step();
    assert(result.count==1 && result.winners[0]==1 && players[1].match_points==1);
    setup(2);
    riders[1].x=7; riders[1].y=5;
    step();
    assert(result.count==2 && !riders[0].alive && !riders[1].alive);
    setup(2);
    riders[1].x=6; riders[1].y=5;
    occupied[5][6]=1;
    step();
    assert(result.count==2);
    setup(3);
    riders[0].x=33;
    step();
    assert(!riders[0].alive && riders[2].alive);
    setup(4);
    while(phase==PHASE_TRAILS) step();
    assert(result.count==2 && !riders[2].alive && !riders[3].alive);
    setup(2);
    trail_ticks=360*5;
    step();
    assert(trail_period==5 && riders[0].length==1);
    puts("Light Trails passed");
}
