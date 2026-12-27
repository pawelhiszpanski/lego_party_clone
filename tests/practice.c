#define main server_main
#include "../server.c"
#undef main
#include <assert.h>

int main(void) {
    for (int n=2; n<=4; n++) {
        for (int i=0; i<4; i++) {
            players[i].active = players[i].in_match = i<n;
            players[i].match_points=2;
        }
        for (int k=0; k<POOL_SIZE; k++) {
            start_round();
            choices[0]=pool[k];
            for (int i=0; i<n; i++) {
                players[i].ready=1;
                players[i].vote=0;
            }
            begin_selected_game();
            GamePhase chosen=phase;
            assert(last_game==(int)pool[k] && practice && countdown_ticks==ROUND_FLIGHT);
            countdown_ticks=0;
            char json[12288];
            players[0].score=123;
            build_json(json,sizeof json);
            assert(strstr(json,"\"practice\":true") && strstr(json,"\"time_left\":0"));
            assert(!strstr(json,"\"score\":123"));
            for (int i=0; i<n; i++) {
                assert(!players[i].ready && !practice_ready());
                players[i].ready=1;
            }
            players[n-1].ready=0;
            result.count=1;
            result.winners[0]=0;
            finish_round();
            assert(phase==chosen && practice && !countdown_ticks && !match.completed);
            assert(players[0].ready && !practice_ready() && !result.count);
            players[n-1].ready=1;
            assert(practice_ready());
            players[0].score=123;
            restart_mode(1);
            assert(phase==chosen && !practice && expand_ticks==EXPAND_TICKS);
            assert(countdown_ticks==ROUND_COUNTDOWN && players[0].score!=123);
            assert(!match.completed && players[0].match_points==2);

            match.quick=1;
            start_round();
            choices[0]=pool[k];
            for(int i=0;i<n;i++) players[i].vote=0;
            begin_selected_game();
            assert(phase==chosen && !practice && !expand_ticks);
            assert(countdown_ticks==ROUND_FLIGHT+ROUND_COUNTDOWN);
            build_json(json,sizeof json);
            assert(strstr(json,"\"quick\":true") && strstr(json,"\"practice\":false"));
            assert(strstr(json,"\"flight_ticks\":60") && strstr(json,"\"countdown_ticks\":180"));
            match.quick=0;
        }
    }
    puts("Practice and quick mode passed for each minigame with 2, 3 and 4 players");
}
