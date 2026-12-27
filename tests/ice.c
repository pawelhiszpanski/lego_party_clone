#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    for (int i=0;i<4;i++) players[i].active=1;
    start_match();
    choices[0]=GAME_ICE;
    players[0].vote=0;
    begin_selected_game();
    assert(phase==PHASE_ICE);
    restart_mode(1);
    countdown_ticks=expand_ticks=0;
    players[0].x=100; players[1].x=146;
    skaters[0].vx=10;
    ice_collide(0,1);
    assert(skaters[1].vx>9 && skaters[0].vx<1);
    ice_init();
    int totals[4]={0};
    for(int t=1;t<=3;t++) {
        assert(ice_turn==t && !ice_mode);
        for(int j=0;j<60;j++) ice_tick();
        char cmd[40];
        snprintf(cmd,sizeof cmd,"lock=%d,60",t);
        ice_input(0,"x=1,y=0");
        for (int i=0;i<3;i++) ice_input(i,cmd);
        ice_input(0,"x=-1,y=0");
        for(int j=0;j<40;j++) ice_tick();
        assert(!ice_mode && skaters[0].power==100 && skaters[0].dx==1);
        snprintf(cmd,sizeof cmd,"lock=%d,100",t);
        ice_input(3,cmd);
        ice_tick();
        assert(ice_mode==SLIDE_ICE);
        for(int j=0;j<400 && ice_mode==SLIDE_ICE;j++) ice_tick();
        assert(ice_mode==LAND_ICE && ice_hits);
        for(int i=0;i<4;i++) {
            totals[i]+=ice_points(players[i].x,players[i].y);
            assert(players[i].score==totals[i]);
        }
        Player landed[4];
        memcpy(landed,players,sizeof landed);
        for(int j=0;j<108;j++) ice_tick();
        if(t<3) for(int i=0;i<4;i++) {
            assert(players[i].x==landed[i].x && players[i].y==landed[i].y);
            assert(!skaters[i].locked && !skaters[i].vx && !skaters[i].vy);
        }
    }
    assert(phase==PHASE_ENDED && match.completed==1 && result.count);
    puts("Frost Drift passed");
}
