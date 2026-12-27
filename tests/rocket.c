#define main server_main
#include "../server.c"
#undef main
#include <assert.h>
int main(void) {
    for(int i=0;i<4;i++) players[i].active=players[i].in_match=1;
    players[0].x=110; players[1].x=145;
    pilots[0].vx=3; pilots[1].vx=-3;
    collide_pilots(0,1);
    assert(pilots[0].vx<0 && pilots[1].vx>0 && players[1].x-players[0].x>=41);
    for(int lane=-1;lane<=1;lane++) for(int seed=0;seed<500;seed++) {
        srand(seed);
        phase=PHASE_ROCKET; practice=0; result.count=0;
        rocket_init();
        Player *a=players;
        while(phase==PHASE_ROCKET) {
            int k=(int)((a->y-53)/200);
            float gap=k<GATES?gate_x(k):400;
            float goal=k<GATES && lane ? (gap+400+lane*514)/2 : gap;
            pilots[0].stick=fmaxf(-1,fminf(1,(goal-a->x)/25));
            pilots[0].input=10;
            rocket_input(0,"jet=1");
            rocket_tick();
        }
        if(a->y!=DOCK) fprintf(stderr,"seed %d x %.1f y %.1f ticks %d\\n",seed,a->x,a->y,flight_time);
        assert(result.count==1 && result.winners[0]==0 && a->y==DOCK && fabsf(a->x-400)<=67);
        assert(!pilots[1].dead && players[1].y<floor_line);
    }
    rocket_init();
    phase=PHASE_ROCKET;
    result.count=0;
    players[0].y=350;
    rocket_tick();
    assert(players[1].y<floor_line);
    for(int t=0;t<40;t++) {
        rocket_input(1,"jet=1");
        rocket_tick();
    }
    assert(players[1].y>=floor_line && players[1].score>0);
    puts("1500 routes and off-screen recovery passed");
}
