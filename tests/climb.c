#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    for(int i=0;i<4;i++) players[i].active=1;
    start_match();
    choices[0]=GAME_CROWN; players[0].vote=0; resolve_vote();
    countdown_ticks=0;
    players[0].x=400; players[0].y=300;
    crown_tick();
    assert(carrier==0 && protection==90);
    players[1].x=360; players[1].y=300;
    crown_input(1,"dash"); crown_tick();
    assert(carrier==0);
    players[2].x=77; players[2].y=300;
    players[3].x=400; players[3].y=90;
    crown_tick();
    assert(chasers[2].gate && chasers[3].air);
    while(protection) crown_tick();
    players[1].x=360; chasers[1].cooldown=0;
    crown_input(1,"dash"); crown_tick();
    assert(carrier==1);
    while(phase==PHASE_CROWN) crown_tick();
    assert(result.winners[0]==1 && players[0].score+players[1].score==3600);
    start_round();
    choices[0]=GAME_LAVA; players[0].vote=0; resolve_vote();
    countdown_ticks=0;
    assert(phase==PHASE_LAVA);
    int high=0,boost=0;
    for(int t=0;t<2400 && phase==PHASE_LAVA;t++) {
        for(int i=0;i<4;i++) {
            Climber *s=&climbers[i];
            if (s->ground>=0) lava_input(i,"jump");
            high|=s->high; boost|=s->boost;
            int target=s->best+1;
            float dx=ledges[target]-s->x;
            lava_input(i,fabsf(dx)<4?"x=0":dx<0?"x=-1":"x=1");
        }
        lava_tick();
    }
    assert(high && boost && phase==PHASE_ENDED && players[0].score==SUMMIT);
    puts("Crown Chase and Lava Climb passed");
}
