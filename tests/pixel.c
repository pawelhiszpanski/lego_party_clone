#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

static void solve(int id) {
    Painter *p=&painters[id];
    unsigned target=patterns[p->stage];
    for (int j=0;j<25;j++) if (target & (1u<<j)) {
        while (p->cursor/5!=j/5) pixel_input(id,p->cursor>j?"U":"D");
        while (p->cursor!=j) pixel_input(id,p->cursor>j?"L":"R");
        pixel_input(id,"paint");
    }
}

int main(void) {
    for(int i=0;i<4;i++) players[i].active=1;
    start_match();
    choices[0]=GAME_PIXEL;
    players[0].vote=0;
    begin_selected_game();
    assert(phase==PHASE_PIXEL);
    countdown_ticks=0;
    for(int i=0;i<3;i++) solve(1);
    assert(practice && !match.completed && !players[1].match_points && !painters[1].stage);
    restart_mode(1);
    countdown_ticks=expand_ticks=0;
    for(int j=0;j<3;j++) pixel_input(0,"L");
    assert(painters[0].cursor==10);
    pixel_input(0,"paint");
    assert(painters[0].board==1024);
    pixel_input(0,"paint");
    assert(!painters[0].board);
    solve(0);
    assert(painters[0].stage==1 && !painters[1].stage && !painters[0].board);
    solve(1);
    solve(1);
    solve(1);
    assert(phase==PHASE_ENDED && players[1].match_points==1 && match.completed==1);
    puts("Pixel Pulse passed");
}
