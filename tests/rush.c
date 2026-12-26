#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

static void setup(int n) {
    for (int i=0;i<MAX_PLAYERS;i++) players[i]=(Player){.active=i<n};
    reset_round();
    choices[0]=GAME_RUSH;
    players[0].vote=0;
    resolve_vote();
    assert(phase==PHASE_RUSH && time_left==45 && strlen(rush.cells)==192);
    assert(rush.pickup==-1 && rush.ticks==0);
    countdown_ticks=0;
}

int main(void) {
    for (int n=2;n<=4;n++) {
        setup(n);
        rush_tick();
        for (int i=0;i<n;i++) assert(players[i].score==1);
        players[0].x=players[1].x;
        players[0].y=players[1].y;
        rush_tick();
        assert(players[1].score==1);
        players[1].x=600;
        rush_tick();
        assert(players[0].score==2 && players[1].score==1);
        players[0].x=775; players[0].y=25;
        rush.pickup=15; rush.kind=-1;
        rush_tick();
        assert(rush.boost[0]==-240 && rush.pickup==-1);
        rush_tick();
        assert(rush.cells[14]=='0' && rush.cells[31]=='0' && rush.cells[16]=='.');
        for (int j=0;j<239;j++) rush_tick();
        assert(!rush.boost[0]);
        players[0].x=25;
        rush.pickup=0; rush.kind=1;
        rush_tick();
        rush_input(0,"x=nan,y=1");
        assert(!rush.input[0]);
        rush_input(0,"x=1,y=0");
        rush_tick();
        assert(players[0].x==31.5f);
        while (rush.ticks<2699) rush_tick();
        assert(phase==PHASE_RUSH && time_left==1);
        rush_tick();
        assert(phase==PHASE_ENDED && result.count==1 && players[0].match_points==1);
    }
    setup(2);
    for (int i=0;i<2700;i++) rush_tick();
    assert(result.count==2 && players[0].match_points==1 && players[1].match_points==1);
    puts("Color Rush passed");
}
