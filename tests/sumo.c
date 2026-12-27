#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

static void setup(int n) {
    for (int i=0;i<4;i++) players[i]=(Player){.active=i<n};
    reset_round();
    phase=PHASE_SUMO;
    sumo_init();
}

int main(void) {
    srand(1234);
    setup(2);
    unsigned seen=0;
    for (int t=0;t<500;t++) {
        draw_choices();
        assert(choices[3]==GAME_RANDOM);
        unsigned mask=0;
        for (int i=0;i<3;i++) {
            assert(choices[i]!=GAME_RANDOM && !(mask & (1u<<choices[i])));
            mask |= 1u<<choices[i];
        }
        seen |= mask;
    }
    for (int i=0;i<POOL_SIZE;i++) assert(seen & (1u<<pool[i]));
    choices[0]=GAME_SUMO; choices[1]=GAME_COINS; choices[2]=GAME_FLOOR;
    for (int i=0;i<3;i++) {
        players[0].vote=i;
        resolve_vote();
        assert(last_game==(int)choices[i]);
    }
    players[0].vote=3;
    // Each mode must be selectable, without assuming 100 rolls cover the pool.
    for (int k=0;k<POOL_SIZE;k++) {
        match.played=seen & ~(1u<<pool[k]);
        resolve_vote();
        assert(last_game==(int)pool[k]);
    }
    match.played=0;

    for (int n=2;n<=4;n++) {
        setup(n);
        players[0].x=500; players[1].x=580;
        players[0].y=players[1].y=300;
        sumo_action(0,"x=nan,y=0,dash=1");
        assert(!fighters[0].dash);
        sumo_action(0,"x=0,y=0,dash=1");
        assert(fighters[0].cooldown==150 && fighters[0].vx>0);
        sumo_action(0,"x=-1,y=0,dash=1");
        assert(fighters[0].vx>0);
        for (int i=0;i<24;i++) sumo_tick();
        assert(impacts && fighters[1].lives==2 && fighters[1].out);
        while (fighters[1].out) sumo_tick();
        assert(fighters[1].shield==60);
        for (int i=1;i<n;i++) {
            fighters[i].lives=1;
            players[i].x=700;
        }
        sumo_tick();
        assert(phase==PHASE_ENDED && result.count==1 && players[0].match_points==1);
    }
    setup(2);
    fighters[0].lives=fighters[1].lives=1;
    players[0].x=10; players[1].x=790;
    sumo_tick();
    assert(result.count==2);
    setup(2);
    players[0].x=350; players[1].x=450;
    players[0].y=players[1].y=300;
    fighters[1].lives=2;
    for (int i=0;i<4500;i++) sumo_tick();
    assert(radius==62 && phase==PHASE_ENDED && players[0].match_points==1);
    puts("Voting and Cosmic Sumo passed");
}
