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
    assert(builders[1].stun && !builders[1].carry && !bricks[SUPPLY+1].kind);
    assert(builders[2].cooldown==149);
    tower_input(2,"dash");
    assert(builders[2].cooldown==149);
    while(phase==PHASE_TOWER) tower_tick();
    assert(tower_ticks==3600 && result.count==1 && players[0].match_points==1);
    tower_init();
    practice=1;
    tower_ticks=599;
    players[0].x=400; players[0].y=300;
    players[1].x=720; players[1].y=100;
    players[2].x=80; players[2].y=500;
    tower_input(0,"grab");
    tower_tick();
    assert(builders[0].carry==MISSILE);
    strcpy(builders[1].stack,"123451");
    builders[1].count=6; players[1].score=8;
    strcpy(builders[2].stack,"2");
    builders[2].count=1; players[2].score=1;
    tower_input(0,"x=-1,y=1");
    assert(tower_target(0)==2);
    tower_input(0,"x=1,y=-1");
    tower_input(0,"fire");
    assert(builders[0].victim==1 && !builders[0].carry);
    for(int t=0;t<29;t++) tower_tick();
    assert(players[1].score==8);
    tower_tick();
    assert(players[1].score==1 && !strcmp(builders[1].stack,"1") && players[2].score==1);
    for(int kind=1;kind<=MISSILE;kind++) {
        tower_init();
        players[0].x=players[1].x=400;
        players[0].y=players[1].y=300;
        builders[1].carry=kind;
        tower_input(0,"dash");
        tower_tick();
        assert(builders[1].stun && !builders[1].carry);
        tower_grab(0);
        assert(builders[0].carry==(kind==MISSILE?MISSILE:0));
    }
    puts("Tower Trouble passed");
}
