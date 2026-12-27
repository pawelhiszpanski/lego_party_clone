#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

static void check_items(void) {
    players[0].active=players[1].active=1;
    race_init();
    Kart *a=&cars[0], *b=&cars[1];
    a->progress=2; b->progress=3;
    unsigned seen=0;
    for (int i=0;i<200;i++) {
        a->gate=-1; a->item=0;
        collect_item(0);
        seen|=1u<<a->item;
        a->item=SHIELD;
        collect_item(0);
        assert(a->item==SHIELD);
    }
    assert(seen==62);
    race_input(0,"item");
    assert(a->shield==240 && !a->item);
    hit_kart(a,MINE);
    assert(!a->shield && !a->spin && a->flash);
    a->item=ROCKET;
    race_input(0,"item");
    for (int i=0;i<36;i++) update_objects();
    assert(!b->spin && objects[0].life);
    for (int i=0;i<12;i++) update_objects();
    assert(b->spin && !a->item);
    b->spin=b->immune=0;
    b->item=MINE;
    race_input(1,"item");
    a->progress=b->progress-.32f;
    a->offset=b->offset;
    a->immune=0;
    update_objects();
    assert(a->spin && !b->spin);
    a->spin=a->immune=0;
    b->item=OIL;
    race_input(1,"item");
    update_objects();
    assert(a->slip && !b->slip);
    b->item=NITRO;
    race_input(1,"item");
    assert(b->boost==120);
    b->charge=20;
    drive(b);
    assert(b->boost==119);
    race_init();
    assert(!cars[0].item && !objects[0].life);
}

static void check_pursuit(void) {
    players[0].active=players[1].active=1;
    for(int scenario=0;scenario<4;scenario++) {
        race_init();
        Kart *a=&cars[0], *b=&cars[1];
        a->progress=1;
        b->progress=scenario==0?25:2;
        b->item=ROCKET;
        race_input(1,"item");
        assert(b->item==ROCKET && !objects[0].life);
        a->item=ROCKET;
        race_input(0,"item");
        if(scenario==1) a->progress=4;
        if(scenario==2) { b->item=SHIELD; race_input(1,"item"); }
        if(scenario==3) b->progress=1.01f;
        for(int i=0;i<37;i++) update_objects();
        assert(objects[0].life && !b->spin);
        for(int i=0;i<209 && objects[0].life;i++) {
            b->progress+=.04f;
            update_objects();
        }
        assert(!objects[0].life && !a->spin);
        if(scenario==2) assert(!b->spin && b->flash && !b->shield);
        else assert(b->spin==32 && b->immune);
    }
    race_init();
    cars[0].item=NITRO;
    race_input(0,"item");
    for(int i=0;i<120;i++) drive(&cars[0]);
    assert(!cars[0].boost && !cars[0].item);
}

int main(void) {
    check_pursuit();
    check_items();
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
