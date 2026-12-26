#define main server_main
#include "../server.c"
#undef main
#include <assert.h>
int main(void) {
    for(int i=0;i<4;i++) players[i].active=players[i].in_match=1;
    for(int seed=0;seed<500;seed++) {
        srand(seed);
        phase=PHASE_ROCKET; practice=0; result.count=0;
        rocket_init();
        Player *a=players;
        while(phase==PHASE_ROCKET) {
            int k=(int)((a->y-53)/200);
            float goal=k<GATES?gate_x(k):400;
            pilots[0].stick=fmaxf(-1,fminf(1,(goal-a->x)/25));
            pilots[0].input=10;
            rocket_input(0,"jet=1");
            rocket_tick();
        }
        if(a->y!=DOCK) fprintf(stderr,"seed %d x %.1f y %.1f ticks %d\\n",seed,a->x,a->y,flight_time);
        assert(result.count==1 && result.winners[0]==0 && a->y==DOCK && fabsf(a->x-400)<=67);
        assert(pilots[1].dead);
    }
    puts("500 routes passed");
}
