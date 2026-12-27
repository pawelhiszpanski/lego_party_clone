#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    phase=PHASE_RESCUE;
    players[0].active=players[1].active=1;
    rescue_init();
    rescue_input(0,"x=1,y=0");
    for(int t=0;t<8;t++) rescue_tick();
    float saved=landers[0].tilt;
    rescue_input(0,"x=0,y=0");
    for(int t=0;t<20;t++) rescue_tick();
    assert(saved>.3f && landers[0].tilt==saved);
    rescue_input(0,"x=-1,y=0");
    for(int t=0;t<8;t++) rescue_tick();
    assert(fabsf(landers[0].tilt)<.001f);
    rescue_init();
    for(int t=0;t<90;t++) rescue_tick();
    assert(beacon>=0 && beacon<7);
    int target=beacon;
    Player *a=players;
    players[1].x=target==0 ? 736:64;
    players[1].y=345;
    a->x=64+112*target; a->y=cliffs[target]+24;
    landers[0].tilt=1;
    rescue_tick();
    assert(!landers[0].hold && landers[0].vy>0);
    assert(landers[0].tilt==1);
    landers[0].tilt=0;
    for(int t=0;t<100 && landers[0].hold<35;t++) rescue_tick();
    assert(landers[0].hold==35);
    players[1].x=a->x+38; players[1].y=a->y;
    landers[1].vx=-4;
    rescue_tick();
    assert(!landers[0].hold && !a->score && landers[0].bump);
    players[1].x=target==0?736:64;
    a->x=64+112*target; a->y=cliffs[target]+24;
    landers[0]=(Lander){0};
    for(int t=0;t<59;t++) rescue_tick();
    assert(!a->score && landers[0].hold==59);
    rescue_tick();
    assert(a->score==1 && rescuer==0 && delay_ticks==60);
    for(int t=0;t<60;t++) rescue_tick();
    assert(beacon!=target && rescuer==-1);
    while(phase==PHASE_RESCUE) rescue_tick();
    assert(rescue_ticks==3600 && result.count==1 && result.winners[0]==0);
    puts("Lunar Rescue passed");
}
