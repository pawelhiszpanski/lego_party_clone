#include <sys/socket.h>
#include <sys/random.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <stdio.h>
#include <limits.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <pthread.h>
#include <time.h>
#include <math.h>
#include <errno.h>

#define PORT_DEFAULT       5000
#define MAX_CLIENTS        10
#define MAX_PLAYERS        4
#define MAX_COINS          6
#define ARENA_W            800
#define ARENA_H            600
#define PLAYER_SPEED       (280.f / 60.f)  // 14 units per 50 ms, integrated at 60 Hz
#define COIN_RADIUS        15
#define PLAYER_RADIUS      20
#define GAME_DURATION      30
#define HEARTBEAT_TIMEOUT  8
#define TICK_US            16667
#define ROUND_COUNTDOWN    180
#define ROUND_FLIGHT        60
#define VOTE_DURATION      10
#define END_TICKS          336
#define BLAST_TICKS        54
#define FLOOR_COLS         8
#define FLOOR_ROWS         6
#define FLOOR_TILES        (FLOOR_COLS * FLOOR_ROWS)
#define FLOOR_WARNING      90
#define FLOOR_INTERVAL     145
#define PONG_WIN_SCORE     3
#define DEFAULT_ROUNDS     5
#define REJOIN_SECONDS     30
#define PODIUM_TICKS       900
#define PODIUM_READY_TICKS 240
#define TOKEN_BYTES        16

#define PONG_W             800
#define PONG_H             600
#define PONG_PAD_W         14
#define PONG_PAD_H         88
#define PONG_BALL_R        10
#define PONG_PAD_SPEED     28
#define PONG_TRACK_STEP    18.0f  /* units per simulation tick, independent of input rate */
#define PONG_BALL_INIT     6.5f
#define PONG_BALL_MAX      28.0f
#define PONG_ACCEL         1.055f

#define BOMB_MIN_SECONDS   15
#define BOMB_MAX_SECONDS   30
#define BOMB_PASS_RADIUS   60
#define BOMB_MIN_HOLD      90   /* ticks before bomb can be passed again */

typedef enum {
    PHASE_LOBBY  = 0,
    PHASE_VOTING = 1,
    PHASE_COINS  = 2,
    PHASE_PONG   = 3,
    PHASE_ENDED  = 4,
    PHASE_BOMB   = 5,
    PHASE_PODIUM = 6,
    PHASE_PAUSED = 7,
    PHASE_FLOOR  = 8,
    PHASE_SUMO = 9,
    PHASE_RUSH = 10,
    PHASE_RACE = 11,
    PHASE_BLASTER = 12,
    PHASE_TRAILS = 13,
    PHASE_TOWER = 14,
    PHASE_RUN = 15,
    PHASE_PIXEL = 16,
    PHASE_ICE = 17,
    PHASE_CROWN = 18, PHASE_LAVA = 19, PHASE_STACK = 20, PHASE_ROCKET = 21, PHASE_SHOP = 22, PHASE_RESCUE = 23, PHASE_ALIEN = 24
} GamePhase;

typedef enum { GAME_COINS, GAME_PONG, GAME_BOMB, GAME_RANDOM, GAME_FLOOR, GAME_SUMO, GAME_RUSH, GAME_RACE, GAME_BLASTER, GAME_TRAILS, GAME_TOWER, GAME_RUN, GAME_PIXEL, GAME_ICE, GAME_CROWN, GAME_LAVA, GAME_STACK, GAME_ROCKET, GAME_SHOP, GAME_RESCUE, GAME_ALIEN } GameMode;
enum { VOTE_COUNT = 4 };
static const GameMode pool[] = {GAME_COINS, GAME_PONG, GAME_BOMB, GAME_FLOOR, GAME_SUMO, GAME_RUSH, GAME_RACE, GAME_BLASTER, GAME_TRAILS, GAME_TOWER, GAME_RUN, GAME_PIXEL, GAME_ICE, GAME_CROWN, GAME_LAVA, GAME_STACK, GAME_ROCKET, GAME_SHOP, GAME_RESCUE, GAME_ALIEN};
enum { POOL_SIZE = sizeof pool / sizeof pool[0] };
static GameMode choices[VOTE_COUNT];



typedef struct {
    int  sock, active, is_display, player_id, closing;
} Client;

typedef struct {
    int    active;
    int    disconnected;  /* 1 = was in game, can reconnect */
    char   name[64];
    char   token[TOKEN_BYTES * 2 + 1];
    float  x, y;
    int    score, color, face, hat, team, vote;
    int    in_match, match_points, ready;
    time_t last_ping;
    int    client_idx;
} Player;

typedef struct { float x, y; int active; } Coin;

typedef struct {
    int id, lives;
    float x, y, ex, ey, length, tx, ty, nx, ny, pad;
} PongSide;

static float pad_center(const PongSide *s);

typedef struct {
    int count, serve, delay, hits, losses, missed;
    PongSide sides[MAX_PLAYERS];
    float bx, by, vx, vy;
    float py0, py1;
    float target[MAX_PLAYERS];
    int   score0, score1, winner;
    float speed;
} PongState;

typedef struct {
    int holder;       /* player id holding the bomb, -1 = none */
    int time_left;    /* seconds remaining */
    int hold_ticks;   /* ticks current holder has held it */
    int exploded;     /* 1 when bomb went off */
    float blast_x, blast_y;
} BombState;

typedef struct {
    int winners[MAX_PLAYERS], count, eliminated;
} RoundResult;

typedef struct {
    char tiles[FLOOR_TILES + 1];  /* solid, warning, gone */
    int order[FLOOR_TILES], remaining, ticks, drop_at, warned;
    int fell_at[MAX_PLAYERS];
    unsigned alive, falling;
} FallingFloor;

typedef struct {
    int host, total, round, completed, podium_ticks, quick;
    unsigned played;
    double paused_at;
    GamePhase resume_phase;
    time_t resume_until;
} Match;

static Client    clients[MAX_CLIENTS];
static Player    players[MAX_PLAYERS];
static Coin      coins[MAX_COINS];
static PongState pong;
static BombState bomb       = { .holder = -1 };
static RoundResult result   = { .eliminated = -1 };
static FallingFloor floor_game;
static Match     match      = { .host = -1, .total = DEFAULT_ROUNDS };
static GamePhase phase      = PHASE_LOBBY;
static int       time_left  = GAME_DURATION;
static int       vote_left  = VOTE_DURATION;
static int       end_ticks  = 0;
static int       last_game  = 0;

static int       countdown_ticks = 0;
static int practice, expand_ticks;
#define EXPAND_TICKS 36
static double    round_clock = 0;

static char      g_pin[8]     = "0000";

static pthread_mutex_t mutex = PTHREAD_MUTEX_INITIALIZER;

static const int   START_X[MAX_PLAYERS] = { 80, 720,  80, 720 };
static const int   START_Y[MAX_PLAYERS] = {100, 100, 500, 500 };
static const char *COLOR_NAMES[] = {"red", "blue", "green", "yellow", "orange", "purple", "pink", "cyan"};
static const char *FACE_NAMES[] = {"smile", "wink", "surprised"};
#define COLOR_COUNT (sizeof COLOR_NAMES / sizeof COLOR_NAMES[0])
static const char *HATS[] = {"none","cap","top","cowboy","army","crown","santa","wizard","cat","bunny","propeller","halo","horns","pirate","sprout"};
#define FACE_COUNT (sizeof FACE_NAMES / sizeof FACE_NAMES[0])

static unsigned reserved_colors(int except) {
    unsigned mask = 0;
    for (int i = 0; i < MAX_PLAYERS; i++)
        if (i != except && (players[i].active || players[i].disconnected))
            mask |= 1u << players[i].color;
    return mask;
}

static int is_game_phase(GamePhase current) {
    return current == PHASE_COINS || current == PHASE_PONG ||
           current == PHASE_BOMB || current == PHASE_FLOOR || current == PHASE_SUMO || current == PHASE_RUSH || current == PHASE_RACE || current == PHASE_BLASTER || current == PHASE_TRAILS || current == PHASE_TOWER || current == PHASE_RUN || current == PHASE_PIXEL || current == PHASE_ICE || current == PHASE_CROWN || current == PHASE_LAVA || current == PHASE_STACK || current == PHASE_ROCKET || current == PHASE_SHOP || current == PHASE_RESCUE || current == PHASE_ALIEN;
}

static double monotonic_seconds(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return now.tv_sec + now.tv_nsec / 1e9;
}

// Only completed, scored rounds consume a game. Training resets keep the ballot.
static int available_games(GameMode bag[POOL_SIZE]) {
    int count=0;
    for (int i=0;i<POOL_SIZE;i++)
        if (!(match.played & (1u<<pool[i]))) bag[count++]=pool[i];
    return count;
}

static void draw_choices(void) {
    GameMode bag[POOL_SIZE];
    int count=available_games(bag);
    // Matches currently have at most eight rounds.
    if (count<3) {
        match.played=0;
        count=available_games(bag);
    }
    for (int i=0;i<3;i++) {
        int j=i+rand()%(count-i);
        choices[i]=bag[j];
        bag[j]=bag[i];
    }
    choices[3]=GAME_RANDOM;
}

static int elapsed_round_seconds(double now) {
    int elapsed = (int)(now - round_clock);
    round_clock += elapsed;
    return elapsed;
}

static void spawn_coin(int i) {
    coins[i].x = 60 + rand() % (ARENA_W - 120);
    coins[i].y = 60 + rand() % (ARENA_H - 120);
    coins[i].active = 1;
}

static void send_frame(int sock, const char *msg, int snapshot) {
    size_t size = strlen(msg), left = size;
    while (left > 0) {
        ssize_t sent = send(sock, msg, left, MSG_NOSIGNAL | MSG_DONTWAIT);
        if (sent < 0 && errno == EINTR) continue;
        if (sent <= 0) {
            /* A snapshot can be skipped only before any of it reaches the stream. */
            if (sent < 0 && (errno == EAGAIN || errno == EWOULDBLOCK) && snapshot && left == size)
                return;
            shutdown(sock, SHUT_RDWR);
            return;
        }
        msg += sent;
        left -= (size_t)sent;
    }
}

static void send_text(int sock, const char *msg) {
    send_frame(sock, msg, 0);
}

static void broadcast(const char *msg) {
    for (int i = 0; i < MAX_CLIENTS; i++)
        if (clients[i].active) send_frame(clients[i].sock, msg, 1);
}

static void escape_json_name(const char *name, char *out) {
    for (const unsigned char *ch = (const unsigned char *)name; *ch; ch++) {
        if (*ch < 0x20) {
            snprintf(out, 7, "\\u%04x", (unsigned)*ch);
            out += 6;
        } else {
            if (*ch == '"' || *ch == '\\') *out++ = '\\';
            *out++ = (char)*ch;
        }
    }
    *out = '\0';
}

static void build_match_json(char *buf, int sz) {
    int ids[MAX_PLAYERS], count = 0;
    for (int id = 0; id < MAX_PLAYERS; id++) {
        if (!players[id].in_match) continue;
        int i = count++;
        while (i > 0 && players[ids[i-1]].match_points < players[id].match_points) {
            ids[i] = ids[i-1];
            i--;
        }
        ids[i] = id;
    }
    int wait_left = phase == PHASE_PAUSED ? (int)(match.resume_until - time(NULL)) : 0;
    int p = snprintf(buf, sz,
        "{\"host\":%d,\"total\":%d,\"round\":%d,\"completed\":%d,\"wait_left\":%d,"
        "\"podium_ticks\":%d,\"quick\":%s,\"lobby_ready\":%s,\"standings\":[",
        match.host, match.total, match.round, match.completed, wait_left > 0 ? wait_left : 0,
        match.podium_ticks, match.quick ? "true" : "false", match.podium_ticks >= PODIUM_READY_TICKS ? "true" : "false");
    int rank = 0;
    for (int i = 0; i < count; i++) {
        Player *player = &players[ids[i]];
        int gained = 0;
        if (phase == PHASE_ENDED)
            for (int j = 0; j < result.count; j++)
                if (result.winners[j] == ids[i]) gained = 1;
        if (i == 0 || player->match_points != players[ids[i-1]].match_points) rank = i + 1;
        char name[sizeof player->name * 6];
        escape_json_name(player->name, name);
        p += snprintf(buf+p, sz-p,
            "%s{\"id\":%d,\"name\":\"%s\",\"color\":\"%s\",\"face\":\"%s\",\"hat\":\"%s\",\"points\":%d,\"gained\":%d,\"rank\":%d,\"active\":%s}",
            i == 0 ? "" : ",", ids[i], name, COLOR_NAMES[player->color],
            FACE_NAMES[player->face], HATS[player->hat], player->match_points, gained, rank, player->active ? "true" : "false");
    }
    snprintf(buf+p, sz-p, "]}");
}

typedef struct {
    int lives, cooldown, dash, shield, out, input;
    float ax, ay, vx, vy;
} Fighter;
static Fighter fighters[MAX_PLAYERS];
static int sumo_ticks, impacts;
static float radius;

enum { RUSH_COLS=16, RUSH_ROWS=12, RUSH_SIZE=RUSH_COLS*RUSH_ROWS, RUSH_SECONDS=45 };
static struct {
    char cells[RUSH_SIZE+1];
    int ticks, pickup, kind, boost[MAX_PLAYERS], input[MAX_PLAYERS];
    float dx[MAX_PLAYERS], dy[MAX_PLAYERS];
} rush;

static void finish_round(void);
#include "racers.h"
static void finish_by_score(void);
#include "blaster.h"
#include "trails.h"
#include "tower.h"
#include "run.h"
#include "pixel.h"
#include "ice.h"
#include "crown.h"
#include "lava.h"
#include "stack.h"
#include "alien.h"
static int active_players(void);
#include "rescue.h"
#include "shop.h"
#include "rocket.h"

static void count_votes(int counts[VOTE_COUNT]) {
    for (int i = 0; i < MAX_PLAYERS; i++)
        if (players[i].active && players[i].vote >= 0)
            counts[players[i].vote]++;
}

static void build_json(char *buf, int sz) {
    static const char *const rules[] = {
        [PHASE_COINS] = "Collect the most coins before time runs out.",
        [PHASE_PONG] = "Move your paddle to help your team score three goals.",
        [PHASE_BOMB] = "Move close to another player to pass the bomb before it explodes.",
        [PHASE_CROWN] = "Dash into the carrier to steal the crown. Hold it longest in 60 seconds.",
        [PHASE_ROCKET] = "Reach the shuttle! Below the screen, follow your triangle and use stronger NITRO.",
        [PHASE_SHOP] = "Deliver to your corner (+3, wrong −2). Drop an item without penalty.",
        [PHASE_RESCUE] = "Land upright on the white pad and hold for one second.",
        [PHASE_ALIEN] = "Hold the beam over an animal. Ram another UFO to interrupt its beam.",
        [PHASE_STACK] = "Tap to stack floors. The tallest building wins.",
        [PHASE_LAVA] = "Climb to level 36 or be the last survivor. Green boosts jumps, blue boosts speed.",
        [PHASE_ICE] = "Aim and lock your power. Score where you stop over three slides.",
        [PHASE_PIXEL] = "Copy the top grid. Use arrows to move and tap to paint or erase. Finish three first!",
        [PHASE_RUN] = "Auto-run! Steer up or down. Jump over barriers and dodge the hammers.",
        [PHASE_TOWER] = "Bring bricks home. Grab a rocket, aim at a tower with the stick and fire!",
        [PHASE_TRAILS] = "Turn left or right. Avoid the walls and all trails, including yours!",
        [PHASE_BLASTER] = "Hold FIRE to shoot visible rivals. Dodge incoming lasers. Most KOs wins!",
        [PHASE_RACE] = "Three laps. Steer into turns and release drift for a boost.",
        [PHASE_RUSH] = "Paint the most tiles in 45 seconds. Steal your rivals' colors!",
        [PHASE_SUMO] = "Dash to knock rivals out. Three lives. Last one standing wins.",
        [PHASE_FLOOR] = "Move off cracked tiles to be the last player standing."
    };
    int counts[VOTE_COUNT] = {0};
    count_votes(counts);
    int votes_arr[MAX_PLAYERS];
    for (int i = 0; i < MAX_PLAYERS; i++)
        votes_arr[i] = players[i].active ? players[i].vote : -1;
    int p = snprintf(buf, sz,
        "{\"phase\":%d,\"practice\":%s,\"expand_ticks\":%d,\"time_left\":%d,\"vote_left\":%d,"
        "\"result_seconds\":%d,\"result_ticks\":%d,\"flight_ticks\":%d,\"countdown_ticks\":%d,\"round_rule\":\"%s\",\"reserved_colors\":%u,"
        "\"last_game\":%d,\"va\":%d,\"vb\":%d,\"vc\":%d,\"vd\":%d,\"choices\":[%d,%d,%d,%d],"
        "\"votes\":[%d,%d,%d,%d],\"players\":[",
        phase, practice && is_game_phase(phase) ? "true":"false", expand_ticks, practice ? 0 : time_left, vote_left,
        phase == PHASE_ENDED ? (END_TICKS - end_ticks + 59) / 60 : 0,
        phase == PHASE_ENDED ? end_ticks : 0,
        practice && is_game_phase(phase) ? countdown_ticks : is_game_phase(phase) && countdown_ticks > ROUND_COUNTDOWN ? countdown_ticks - ROUND_COUNTDOWN : 0,
        !practice && is_game_phase(phase) ? (countdown_ticks > ROUND_COUNTDOWN ? ROUND_COUNTDOWN : countdown_ticks) : 0,
        phase==PHASE_PONG && pong.count>2 && countdown_ticks ? "Protect your side. Three lives. Last player standing wins." :
        countdown_ticks && is_game_phase(phase) ? rules[phase] : "",
        phase == PHASE_LOBBY ? reserved_colors(-1) : 0, last_game,
        counts[0], counts[1], counts[2], counts[3], choices[0], choices[1], choices[2], choices[3],
        votes_arr[0], votes_arr[1], votes_arr[2], votes_arr[3]);

    int first = 1;
    for (int i = 0; i < MAX_PLAYERS; i++) {
        if (!players[i].active) continue;
        if (!first) buf[p++] = ',';
        first = 0;
        char name[sizeof players[i].name * 6];
        escape_json_name(players[i].name, name);
        p += snprintf(buf+p, sz-p,
            "{\"id\":%d,\"name\":\"%s\",\"x\":%.0f,\"y\":%.0f,"
            "\"score\":%d,\"color\":\"%s\",\"face\":\"%s\",\"hat\":\"%s\",\"team\":%d,\"ready\":%d}",
            i, name, players[i].x, players[i].y,
            practice ? 0 : players[i].score, COLOR_NAMES[players[i].color],
            FACE_NAMES[players[i].face], HATS[players[i].hat], players[i].team, players[i].ready);
    }
    p += snprintf(buf+p, sz-p, "],\"coins\":[");
    first = 1;
    for (int i = 0; i < MAX_COINS; i++) {
        if (!coins[i].active) continue;
        if (!first) buf[p++] = ',';
        first = 0;
        p += snprintf(buf+p, sz-p,
            "{\"x\":%.0f,\"y\":%.0f}", coins[i].x, coins[i].y);
    }
    p += snprintf(buf+p, sz-p,
        "],\"pong\":{\"bx\":%.1f,\"by\":%.1f,"
        "\"py0\":%.1f,\"py1\":%.1f,"
        "\"s0\":%d,\"s1\":%d,\"win\":%d,\"spd\":%.1f,"
        "\"hits\":%d,\"losses\":%d,\"missed\":%d,\"sides\":[",
        pong.bx, pong.by, pong.py0, pong.py1, pong.score0, pong.score1,
        pong.winner, pong.speed, pong.hits, pong.losses, pong.missed);
    if (pong.count>2 && last_game==GAME_PONG) {
        for (int i=0; i<pong.count; i++) {
            const PongSide *s = &pong.sides[i];
            float mid = pad_center(s);
            p += snprintf(buf+p, sz-p,
                "%s{\"id\":%d,\"lives\":%d,\"pad\":%.1f,\"x\":%.0f,\"y\":%.0f,"
                "\"ex\":%.0f,\"ey\":%.0f,\"px\":%.1f,\"py\":%.1f}",
                i ? "," : "", s->id, s->lives, s->pad, s->x,s->y,s->ex,s->ey,
                s->x+mid*s->tx-16*s->nx, s->y+mid*s->ty-16*s->ny);
        }
    }
    p += snprintf(buf+p, sz-p, "]},"
        "\"bomb\":{\"holder\":%d,\"exploded\":%d,"
        "\"blast_x\":%.0f,\"blast_y\":%.0f,\"blast_progress\":%.3f},"
        "\"pin\":\"%s\",\"result\":{\"winners\":[",
        bomb.holder, bomb.exploded, bomb.blast_x, bomb.blast_y,
        bomb.exploded ? fminf(1.0f, (float)end_ticks / BLAST_TICKS) : 1.0f,
        g_pin);
    char name[sizeof players[0].name * 6];
    for (int i = 0; i < result.count; i++) {
        escape_json_name(players[result.winners[i]].name, name);
        p += snprintf(buf+p, sz-p, "%s\"%s\"", i == 0 ? "" : ",", name);
    }
    if (result.eliminated >= 0) {
        escape_json_name(players[result.eliminated].name, name);
        p += snprintf(buf+p, sz-p, "],\"eliminated\":\"%s\"}", name);
    } else {
        p += snprintf(buf+p, sz-p, "],\"eliminated\":null}");
    }
    if (phase == PHASE_FLOOR || (phase == PHASE_ENDED && last_game == GAME_FLOOR)) {
        p += snprintf(buf+p, sz-p,
            ",\"floor\":{\"cols\":%d,\"rows\":%d,\"tiles\":\"%s\",\"alive\":%u,"
            "\"ticks\":%d,\"fell_at\":[%d,%d,%d,%d]}",
            FLOOR_COLS, FLOOR_ROWS, floor_game.tiles, floor_game.alive, floor_game.ticks,
            floor_game.fell_at[0], floor_game.fell_at[1], floor_game.fell_at[2], floor_game.fell_at[3]);
    }
    if (phase==PHASE_SUMO || (phase==PHASE_ENDED && last_game==GAME_SUMO)) {
        p += snprintf(buf+p, sz-p, ",\"sumo\":{\"radius\":%.2f,\"hits\":%d,\"fighters\":[",radius,impacts);
        for (int i=0;i<MAX_PLAYERS;i++) {
            Fighter f = fighters[i];
            p += snprintf(buf+p, sz-p, "%s{\"lives\":%d,\"cooldown\":%d,\"dash\":%d,\"shield\":%d,\"out\":%d}",
                          i?",":"",f.lives,f.cooldown,f.dash,f.shield,f.out);
        }
        p += snprintf(buf+p, sz-p, "]}");
    }
    if (phase==PHASE_RUSH || (phase==PHASE_ENDED && last_game==GAME_RUSH)) {
        p += snprintf(buf+p, sz-p,
            ",\"rush\":{\"cells\":\"%s\",\"pickup\":%d,\"kind\":%d,\"boost\":[%d,%d,%d,%d]}",
            rush.cells,rush.pickup,rush.kind,rush.boost[0],rush.boost[1],rush.boost[2],rush.boost[3]);
    }
    if (phase==PHASE_RACE || (phase==PHASE_ENDED && last_game==GAME_RACE))
        p += race_json(buf+p,sz-p);
    if (phase==PHASE_BLASTER || (phase==PHASE_ENDED && last_game==GAME_BLASTER))
        p+=blaster_json(buf+p,sz-p);
    if (phase==PHASE_TRAILS || (phase==PHASE_ENDED && last_game==GAME_TRAILS))
        p+=trails_json(buf+p,sz-p);
    if (phase==PHASE_CROWN || (phase==PHASE_ENDED && last_game==GAME_CROWN))
        p+=crown_json(buf+p,sz-p);
    if (phase==PHASE_ROCKET || (phase==PHASE_ENDED && last_game==GAME_ROCKET))
        p+=rocket_json(buf+p,sz-p);
    if (phase==PHASE_SHOP || (phase==PHASE_ENDED && last_game==GAME_SHOP))
        p+=shop_json(buf+p,sz-p);
    if (phase==PHASE_RESCUE || (phase==PHASE_ENDED && last_game==GAME_RESCUE))
        p+=rescue_json(buf+p,sz-p);
    if (phase==PHASE_ALIEN || (phase==PHASE_ENDED && last_game==GAME_ALIEN))
        p+=alien_json(buf+p,sz-p);
    if (phase==PHASE_STACK || (phase==PHASE_ENDED && last_game==GAME_STACK))
        p+=stack_json(buf+p,sz-p);
    if (phase==PHASE_LAVA || (phase==PHASE_ENDED && last_game==GAME_LAVA))
        p+=lava_json(buf+p,sz-p);
    if (phase==PHASE_ICE || (phase==PHASE_ENDED && last_game==GAME_ICE))
        p+=ice_json(buf+p,sz-p);
    if (phase==PHASE_PIXEL || (phase==PHASE_ENDED && last_game==GAME_PIXEL))
        p+=pixel_json(buf+p,sz-p);
    if (phase==PHASE_RUN || (phase==PHASE_ENDED && last_game==GAME_RUN))
        p+=run_json(buf+p,sz-p);
    if (phase==PHASE_TOWER || (phase==PHASE_ENDED && last_game==GAME_TOWER))
        p+=tower_json(buf+p,sz-p);
    char match_json[2560];
    build_match_json(match_json, sizeof match_json);
    snprintf(buf+p, sz-p, ",\"match\":%s}", match_json);
}

static void pong_reset_ball(int dir) {
    pong.bx    = PONG_W / 2.0f;
    pong.by    = PONG_H / 2.0f;
    pong.speed = PONG_BALL_INIT;
    float ang  = ((float)(rand() % 40) - 20.0f) * 3.14159f / 180.0f;
    pong.vx    = dir * pong.speed * cosf(ang);
    pong.vy    = pong.speed * sinf(ang);
}

/* Polygon sides run top-to-bottom or left-to-right, matching phone gestures.
 * Endpoints describe the contact line for the ball centre. */
static void side_init(int i, int id, float x, float y, float ex, float ey) {
    PongSide *s = &pong.sides[i];
    *s = (PongSide){ .id=id, .x=x, .y=y, .ex=ex, .ey=ey, .lives=3, .pad=300 };
    s->length = hypotf(ex-x, ey-y);
    s->tx = (ex-x)/s->length;
    s->ty = (ey-y)/s->length;
    s->nx = -s->ty;
    s->ny = s->tx;
    if ((400-x)*s->nx + (300-y)*s->ny < 0) {
        s->nx = -s->nx;
        s->ny = -s->ny;
    }
}

static void polygon_serve(void) {
    pong.bx = 400;
    pong.by = pong.count == 3 ? 390 : 300;
    pong.speed = 4.8f;
    do { pong.serve = (pong.serve+1) % pong.count; } while (!pong.sides[pong.serve].lives);
    PongSide *s = &pong.sides[pong.serve];
    float along = s->length * (.24f + .52f * rand() / RAND_MAX);
    float dx = s->x + along*s->tx - pong.bx;
    float dy = s->y + along*s->ty - pong.by;
    float scale = pong.speed / hypotf(dx,dy);
    pong.vx = dx*scale;
    pong.vy = dy*scale;
}

static float pad_center(const PongSide *s) {
    return 54 + (s->pad-44)/512 * (s->length-108);
}

static void polygon_tick(void) {
    int edge = -1;
    float first = 1;
    for (int i=0; i<pong.count; i++) {
        PongSide *s = &pong.sides[i];
        if (s->lives) s->pad += fmaxf(-22, fminf(22, pong.target[i]-s->pad));
        float approach = -(pong.vx*s->nx + pong.vy*s->ny);
        if (approach <= 0) continue;
        float distance = (pong.bx-s->x)*s->nx + (pong.by-s->y)*s->ny;
        float t = fmaxf(0, distance/approach);
        if (t <= first) { first = t; edge = i; }
    }
    if (pong.delay>0) { pong.delay--; return; }
    pong.bx += first*pong.vx;
    pong.by += first*pong.vy;
    if (edge < 0) return;
    PongSide *s = &pong.sides[edge];
    float along = (pong.bx-s->x)*s->tx + (pong.by-s->y)*s->ty;
    float offset = along - pad_center(s);
    if (!s->lives) {
        float vn = pong.vx*s->nx + pong.vy*s->ny;
        pong.vx -= 2*vn*s->nx;
        pong.vy -= 2*vn*s->ny;
    } else if (fabsf(offset) <= 54 + PONG_BALL_R) {
        pong.speed = fminf(14, pong.speed * PONG_ACCEL);
        float angle = fmaxf(-1, fminf(1, offset/54)) * .96f;
        pong.vx = pong.speed*(s->nx*cosf(angle) + s->tx*sinf(angle));
        pong.vy = pong.speed*(s->ny*cosf(angle) + s->ty*sinf(angle));
    } else {
        s->lives--;
        pong.missed = edge;
        pong.losses++;
        int alive = 0, last = -1;
        for (int i=0; i<pong.count; i++)
            if (pong.sides[i].lives) { alive++; last=i; }
        if (alive==1) pong.winner = last;
        else {
            polygon_serve();
            pong.delay = 28;
        }
        return;
    }
    pong.hits++;
    // A small step toward the centre keeps corner contacts inside both planes.
    pong.bx += (400-pong.bx)*.001f;
    pong.by += (300-pong.by)*.001f;
}

static void pong_init(void) {
    pong = (PongState){ .winner=-1, .missed=-1 };
    int ids[MAX_PLAYERS];
    for (int i=0; i<MAX_PLAYERS; i++) {
        players[i].team = -1;
        if (!players[i].active) continue;
        ids[pong.count] = i;
        players[i].team = pong.count;
        pong.target[pong.count++] = 300;
    }
    if (pong.count < 3) {
        pong.py0 = pong.py1 = 300;
        pong_reset_ball(1);
        return;
    }
    int triangle = pong.count==3;
    int left = triangle ? 100 : 150, right = 800-left;
    side_init(0, ids[0], triangle ? 400 : left, 50, left, 550);
    side_init(1, ids[1], triangle ? 400 : right, 50, right, 550);
    side_init(2, ids[2], left, 550, right, 550);
    if (!triangle) side_init(3, ids[3], left, 50, right, 50);
    pong.serve = rand()%pong.count;
    polygon_serve();
}

static void pong_bounce(float old_x, float old_y, float dy, float face,
                        float paddle_y, int direction) {
    /* Check where the leading edge crossed the paddle face during this tick. */
    if (pong.vx * direction >= 0 || (old_x - face) * direction < 0 ||
        (pong.bx - face) * direction > 0) return;

    float contact_y = old_y + dy * (face - old_x) / (pong.bx - old_x);
    contact_y = fmaxf(PONG_BALL_R, fminf(contact_y, PONG_H - PONG_BALL_R));
    float half = PONG_PAD_H / 2.0f;
    if (fabsf(contact_y - paddle_y) > half + PONG_BALL_R) return;

    pong.speed = fminf(pong.speed * PONG_ACCEL, PONG_BALL_MAX);
    float angle = (contact_y - paddle_y) / half * 60.0f * 3.14159f / 180.0f;
    pong.vx = direction * pong.speed * cosf(angle);
    pong.vy = pong.speed * sinf(angle);
    pong.bx = face + direction * 2;
    pong.by = contact_y;
}

static void pong_tick(void) {
    if (pong.winner >= 0) return;
    if (pong.count>2) { polygon_tick(); return; }
    for (int team = 0; team < 2; team++) {
        float *y = team ? &pong.py1 : &pong.py0;
        *y += fmaxf(-PONG_TRACK_STEP, fminf(PONG_TRACK_STEP, pong.target[team] - *y));
    }

    float old_x = pong.bx, old_y = pong.by, dy = pong.vy;
    pong.bx += pong.vx;
    pong.by += pong.vy;

    if (pong.by - PONG_BALL_R < 0) {
        pong.by = PONG_BALL_R;
        pong.vy = fabsf(pong.vy);
    }
    if (pong.by + PONG_BALL_R > PONG_H) {
        pong.by = PONG_H - PONG_BALL_R;
        pong.vy = -fabsf(pong.vy);
    }

    if (pong.vx < 0)
        pong_bounce(old_x, old_y, dy, 2 * PONG_PAD_W + PONG_BALL_R, pong.py0, 1);
    else
        pong_bounce(old_x, old_y, dy, PONG_W - 2 * PONG_PAD_W - PONG_BALL_R, pong.py1, -1);

    if (pong.bx < 0) {
        pong.score1++;
        fprintf(stderr, "[PONG] 1: %d\n", pong.score1);
        if (pong.score1 >= PONG_WIN_SCORE) { pong.winner = 1; return; }
        pong_reset_ball(1);
    }
    if (pong.bx > PONG_W) {
        pong.score0++;
        fprintf(stderr, "[PONG] 0: %d\n", pong.score0);
        if (pong.score0 >= PONG_WIN_SCORE) { pong.winner = 0; return; }
        pong_reset_ball(-1);
    }
}

static int random_active_player(void) {
    int cnt = 0, ids[MAX_PLAYERS];
    for (int i = 0; i < MAX_PLAYERS; i++)
        if (players[i].active) ids[cnt++] = i;
    return cnt > 0 ? ids[rand() % cnt] : -1;
}

static void bomb_init(void) {
    bomb.exploded  = 0;
    bomb.time_left = BOMB_MIN_SECONDS + rand() % (BOMB_MAX_SECONDS - BOMB_MIN_SECONDS + 1);
    bomb.hold_ticks = 0;
    bomb.holder = random_active_player();
    for (int i = 0; i < MAX_PLAYERS; i++)
        if (players[i].active) {
            players[i].x = START_X[i];
            players[i].y = START_Y[i];
            players[i].score = 0;
        }
    fprintf(stderr, "[BOMB] Start, holder=%d\n", bomb.holder);
}

static void bomb_tick(void) {
    if (bomb.exploded) return;
    if (bomb.holder < 0 || !players[bomb.holder].active) {
        bomb.holder = random_active_player();
        bomb.hold_ticks = 0;
        return;
    }
    bomb.hold_ticks++;

    /* try to pass: check proximity to other players */
    if (bomb.hold_ticks >= BOMB_MIN_HOLD) {
        float hx = players[bomb.holder].x;
        float hy = players[bomb.holder].y;
        float best_dist = 1e9f;
        int   best_pid  = -1;
        for (int i = 0; i < MAX_PLAYERS; i++) {
            if (i == bomb.holder || !players[i].active) continue;
            float dx = players[i].x - hx;
            float dy = players[i].y - hy;
            float d  = sqrtf(dx*dx + dy*dy);
            if (d < BOMB_PASS_RADIUS && d < best_dist) {
                best_dist = d;
                best_pid  = i;
            }
        }
        if (best_pid >= 0) {
            fprintf(stderr, "[BOMB] Pass %d -> %d\n", bomb.holder, best_pid);
            bomb.holder     = best_pid;
            bomb.hold_ticks = 0;
        }
    }
}

static int active_players(void) {
    int count = 0;
    for (int i = 0; i < MAX_PLAYERS; i++) count += players[i].active;
    return count;
}


static void floor_init(void) {
    floor_game = (FallingFloor){.remaining = FLOOR_TILES, .drop_at = 180};
    for (int i = 0; i < MAX_PLAYERS; i++) {
        floor_game.fell_at[i] = -1;
        if (!players[i].active) continue;
        floor_game.alive |= 1u << i;
        players[i].x = i % 2 ? ARENA_W - 50 : 50;
        players[i].y = i < 2 ? 50 : ARENA_H - 50;
    }
    /* Grow a connected set and remove it in reverse order so routes stay open. */
    int added[FLOOR_TILES] = {0};
    floor_game.order[0] = rand() % FLOOR_TILES;
    added[floor_game.order[0]] = 1;
    for (int count = 1; count < FLOOR_TILES; count++) {
        int frontier[FLOOR_TILES], size = 0;
        for (int i = 0; i < FLOOR_TILES; i++) {
            if (added[i]) continue;
            if ((i % FLOOR_COLS > 0 && added[i - 1]) ||
                (i % FLOOR_COLS < FLOOR_COLS - 1 && added[i + 1]) ||
                (i >= FLOOR_COLS && added[i - FLOOR_COLS]) ||
                (i < FLOOR_TILES - FLOOR_COLS && added[i + FLOOR_COLS]))
                frontier[size++] = i;
        }
        int tile = frontier[rand() % size];
        floor_game.order[count] = tile;
        added[tile] = 1;
    }
    memset(floor_game.tiles, 's', FLOOR_TILES);
}

static void sumo_init(void) {
    time_left = 75;
    sumo_ticks = impacts = 0;
    radius = 275;
    memset(fighters,0,sizeof fighters);
    int seat = 0, count = active_players();
    for (int i=0;i<MAX_PLAYERS;i++) if (players[i].active) {
        float angle = .785398f + 6.283185f * seat++ / count;
        players[i].x = 400 + 165*cosf(angle);
        players[i].y = 300 + 165*sinf(angle);
        fighters[i].lives = 3;
    }
}

static void init_mode(GameMode chosen_mode);

static void resolve_vote(void) {
    int counts[VOTE_COUNT] = {0}, max_votes = 0;
    count_votes(counts);
    for (int i = 0; i < VOTE_COUNT; i++)
        if (counts[i] > max_votes) max_votes = counts[i];
    int winners[VOTE_COUNT], nw = 0;
    for (int i = 0; i < VOTE_COUNT; i++)
        if (counts[i] == max_votes) winners[nw++] = i;
    GameMode chosen_mode = choices[winners[rand() % nw]];
    if (chosen_mode == GAME_RANDOM) {
        GameMode bag[POOL_SIZE];
        int count=available_games(bag);
        chosen_mode=bag[rand()%count];
    }

    last_game = chosen_mode;
    fprintf(stderr, "[VOTE] A=%d B=%d C=%d D=%d -> game %d\n",
            counts[0], counts[1], counts[2], counts[3], chosen_mode);

    countdown_ticks = ROUND_FLIGHT + ROUND_COUNTDOWN;
    init_mode(chosen_mode);
}

static void init_mode(GameMode chosen_mode) {

    if (chosen_mode == GAME_COINS) {
        phase     = PHASE_COINS;
        time_left = GAME_DURATION;
        for (int i = 0; i < MAX_PLAYERS; i++) players[i].score = 0;
        for (int i = 0; i < MAX_COINS;   i++) spawn_coin(i);
    } else if (chosen_mode == GAME_PONG) {
        phase = PHASE_PONG;
        for (int i = 0; i < MAX_PLAYERS; i++) players[i].score = 0;
        pong_init();
    } else if (chosen_mode == GAME_BOMB) {
        phase = PHASE_BOMB;
        bomb_init();
    } else if (chosen_mode == GAME_CROWN) {
        phase=PHASE_CROWN;
        crown_init();
    } else if (chosen_mode == GAME_ROCKET) {
        phase=PHASE_ROCKET;
        rocket_init();
    } else if (chosen_mode == GAME_SHOP) {
        phase=PHASE_SHOP;
        shop_init();
    } else if (chosen_mode == GAME_RESCUE) {
        phase=PHASE_RESCUE;
        rescue_init();
    } else if (chosen_mode == GAME_ALIEN) {
        phase=PHASE_ALIEN;
        alien_init();
    } else if (chosen_mode == GAME_STACK) {
        phase=PHASE_STACK;
        stack_init();
    } else if (chosen_mode == GAME_LAVA) {
        phase=PHASE_LAVA;
        lava_init();
    } else if (chosen_mode == GAME_ICE) {
        phase=PHASE_ICE;
        ice_init();
    } else if (chosen_mode == GAME_PIXEL) {
        phase=PHASE_PIXEL;
        pixel_init();
    } else if (chosen_mode == GAME_RUN) {
        phase=PHASE_RUN;
        run_init();
    } else if (chosen_mode == GAME_TOWER) {
        phase=PHASE_TOWER;
        tower_init();
    } else if (chosen_mode == GAME_TRAILS) {
        phase=PHASE_TRAILS;
        trails_init();
    } else if (chosen_mode == GAME_BLASTER) {
        phase=PHASE_BLASTER;
        blaster_init();
    } else if (chosen_mode == GAME_RACE) {
        phase = PHASE_RACE;
        race_init();
    } else if (chosen_mode == GAME_RUSH) {
        phase = PHASE_RUSH;
        time_left = RUSH_SECONDS;
        memset(&rush,0,sizeof rush);
        memset(rush.cells,'.',RUSH_SIZE);
        rush.pickup = -1;
    } else if (chosen_mode == GAME_SUMO) {
        phase = PHASE_SUMO;
        sumo_init();
    } else {
        phase = PHASE_FLOOR;
        floor_init();
    }
}

typedef struct { float x,y; int remaining; } Stick;
static Stick movement[MAX_PLAYERS];
static void movement_tick(void);

static void reset_round(void) {
    memset(movement,0,sizeof movement);
    practice = expand_ticks = 0;
    time_left = GAME_DURATION;
    vote_left = VOTE_DURATION;
    bomb = (BombState){ .holder = -1 };
    result = (RoundResult){ .eliminated = -1 };
    for (int i = 0; i < MAX_PLAYERS; i++) {
        players[i].score = 0;
        players[i].vote  = -1;
        players[i].team  = -1;
        if (players[i].active || players[i].in_match) {
            players[i].x = START_X[i];
            players[i].y = START_Y[i];
        }
    }
    countdown_ticks = 0;
    round_clock = monotonic_seconds();
}

static void begin_selected_game(void) {
    resolve_vote();
    practice = !match.quick;
    // resolve_vote already scheduled flight and the scored countdown.
    if (practice) countdown_ticks = ROUND_FLIGHT;
    for (int i=0;i<MAX_PLAYERS;i++) players[i].ready=0;
}

// A practice knockout or finish starts another attempt with the same crew.
// Only unanimous readiness starts a fresh, scored instance of the chosen mode.
static void restart_mode(int scored) {
    reset_round();
    init_mode(last_game);
    practice = !scored;
    if (scored) {
        expand_ticks = EXPAND_TICKS;
        countdown_ticks = ROUND_COUNTDOWN;
    }
}

static int practice_ready(void) {
    if (active_players()<2) return 0;
    for (int i=0;i<MAX_PLAYERS;i++)
        if (players[i].active && !players[i].ready) return 0;
    return 1;
}

static void reset_to_lobby(void) {
    phase = PHASE_LOBBY;
    reset_round();
    for (int i = 0; i < MAX_PLAYERS; i++) {
        players[i].in_match = 0;
        players[i].ready = 0;
        players[i].match_points = 0;
    }
    match = (Match){ .host = match.host, .total = match.total, .quick = match.quick };
    fprintf(stderr, "[SERVER] Lobby\n");
}

static void start_round(void) {
    reset_round();
    match.round = match.completed + 1;
    draw_choices();
    phase = PHASE_VOTING;
    fprintf(stderr, "[MATCH] Round %d/%d\n", match.round, match.total);
}

static void start_match(void) {
    match.played=0;
    for (int i = 0; i < MAX_PLAYERS; i++) {
        players[i].in_match = players[i].active;
        players[i].match_points = 0;
    }
    start_round();
}

static void finish_round(void) {
    if (practice) { restart_mode(0); return; }
    for (int i = 0; i < result.count; i++) players[result.winners[i]].match_points++;
    match.played |= 1u<<last_game;
    match.completed++;
    phase = PHASE_ENDED;
    end_ticks = 0;
}

static int over_missing_tile(int pid) {
    int col = (int)players[pid].x / (ARENA_W / FLOOR_COLS);
    int row = (int)players[pid].y / (ARENA_H / FLOOR_ROWS);
    return floor_game.tiles[row * FLOOR_COLS + col] == 'x';
}

static void floor_tick(void) {
    int ticks = ++floor_game.ticks;
    if (ticks == floor_game.drop_at - FLOOR_WARNING) {
        int warned = floor_game.remaining / 3 + 1;
        floor_game.warned = warned;
        for (int i = 1; i <= warned; i++)
            floor_game.tiles[floor_game.order[floor_game.remaining - i]] = 'w';
    } else if (ticks == floor_game.drop_at) {
        for (int i = 0; i < floor_game.warned; i++)
            floor_game.tiles[floor_game.order[--floor_game.remaining]] = 'x';
        floor_game.drop_at += FLOOR_INTERVAL;
    }

    int survivors[MAX_PLAYERS], fallen[MAX_PLAYERS], n_survivors = 0, n_fallen = 0;
    for (int i = 0; i < MAX_PLAYERS; i++) {
        unsigned bit = 1u << i;
        if (!(floor_game.alive & bit)) continue;
        if (!players[i].active) {
            floor_game.alive &= ~bit;
        } else if ((floor_game.falling & bit) || over_missing_tile(i)) {
            floor_game.alive &= ~bit;
            floor_game.fell_at[i] = ticks;
            fallen[n_fallen++] = i;
        } else {
            survivors[n_survivors++] = i;
        }
    }
    floor_game.falling = 0;
    if (n_survivors > 1) return;
    result.count = n_survivors ? n_survivors : n_fallen;
    memcpy(result.winners, n_survivors ? survivors : fallen, result.count * sizeof(int));
    finish_round();
}

#include "sumo.h"

static void finish_match(void) {
    practice = expand_ticks = 0;
    phase = PHASE_PODIUM;
    match.podium_ticks = 0;
}

static int crew_connected(void) {
    for (int i=0;i<MAX_PLAYERS;i++)
        if (players[i].in_match && !players[i].active) return 0;
    return active_players()>=2;
}

static void pause_match(time_t now) {
    match.resume_phase = phase;
    match.resume_until = now + REJOIN_SECONDS;
    match.paused_at = monotonic_seconds();
    phase = PHASE_PAUSED;
    memset(movement,0,sizeof movement);
    // Discard held inputs while preserving momentum and actions already in progress.
    for (int i=0;i<MAX_PLAYERS;i++) {
        fighters[i].input=rush.input[i]=cars[i].input=0;
        guns[i].input=guns[i].fire=builders[i].input=sprinters[i].input=0;
        chasers[i].input=climbers[i].input=buyers[i].input=0;
        pilots[i].input=pilots[i].jet=landers[i].input=landers[i].jet=0;
        craft[i].input=craft[i].beam=0;
    }
}

static void update_connection_state(time_t now,double tick_time) {
    if (phase==PHASE_PAUSED) {
        if (crew_connected()) {
            phase=match.resume_phase;
            round_clock+=tick_time-match.paused_at;
        } else if (now>=match.resume_until) finish_match();
    } else if ((phase==PHASE_VOTING || is_game_phase(phase)) && !crew_connected()) {
        pause_match(now);
    }
}

static void vote_tick(double now) {
    vote_left-=elapsed_round_seconds(now);
    if (vote_left>2) {
        for (int i=0;i<MAX_PLAYERS;i++)
            if (players[i].active && players[i].vote<0) return;
        vote_left=2;
        round_clock=now;
    }
    if (vote_left<=0) { vote_left=0; begin_selected_game(); }
}

static int player_for_client(int ci) {
    int pid = clients[ci].player_id;
    if (pid < 0 || pid >= MAX_PLAYERS || !players[pid].active || players[pid].client_idx != ci)
        return -1;
    return pid;
}

static void detach_player(int ci) {
    int pid = player_for_client(ci);
    clients[ci].player_id = -1;
    if (pid < 0) return;
    players[pid].active = 0;
    players[pid].disconnected = 1;
    players[pid].client_idx = -1;
    if (pid == match.host) {
        match.host = -1;
        for (int i = 0; i < MAX_PLAYERS; i++) {
            if (!players[i].active) continue;
            match.host = i;
            break;
        }
    }
    fprintf(stderr, "[DISC] Player %d – may reconnect\n", pid);
}

static void finish_by_score(void) {
    int best_score = INT_MIN;
    for (int i = 0; i < MAX_PLAYERS; i++) {
        if (!players[i].active || players[i].score < best_score) continue;
        if (players[i].score > best_score) {
            best_score = players[i].score;
            result.count = 0;
        }
        result.winners[result.count++] = i;
    }
}

#include "color_rush.h"

static void finish_bomb(void) {
    bomb.exploded = 1;
    bomb.blast_x = players[bomb.holder].x;
    bomb.blast_y = players[bomb.holder].y;
    result.eliminated = bomb.holder;
    for (int i = 0; i < MAX_PLAYERS; i++) {
        if (!players[i].active || i == bomb.holder) continue;
        players[i].score = 1;
        result.winners[result.count++] = i;
    }
}

static void *game_loop(void *arg) {
    (void)arg;
    srand((unsigned)time(NULL));
    for (int i = 0; i < MAX_COINS; i++) spawn_coin(i);

    for (;;) {
        usleep(TICK_US);
        pthread_mutex_lock(&mutex);

        time_t now = time(NULL);
        double tick_time = monotonic_seconds();
        for (int i = 0; i < MAX_PLAYERS; i++) {
            if (players[i].active && now - players[i].last_ping > HEARTBEAT_TIMEOUT) {
                int ci = players[i].client_idx;
                detach_player(ci);
                clients[ci].closing = 1;
                shutdown(clients[ci].sock, SHUT_RDWR);
            }
        }

        if (phase == PHASE_LOBBY && active_players() >= 2) {
            int waiting = 0;
            for (int i = 0; i < MAX_PLAYERS; i++)
                if (players[i].active && !players[i].ready) waiting++;
            if (!waiting) start_match();
        }
        update_connection_state(now,tick_time);

        if (is_game_phase(phase) && expand_ticks) {
            expand_ticks--;
        } else if (practice && is_game_phase(phase) && !countdown_ticks && practice_ready()) {
            restart_mode(1);
        } else if (is_game_phase(phase) && countdown_ticks > 0) {
            if (--countdown_ticks == 0) round_clock = tick_time;
        } else if (phase == PHASE_VOTING) {
            vote_tick(tick_time);
        } else if (phase == PHASE_COINS) {
            movement_tick();
            if (!practice) time_left -= elapsed_round_seconds(tick_time);
            if (time_left <= 0) {
                time_left = 0;
                finish_by_score();
                finish_round();
                fprintf(stderr, "[COINS] Koniec!\n");
            }
        } else if (phase == PHASE_PONG) {
            pong_tick();
            if (pong.winner >= 0) {
                for (int i = 0; i < MAX_PLAYERS; i++)
                    if (players[i].active && players[i].team == pong.winner)
                        result.winners[result.count++] = i;
                finish_round();
                fprintf(stderr, "[PONG] Side %d wins!\n", pong.winner);
            }
        } else if (phase == PHASE_BOMB) {
            movement_tick();
            bomb_tick();
            if (!practice) bomb.time_left -= elapsed_round_seconds(tick_time);
            if (bomb.time_left <= 0) {
                bomb.time_left = 0;
                finish_bomb();
                fprintf(stderr, "[BOMB] Exploded on %d!\n", bomb.holder);
                finish_round();
            }
        } else if (phase == PHASE_FLOOR) {
            movement_tick();
            floor_tick();
        } else if (phase == PHASE_CROWN) {
            crown_tick();
        } else if (phase == PHASE_ROCKET) {
            rocket_tick();
        } else if (phase == PHASE_SHOP) {
            shop_tick();
        } else if (phase == PHASE_RESCUE) {
            rescue_tick();
        } else if (phase == PHASE_ALIEN) {
            alien_tick();
        } else if (phase == PHASE_STACK) {
            stack_tick();
        } else if (phase == PHASE_LAVA) {
            lava_tick();
        } else if (phase == PHASE_ICE) {
            ice_tick();
        } else if (phase == PHASE_RUN) {
            run_tick();
        } else if (phase == PHASE_TOWER) {
            tower_tick();
        } else if (phase == PHASE_TRAILS) {
            trails_tick();
        } else if (phase == PHASE_BLASTER) {
            blaster_tick();
        } else if (phase == PHASE_RACE) {
            race_tick();
        } else if (phase == PHASE_RUSH) {
            rush_tick();
        } else if (phase == PHASE_SUMO) {
            sumo_tick();
        }

        if (phase == PHASE_ENDED) {
            if (++end_ticks >= END_TICKS) {
                if (match.completed >= match.total) finish_match();
                else if (crew_connected()) start_round();
                else pause_match(now);
            }
        }
        if (phase == PHASE_PODIUM && ++match.podium_ticks >= PODIUM_TICKS) reset_to_lobby();

        char json[12288], msg[12320];
        build_json(json, sizeof(json));
        snprintf(msg, sizeof(msg), "STATE:%s\n", json);
        broadcast(msg);

        pthread_mutex_unlock(&mutex);
    }
    return NULL;
}

static void clamp_player(int pid) {
    float r = PLAYER_RADIUS;
    if (players[pid].x < r)           players[pid].x = r;
    if (players[pid].x > ARENA_W - r) players[pid].x = ARENA_W - r;
    if (players[pid].y < r)           players[pid].y = r;
    if (players[pid].y > ARENA_H - r) players[pid].y = ARENA_H - r;
}

static void check_coins(int pid) {
    float cap = COIN_RADIUS + PLAYER_RADIUS;
    for (int i = 0; i < MAX_COINS; i++) {
        if (!coins[i].active) continue;
        float dx = players[pid].x - coins[i].x;
        float dy = players[pid].y - coins[i].y;
        if (dx*dx + dy*dy < cap*cap) { players[pid].score++; spawn_coin(i); }
    }
}

static void apply_action_analog(int pid, float ax, float ay) {
    if (!players[pid].active || !isfinite(ax) || !isfinite(ay)) return;
    float length=fmaxf(1,hypotf(ax,ay));
    movement[pid]=(Stick){ax/length,ay/length,9};
}

static void apply_action(int pid, const char *dir) {
    int x=(strchr(dir,'R')!=NULL)-(strchr(dir,'L')!=NULL);
    int y=(strchr(dir,'D')!=NULL)-(strchr(dir,'U')!=NULL);
    apply_action_analog(pid,x,y);
}

static void movement_tick(void) {
    for(int i=0;i<MAX_PLAYERS;i++) {
        Stick *s=&movement[i];
        if(!players[i].active || !s->remaining) continue;
        if(phase==PHASE_FLOOR && !(floor_game.alive & (1u<<i))) continue;
        s->remaining--;
        if(!s->x && !s->y) continue;
        players[i].x+=s->x*PLAYER_SPEED;
        players[i].y+=s->y*PLAYER_SPEED;
        clamp_player(i);
        if(phase==PHASE_COINS) check_coins(i);
        if(phase==PHASE_FLOOR && over_missing_tile(i)) floor_game.falling |= 1u<<i;
    }
}

static int make_token(char *token) {
    unsigned char bytes[TOKEN_BYTES];
    size_t read = 0;
    while (read < sizeof bytes) {
        ssize_t n = getrandom(bytes + read, sizeof bytes - read, 0);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return 0;
        read += (size_t)n;
    }
    static const char hex[] = "0123456789abcdef";
    for (size_t i = 0; i < sizeof bytes; i++) {
        token[2*i] = hex[bytes[i] >> 4];
        token[2*i + 1] = hex[bytes[i] & 15];
    }
    token[2 * TOKEN_BYTES] = '\0';
    return 1;
}

static void reply_join(int sock, int pid, int reconnect) {
    char token_line[sizeof players[0].token + 8];
    snprintf(token_line, sizeof token_line, "TOKEN:%s\n", players[pid].token);
    send_text(sock, token_line);
    char reply[32];
    snprintf(reply, sizeof(reply), "%s:%d\n", reconnect ? "RECONNECT" : "WELCOME", pid);
    send_text(sock, reply);
}

static void attach_player(int ci, int pid, int reconnect) {
    players[pid].ready = 0;
    players[pid].active = 1;
    players[pid].disconnected = 0;
    players[pid].last_ping = time(NULL);
    players[pid].client_idx = ci;
    clients[ci].player_id = pid;
    if (match.host < 0) match.host = pid;
    reply_join(clients[ci].sock, pid, reconnect);
    fprintf(stderr, "[%s] Player %d: %s\n", reconnect ? "RECONNECT" : "JOIN", pid, players[pid].name);
}

static void handle_resume(int ci, const char *request) {
    int sock = clients[ci].sock;
    size_t pin_len = strlen(g_pin);
    if (strlen(request) != pin_len + 1 + TOKEN_BYTES * 2 || request[pin_len] != ':' ||
        strncmp(request, g_pin, pin_len) != 0) {
        send_text(sock, "ERROR:Invalid return code\n");
        return;
    }
    const char *token = request + pin_len + 1;
    for (int i = 0; i < MAX_PLAYERS; i++) {
        if (strcmp(players[i].token, token) != 0) continue;
        if (player_for_client(ci) == i) {
            reply_join(sock, i, 1);
        } else if (players[i].active || player_for_client(ci) >= 0) {
            send_text(sock, "ERROR:Player already connected\n");
        } else if (phase != PHASE_LOBBY && !players[i].in_match) {
            send_text(sock, "ERROR:Wait for the next lobby\n");
        } else {
            attach_player(ci, i, 1);
        }
        return;
    }
    send_text(sock, "ERROR:Invalid return code\n");
}

static void handle_join(int ci, const char *name) {
    int sock = clients[ci].sock;
    /* Accept both JOIN:Name and JOIN:PIN:Name. */
    const char *colon = strchr(name, ':');
    if (colon) {
        size_t pin_len = (size_t)(colon - name);
        if (pin_len != strlen(g_pin) || strncmp(name, g_pin, pin_len) != 0) {
            send_text(sock, "ERROR:Wrong PIN\n");
            return;
        }
        name = colon + 1;
    }
    if (!*name || strlen(name) >= sizeof players[0].name) {
        send_text(sock, "ERROR:Invalid name\n");
        return;
    }

    int current = player_for_client(ci);
    if (current >= 0) {
        reply_join(sock, current, 0);
        return;
    }

    if (phase != PHASE_LOBBY) {
        char reply[128];
        if (phase == PHASE_PODIUM)
            snprintf(reply, sizeof reply, "ERROR:Results are on screen. Wait for the next lobby.\n");
        else
            snprintf(reply, sizeof reply, "ERROR:Match in progress (%d/%d). Wait for the next lobby.\n",
                     match.round, match.total);
        send_text(sock, reply);
        return;
    }

    int matching = -1, free_slot = -1, reusable = -1;
    for (int i = 0; i < MAX_PLAYERS; i++) {
        if ((players[i].active || players[i].disconnected) && strcmp(players[i].name, name) == 0)
            matching = i;
        if (players[i].active) continue;
        if (players[i].disconnected) {
            if (reusable < 0 || players[i].last_ping < players[reusable].last_ping) reusable = i;
        } else if (free_slot < 0) {
            free_slot = i;
        }
    }

    if (matching >= 0 && players[matching].active) {
        send_text(sock, "ERROR:Name already in use\n");
        return;
    }
    int pid = matching;
    if (pid < 0) pid = free_slot >= 0 ? free_slot : reusable;
    if (pid < 0) {
        send_text(sock, "ERROR:Room full\n");
        return;
    }
    char token[sizeof players[pid].token];
    if (!make_token(token)) {
        send_text(sock, "ERROR:Cannot create player session\n");
        return;
    }
    if (matching < 0) {
        unsigned mask = reserved_colors(pid);
        int color = pid;
        if (mask & (1u << color)) {
            color = 0;
            while (mask & (1u << color)) color++;
        }
        players[pid] = (Player){ .x = START_X[pid], .y = START_Y[pid],
                                 .vote = -1, .team = -1, .color = color };
        strcpy(players[pid].name, name);
    }
    strcpy(players[pid].token, token);
    attach_player(ci, pid, matching >= 0);
}

static void *connection_handler(void *arg) {
    int ci   = *(int *)arg; free(arg);
    int sock = clients[ci].sock;
    char buf[2048], line[1024];
    size_t buf_len = 0;

    while (1) {
        ssize_t n = recv(sock, buf + buf_len, sizeof buf - buf_len, 0);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) break;
        buf_len += (size_t)n;

        char *end = buf + buf_len;
        char *start = buf, *nl;
        while ((nl = memchr(start, '\n', (size_t)(end - start))) != NULL) {
            size_t ll = (size_t)(nl - start);
            if (ll >= sizeof line || memchr(start, '\0', ll) != NULL) goto disconnected;
            memcpy(line, start, ll);
            line[ll] = '\0';
            pthread_mutex_lock(&mutex);
            if (clients[ci].closing) {
                pthread_mutex_unlock(&mutex);
                goto disconnected;
            }
            int pid = player_for_client(ci);

            if (strncmp(line, "JOIN:", 5) == 0) {
                handle_join(ci, line + 5);
            } else if (strncmp(line, "RESUME:", 7) == 0) {
                handle_resume(ci, line + 7);
            } else if (strncmp(line, "COLOR:", 6) == 0 && pid >= 0 && phase == PHASE_LOBBY) {
                for (size_t color = 0; color < COLOR_COUNT; color++) {
                    if (strcmp(line + 6, COLOR_NAMES[color]) != 0) continue;
                    if (reserved_colors(pid) & (1u << color))
                        send_text(sock, "AVATAR_ERROR:That color is already taken\n");
                    else
                        players[pid].color = (int)color;
                    break;
                }
            } else if (strncmp(line, "FACE:", 5) == 0 && pid >= 0 && phase == PHASE_LOBBY) {
                for (size_t face = 0; face < FACE_COUNT; face++)
                    if (strcmp(line + 5, FACE_NAMES[face]) == 0) players[pid].face = (int)face;
            } else if (pid >= 0 && pid == match.host && phase == PHASE_LOBBY &&
                       (!strcmp(line,"QUICK:1") || !strcmp(line,"QUICK:0"))) {
                match.quick = line[6]=='1';
            } else if (strncmp(line, "ROUNDS:", 7) == 0 && pid >= 0 && pid == match.host &&
                       phase == PHASE_LOBBY && ll == 8) {
                int rounds = line[7] - '0';
                if (rounds == 3 || rounds == 5 || rounds == 8) match.total = rounds;
            } else if (pid >= 0 && practice && is_game_phase(phase) && !countdown_ticks &&
                       (!strcmp(line,"PRACTICE:1") || !strcmp(line,"PRACTICE:0"))) {
                players[pid].ready = line[9]=='1';
            } else if (pid >= 0 && phase == PHASE_LOBBY &&
                       (!strcmp(line, "READY:1") || !strcmp(line, "READY:0"))) {
                players[pid].ready = line[6] == '1';
            } else if (pid >= 0 && phase == PHASE_LOBBY && !strncmp(line, "AVATAR:", 7)) {
                int saved = 0;
                for (size_t color = 0; color < COLOR_COUNT; color++) {
                    if (reserved_colors(pid) & (1u << color)) continue;
                    for (size_t face = 0; face < FACE_COUNT; face++) {
                        char choice[64];
                        snprintf(choice, sizeof choice, "%s:%s", COLOR_NAMES[color], FACE_NAMES[face]);
                        size_t len = strlen(choice);
                        if (strncmp(line + 7, choice, len)) continue;
                        const char *suffix = line + 7 + len;
                        if (*suffix) {
                            if (*suffix != ':') continue;
                            size_t index = 0;
                            while (index < sizeof HATS / sizeof *HATS && strcmp(suffix+1, HATS[index])) index++;
                            if (index == sizeof HATS / sizeof *HATS) continue;
                            players[pid].hat = (int)index;
                        }
                        players[pid].color = color;
                        players[pid].face = face;
                        saved = 1;
                    }
                }
                send_text(sock, saved ? "AVATAR_SAVED\n" : "AVATAR_ERROR:Choose another available color\n");
            } else if (strcmp(line, "LOBBY") == 0 && pid >= 0 && pid == match.host &&
                       phase == PHASE_PODIUM && match.podium_ticks >= PODIUM_READY_TICKS) {
                reset_to_lobby();

            } else if (strcmp(line, "REMATCH") == 0 && pid >= 0 && pid == match.host &&
                       phase == PHASE_PODIUM && match.podium_ticks >= PODIUM_READY_TICKS) {
                if (active_players() >= 2) {
                    reset_to_lobby();
                    players[pid].ready = 1;
                }
            } else if (strncmp(line, "VOTE:", 5) == 0) {
                if (pid >= 0 && phase == PHASE_VOTING && ll == 6) {
                    char v = line[5];
                    if (v >= 'A' && v < 'A' + VOTE_COUNT) {
                        players[pid].vote = v - 'A';
                        fprintf(stderr, "[VOTE] Player %d: %c\n", pid, v);
                    }
                }

            } else if (strncmp(line, "ACTION:", 7) == 0) {
                if (pid < 0) goto done;
                players[pid].last_ping = time(NULL);
                if (countdown_ticks > 0) goto done;

                const char *payload = line + 7;

                unsigned bit = 1u << pid;
                int on_floor = phase == PHASE_FLOOR && (floor_game.alive & bit) &&
                               !(floor_game.falling & bit);
                if (phase == PHASE_CROWN) {
                    crown_input(pid,payload);
                } else if (phase == PHASE_LAVA) {
                    lava_input(pid,payload);
                } else if (phase == PHASE_ROCKET) {
                    rocket_input(pid,payload);
                } else if (phase == PHASE_SHOP) {
                    shop_input(pid,payload);
                } else if (phase == PHASE_RESCUE) {
                    rescue_input(pid,payload);
                } else if (phase == PHASE_ALIEN) {
                    alien_input(pid,payload);
                } else if (phase == PHASE_STACK) {
                    if (!strcmp(payload,"place")) stack_place(pid);
                } else if (phase == PHASE_ICE) {
                    ice_input(pid,payload);
                } else if (phase == PHASE_PIXEL) {
                    pixel_input(pid,payload);
                } else if (phase == PHASE_RUN) {
                    run_input(pid,payload);
                } else if (phase == PHASE_TOWER) {
                    tower_input(pid,payload);
                } else if (phase == PHASE_TRAILS) {
                    trails_input(pid,payload);
                } else if (phase == PHASE_BLASTER) {
                    blaster_input(pid,payload);
                } else if (phase == PHASE_RACE) {
                    race_input(pid,payload);
                } else if (phase == PHASE_RUSH) {
                    rush_input(pid,payload);
                } else if (phase == PHASE_SUMO) {
                    sumo_action(pid,payload);
                } else if (phase == PHASE_COINS || phase == PHASE_BOMB || on_floor) {
                    if (strncmp(payload, "x=", 2) == 0) {
                        float ax = 0, ay = 0;
                        sscanf(payload, "x=%f,y=%f", &ax, &ay);
                        apply_action_analog(pid, ax, ay);
                    } else {
                        apply_action(pid, payload);
                    }
                } else if (phase == PHASE_PONG && pong.winner < 0) {
                    int team  = players[pid].team;
                    if (team<0 || team>=pong.count) goto done;
                    if (pong.count>2 && pong.sides[team].lives==0) goto done;
                    float *py = pong.count>2 ? &pong.sides[team].pad : (team==0 ? &pong.py0 : &pong.py1);
                    float half = PONG_PAD_H / 2.0f;
                    if (strncmp(payload, "pad=", 4) == 0) {
                        char *end;
                        float y = strtof(payload + 4, &end);
                        if (end != payload + 4 && !*end && isfinite(y))
                            pong.target[team] = fmaxf(half, fminf(PONG_H - half, y));
                        goto done;
                    }
                    if (team>=2) {
                        if (strchr(payload,'L')) *py -= PONG_PAD_SPEED;
                        if (strchr(payload,'R')) *py += PONG_PAD_SPEED;
                    }
                    if (strchr(payload,'U')) *py -= PONG_PAD_SPEED;
                    if (strchr(payload,'D')) *py += PONG_PAD_SPEED;
                    if (*py - half < 0)      *py = half;
                    if (*py + half > PONG_H) *py = PONG_H - half;
                    pong.target[team] = *py;
                }

            } else if (strcmp(line, "PING") == 0) {
                if (pid >= 0) players[pid].last_ping = time(NULL);
                send_text(sock, "PONG\n");

            } else if (strcmp(line, "DISPLAY") == 0) {
                clients[ci].is_display = 1;
                send_text(sock, "DISPLAY_OK\n");
                fprintf(stderr, "[DISPLAY] Connected\n");
            }

            done:
            pthread_mutex_unlock(&mutex);
            start = nl + 1;
        }
        buf_len = (size_t)(end - start);
        if (buf_len >= sizeof line) break;
        memmove(buf, start, buf_len);
    }

    disconnected:
    pthread_mutex_lock(&mutex);
    detach_player(ci);
    clients[ci].active = 0;
    pthread_mutex_unlock(&mutex);
    close(sock);
    return NULL;
}

int main(int argc, char *argv[]) {
    int port = (argc > 1) ? atoi(argv[1]) : PORT_DEFAULT;

    srand((unsigned)time(NULL));
    snprintf(g_pin, sizeof(g_pin), "%04d", 1000 + rand() % 9000);

    int listenfd; struct sockaddr_in serv_addr; pthread_t tid;
    memset(clients, 0, sizeof(clients));
    memset(players, 0, sizeof(players));
    for (int i = 0; i < MAX_CLIENTS; i++) clients[i].player_id = -1;

    listenfd = socket(AF_INET, SOCK_STREAM, 0);
    if (listenfd < 0) { perror("socket"); return 1; }
    int opt = 1;
    setsockopt(listenfd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    memset(&serv_addr, 0, sizeof(serv_addr));
    serv_addr.sin_family      = AF_INET;
    serv_addr.sin_addr.s_addr = htonl(INADDR_ANY);
    serv_addr.sin_port        = htons(port);
    if (bind(listenfd, (struct sockaddr*)&serv_addr, sizeof(serv_addr)) < 0) {
        perror("bind"); return 1;
    }
    listen(listenfd, 10);
    fprintf(stderr, "[SERVER] Listening on port %d  PIN: %s\n", port, g_pin);


    pthread_create(&tid, NULL, game_loop, NULL);
    pthread_detach(tid);

    for (;;) {
        int connfd = accept(listenfd, NULL, NULL);
        if (connfd < 0) continue;
        pthread_mutex_lock(&mutex);
        int slot = -1;
        for (int i = 0; i < MAX_CLIENTS; i++)
            if (!clients[i].active) { slot = i; break; }
        if (slot >= 0) {
            clients[slot].sock      = connfd;
            clients[slot].active    = 1;
            clients[slot].is_display = 0;
            clients[slot].player_id = -1;
            clients[slot].closing   = 0;
            pthread_mutex_unlock(&mutex);
            int *a = malloc(sizeof(int)); *a = slot;
            pthread_create(&tid, NULL, connection_handler, a);
            pthread_detach(tid);
        } else {
            pthread_mutex_unlock(&mutex);
            close(connfd);
        }
    }
    return 0;
}
