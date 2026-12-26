#define main server_main
#include "../server.c"
#undef main
#include <assert.h>
int main(void) {
    for (int i=0;i<4;i++) players[i].active=1;
    reset_round();
    choices[0]=GAME_BLASTER;
    players[0].vote=0;
    resolve_vote();
    assert(phase==PHASE_BLASTER && time_left==60);
    countdown_ticks=0;
    // All six spawn pairs must be mutually hidden, even under sustained fire.
    for (int t=0;t<120;t++) {
        for (int i=0;i<4;i++) blaster_input(i,"fire");
        blaster_tick();
        for (int i=0;i<4;i++) assert(guns[i].aim==-1 && !guns[i].beam && guns[i].hp==4);
    }
    players[2].active=players[3].active=0;
    players[0].y=players[1].y=300;
    blaster_input(0,"fire");
    blaster_tick();
    assert(guns[0].aim==-1 && guns[1].hp==4);
    players[0].x=240;
    players[1].x=560;
    players[0].y=players[1].y=190;
    assert(clear_shot(players[0],players[1]));
    blaster_input(1,"dodge");
    blaster_tick();
    assert(guns[1].hp==4 && guns[1].cooldown==119);
    for(int t=0;t<120;t++){
        blaster_input(0,"fire");
        blaster_input(1,"fire");
        blaster_tick();
    }
    assert(players[0].score==1 && players[1].score==1);
    while(guns[0].out) blaster_tick();
    assert(guns[0].shield && guns[0].hp==4);
    assert(!clear_shot(players[0],players[1]));
    while(phase==PHASE_BLASTER) blaster_tick();
    assert(battle_ticks==3600 && result.count==2);
    puts("Blaster Battle passed");
}
