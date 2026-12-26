#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    for (int n=2;n<=4;n++) {
        for (int i=0;i<4;i++) players[i]=(Player){.active=i<n};
        reset_round();
        choices[0]=GAME_RACE;
        players[0].vote=0;
        resolve_vote();
        countdown_ticks=0;
        assert(phase==PHASE_RACE && cars[n-1].rank==n);
        race_input(0,"steer=nan,drift=1");
        assert(cars[0].input==0);
        race_input(0,"steer=-1,drift=1");
        for (int t=0;t<14;t++) race_tick();
        assert(!cars[0].drift && cars[0].target==0);
        cars[0].charge=16;
        race_tick();
        assert(cars[0].boost==45);
        for (int t=0;phase==PHASE_RACE && t<6000;t++) {
            float u=cars[0].progress;
            float bend=remainderf(road_angle(u+.08f)-road_angle(u-.08f),6.2831853f);
            char msg[100];
            snprintf(msg,sizeof msg,"steer=%.3f,drift=%d",bend*4-cars[0].offset*.03f,fabsf(bend)>.1f);
            race_input(0,msg);
            race_tick();
            for (int i=0;i<n;i++) {
                assert(fabsf(cars[i].offset)<=35 && cars[i].rank>=1 && cars[i].rank<=n);
                assert(players[i].x>=0 && players[i].x<800 && players[i].y>=0 && players[i].y<600);
            }
        }
        assert(phase==PHASE_ENDED && result.count>0);
        int id=result.winners[0];
        assert(players[id].score==3 && players[id].match_points==1 && cars[id].rank==1);
        printf("%d racers, winner %d in %.2fs\n",n,id,race_ticks/60.);
    }
}
