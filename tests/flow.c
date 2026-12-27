#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

static void check_motion(void) {
    GamePhase modes[]={PHASE_COINS,PHASE_FLOOR,PHASE_BOMB};
    for(int m=0;m<3;m++) {
        phase=modes[m];
        if(phase==PHASE_FLOOR) floor_init();
        for(int i=0;i<3;i++) players[i].x=players[i].y=100;
        for(int t=0;t<60;t++) {
            for(int j=0;j<4;j++) apply_action_analog(0,1,0);
            if(t%6==0) apply_action_analog(1,1,0);
            if(t%3==0) apply_action_analog(2,1,1);
            movement_tick();
        }
        assert(fabsf(players[0].x-380)<.01f && players[0].x==players[1].x);
        assert(fabsf(hypotf(players[2].x-100,players[2].y-100)-280)<.01f);
        apply_action_analog(0,0,0);
        for(int t=0;t<20;t++) movement_tick();
        assert(fabsf(players[0].x-380)<.01f && fabsf(players[1].x-394)<.01f);
    }
}

static void check_pause(void) {
    GamePhase before=phase;
    int clock=countdown_ticks, training=practice;
    players[2].active=0;
    update_connection_state(100,monotonic_seconds());
    assert(phase==PHASE_PAUSED && match.resume_until==130);
    players[1].active=0;
    players[2].active=1;
    update_connection_state(108,match.paused_at+8);
    assert(phase==PHASE_PAUSED && match.resume_until==130);
    players[1].active=1;
    update_connection_state(109,match.paused_at+9);
    assert(phase==before && countdown_ticks==clock && training==practice);
}

int main(void) {
    srand(42);
    for(int i=0;i<4;i++) players[i].active=players[i].in_match=1;
    check_motion();
    for(int k=0;k<POOL_SIZE;k++) {
        start_round();
        check_pause();
        choices[0]=pool[k];
        players[0].vote=0;
        begin_selected_game();
        check_pause();
        restart_mode(1);
        countdown_ticks=0;
        check_pause();
    }
    reset_to_lobby();
    match.quick=1;
    match.total=8;
    start_match();
    unsigned seen=0;
    for(int n=0;n<8;n++) {
        if(n) start_round();
        for(int j=0;j<3;j++) assert(!(seen & (1u<<choices[j])));
        double start=round_clock;
        for(int i=0;i<3;i++) players[i].vote=0;
        vote_tick(start+1.5);
        assert(vote_left==9);
        players[3].vote=0;
        vote_tick(start+1.75);
        assert(vote_left==2);
        for(int i=0;i<4;i++) players[i].vote=n%2?3:1;
        vote_tick(start+3.74);
        assert(phase==PHASE_VOTING && vote_left==1);
        vote_tick(start+3.75);
        assert(is_game_phase(phase) && !(seen & (1u<<last_game)));
        if(!(n%2)) assert(last_game==(int)choices[1]);
        seen|=1u<<last_game;
        finish_round();
        assert(match.played==seen);
    }
    reset_to_lobby();
    assert(!match.played);
    start_match();
    vote_tick(round_clock+10);
    assert(is_game_phase(phase));
    players[3].active=0;
    update_connection_state(100,monotonic_seconds());
    update_connection_state(130,monotonic_seconds());
    assert(phase==PHASE_PODIUM);
    puts("Flow passed");
}
