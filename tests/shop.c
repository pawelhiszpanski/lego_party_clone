#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    phase=PHASE_SHOP;
    for(int i=0;i<4;i++) players[i].active=players[i].in_match=1;
    shop_init();
    for(int n=0;n<100;n++) {
        refill_market();
        int seen[4]={0};
        for(int k=0;k<16;k++) seen[k/8*2+k%4/2]|=1<<stock[k];
        for(int q=0;q<4;q++) assert(seen[q]==15);
    }
    int order=buyers[0].order;
    int k=0;
    while(stock[k]!=order) k++;
    for(int i=0;i<2;i++) {
        players[i].x=235+110*(k%4);
        players[i].y=150+100*(k/4);
        shop_input(i,"buy");
    }
    assert(buyers[0].carry==order && buyers[1].carry==-1 && !players[0].score);
    players[0].x=715; players[0].y=520;
    shop_tick();
    assert(!players[0].score && buyers[0].carry==order);
    players[0].x=85; players[0].y=80;
    shop_tick();
    assert(players[0].score==3 && buyers[0].carry==-1 && buyers[0].order!=order);
    buyers[0].carry=order;
    shop_tick();
    assert(players[0].score==1);
    for(int i=0;i<4;i++) players[i].score=-4;
    players[1].score=-2;
    while(phase==PHASE_SHOP) shop_tick();
    assert(result.count==1 && result.winners[0]==1);
    puts("Shopping Chaos passed");
}
