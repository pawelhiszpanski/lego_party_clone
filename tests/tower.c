#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    for(int i=0;i<4;i++) players[i].active=1;
    reset_round();
    choices[0]=GAME_TOWER;
    players[0].vote=0;
    resolve_vote();
    assert(phase==PHASE_TOWER && time_left==60);
    countdown_ticks=0;
    bricks[0].kind=5;
    players[0].x=bricks[0].x; players[0].y=bricks[0].y;
    tower_input(0,"grab");
    tower_tick();
    assert(builders[0].carry==5 && !bricks[0].kind);
    players[0].x=80; players[0].y=100;
    tower_tick();
    assert(players[0].score==3 && !strcmp(builders[0].stack,"5"));
    builders[0].carry=2;
    tower_tick();
    players[1].x=80; players[1].y=100;
    tower_input(1,"grab");
    tower_tick();
    assert(players[0].score==3 && builders[1].carry==2);
    players[2].x=80; players[2].y=100;
    tower_input(2,"grab");
    tower_tick();
    assert(!builders[2].carry && builders[0].lock);
    tower_input(2,"dash");
    tower_tick();
    assert(builders[1].stun && !builders[1].carry && bricks[9].kind==2);
    assert(builders[2].cooldown==149);
    tower_input(2,"dash");
    assert(builders[2].cooldown==149);
    while(phase==PHASE_TOWER) tower_tick();
    assert(tower_ticks==3600 && result.count==1 && players[0].match_points==1);
    puts("Tower Trouble passed");
}
