#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    for(int i=0;i<4;i++) players[i].active=players[i].in_match=1;
    start_round();
    choices[0]=GAME_STACK;
    players[0].vote=0;
    resolve_vote();
    countdown_ticks=0;
    assert(phase==PHASE_STACK);
    Skyline *s=skylines;
    stack_place(0);
    assert(s->feedback==-1 && !s->height);
    for(int k=0;k<32;k++) stack_tick();
    for(int k=0;k<32;k++) {
        assert(s->side==k%4);
        while(s->cooldown || abs(stack_offset(s))>(k==0 ? 30 : 7)) stack_tick();
        stack_place(0);
        stack_place(0);
        assert(s->height==k+1 && players[0].score==k+1);
        if (!k) assert(s->rows[1].w==70 && s->rows[1].x==-15);
    }
    assert(s->rows[32%STACK_ROWS].w==100);
    while(stack_ticks<2700) stack_tick();
    assert(result.count==1 && result.winners[0]==0);
    puts("Sky Stack passed");
}
