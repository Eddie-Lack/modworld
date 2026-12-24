/* Party Games with the real game and several players, with the ROM.
 *
 * A host and up to sixteen players run in one process over a simulated network that delays and loses messages, as in
 * the game's own tests (tests/rom/hoops.c). The pack's script gets the lines of probe.lua and of one run's file
 * after its text. Every machine runs the same lines. They copy the script's state into global variables that the
 * test reads, and move gloves in the minigames that are played with the stick. The test's controllers press the
 * buttons: those presses cross the network as a player's do.
 *
 *   match  four players, 12 rounds, every minigame once, with the pack's own timings: each round's winners and the
 *          points, the match's winner, and the next match.
 *   ties   three players: every glove out in the same frame, a time that runs out, gloves that fly the same, a rope
 *          that no one pulls, and a match that two players win.
 *   join   six players, two at the start: players who join during a round, and players who leave on their turn, as
 *          a whole team, as the giant, down to one player, and back up to two.
 *   throws two players: a throw is as fast for a glove that did a cartwheel as for one that did not.
 *   many   eight players who press at random through 3000 frames.
 *   solo   one player through every minigame.
 *
 * No machine is told of a desync, every hash check of the host matches, and the script never stops.
 *
 * Usage: party ROM PACK [RUN]. Without a ROM file it prints that it was skipped and exits with 0. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "src/client/bossfree.h"
#include "src/client/instances.h"

int G64Level(void);
int G64LuaActive(void);
double G64LuaGlobal(const char *name);
const char *G64LuaGlobalText(const char *name);
const char *G64LuaShown(int player);

enum { CANVAS = 38 };
enum { WAIT, PICK, CARD, READY, PLAY, RESULT, FINAL };
enum { A = 0x8000, B = 0x4000, Z = 0x2000 };

#define MAX_PLAYERS 16
#define LATENCY 2
#define LOSS 30 /* per 1000 messages */
#define MAX_PACKETS 16384
#define DEADLINE 4
#define WINDOW 32
#define SEED 0x5EED1234u

typedef struct {
    uint32_t at;
    int to; /* a player, or -1 for the host */
    int from;
    size_t len;
    uint8_t data[1400];
} packet;

static packet packets[MAX_PACKETS];
static int count, players;
static uint32_t now, rng = 24680;
static g64_ihost *host;
static g64_iclient *player[MAX_PLAYERS];
static int ids[MAX_PLAYERS];
static int failed;
static const char *pack;
/* What each player's controller holds in the next frame. A run's drive function sets them after every frame, from
   machine 0's game. */
static unsigned press[MAX_PLAYERS];
static int stickX[MAX_PLAYERS], stickY[MAX_PLAYERS];
static void (*drive)(void);
static int stopped;

static uint32_t rnd(void) {
    rng ^= rng << 13;
    rng ^= rng >> 17;
    rng ^= rng << 5;
    return rng;
}

static void queue(int from, int to, const uint8_t *data, size_t len) {
    packet *p;
    if ((int)(rnd() % 1000) < LOSS || count >= MAX_PACKETS || len > sizeof p->data)
        return;
    p = &packets[count++];
    p->at = now + LATENCY;
    p->to = to;
    p->from = from;
    p->len = len;
    memcpy(p->data, data, len);
}

static void host_send(void *user, int to, const uint8_t *data, size_t len) {
    (void)user;
    queue(-1, to, data, len);
}

static void player_send(void *user, int to, const uint8_t *data, size_t len) {
    (void)to;
    queue(*(int *)user, -1, data, len);
}

static void deliver(void) {
    int i, kept = 0;
    for (i = 0; i < count; i++) {
        packet *p = &packets[i];
        if (p->at > now) {
            packets[kept++] = *p;
            continue;
        }
        if (p->to < 0)
            g64_ihost_receive(host, p->from, p->data, p->len);
        else if (p->to < players && player[p->to])
            g64_iclient_receive(player[p->to], p->data, p->len);
    }
    count = kept;
}

static void check(int ok, const char *what) {
    printf("%s %s\n", ok ? "ok  " : "FAIL", what);
    failed |= !ok;
}

/* Puts machine p's game in the engine. 0 when it has none. */
static int in_game(int p) {
    rb_engine_game *g = player[p] ? g64_iclient_game(player[p]) : NULL;
    if (!g)
        return 0;
    rb_engine_game_enter(g);
    return 1;
}

/* The first machine that has a game: the test reads the script's state from it. */
static int first(void) {
    int p;
    for (p = 0; p < players; p++)
        if (in_game(p))
            return p;
    return -1;
}

static int num(const char *name) {
    return (int)G64LuaGlobal(name);
}

/* The script's HUD line under the title, and the players' points. Each call's text lasts until the next call of the
   same function. */
static const char *info(void) {
    static char text[128];
    snprintf(text, sizeof text, "%s", G64LuaGlobalText("tInfo"));
    return text;
}

static const char *points(void) {
    static char text[128];
    snprintf(text, sizeof text, "%s", G64LuaGlobalText("tPts"));
    return text;
}

/* A player's stick moves a little inside the game's dead zone when the run sets no stick: the glove stays still, but
   the other machines' guesses about it are sometimes wrong, and the games go back and run frames again. */
static rb_input controller(int p, uint32_t f) {
    rb_input in;
    memset(&in, 0, sizeof in);
    in.present = 1;
    in.x = (int8_t)(stickX[p] ? stickX[p] : ((f / 13) % 2 ? 3 : -3));
    in.y = (int8_t)stickY[p];
    in.buttons = (uint16_t)press[p];
    return in;
}

static void run(int frames) {
    int p;
    while (frames-- > 0) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < players; p++)
            if (player[p])
                g64_iclient_step(player[p], controller(p, g64_iclient_frame(player[p])));
        now++;
        memset(press, 0, sizeof press);
        memset(stickX, 0, sizeof stickX);
        memset(stickY, 0, sizeof stickY);
        if (first() >= 0) {
            stopped |= !G64LuaActive();
            if (drive)
                drive();
        }
    }
}

static char *read_file(const char *name, size_t *size) {
    char path[512];
    FILE *f;
    long n;
    char *text;
    snprintf(path, sizeof path, "%s/%s", pack, name);
    f = fopen(path, "rb");
    if (!f)
        return NULL;
    fseek(f, 0, SEEK_END);
    n = ftell(f);
    fseek(f, 0, SEEK_SET);
    text = malloc((size_t)n + 1);
    if (!text || fread(text, 1, (size_t)n, f) != (size_t)n) {
        fclose(f);
        free(text);
        return NULL;
    }
    fclose(f);
    text[n] = 0;
    *size = (size_t)n;
    return text;
}

/* The pack's script with the test's lines after it, as the game reads a pack's script: after the ROM's bytes. The
   boss arenas without their bosses go after the script, as the client puts them for a pack with bosses=off. */
static uint8_t *withScript;

static int start(Engine *e, const void *boot, int n, unsigned members, const char *lines) {
    uint32_t none[16][2];
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    size_t size[3] = {0, 0, 0}, all, end, at;
    char *text[3];
    g64_boss_free arenas;
    int p, ok = 1;
    text[0] = read_file("script.lua", &size[0]);
    text[1] = read_file("tests/probe.lua", &size[1]);
    text[2] = read_file(lines, &size[2]);
    if (!text[0] || !text[1] || !text[2]) {
        check(0, "the pack's script and the test's lines are read");
        return 0;
    }
    all = size[0] + size[1] + size[2];
    end = romSize + all;
    at = (end + 7) & ~(size_t)7;
    memset(&arenas, 0, sizeof arenas);
    if (g64_boss_free_make(rom, romSize, -1, &arenas) != NULL) {
        check(0, "the boss arenas are made");
        return 0;
    }
    withScript = calloc(1, at + arenas.dataSize);
    if (!withScript) {
        check(0, "memory");
        return 0;
    }
    memcpy(withScript, rom, romSize);
    memcpy(withScript + romSize, text[0], size[0]);
    memcpy(withScript + romSize + size[0], text[1], size[1]);
    memcpy(withScript + romSize + size[0] + size[1], text[2], size[2]);
    for (p = 0; p < 3; p++)
        free(text[p]);
    g64_instances_boss_free(-1, 0, 0);
    for (p = 0; p < arenas.count; p++)
        g64_instances_boss_free(arenas.level[p], (unsigned)(at + arenas.at[p]), (unsigned)arenas.size[p]);
    memcpy(withScript + at, arenas.data, arenas.dataSize);
    end = at + arenas.dataSize;
    g64_boss_free_release(&arenas);
    engine_set_rom(e, withScript, end);
    g64_instances_pack_script((unsigned)romSize, (unsigned)all);
    g64_instances_canvas(0, SEED);
    memset(none, 0, sizeof none);
    count = 0;
    now = 0;
    players = n;
    stopped = 0;
    drive = NULL;
    host = g64_ihost_new_with(e, boot, n, members, none, CANVAS, DEADLINE, host_send, NULL);
    for (p = 0; p < MAX_PLAYERS; p++) {
        ids[p] = p;
        player[p] = NULL;
        if (p < n && ((members >> p) & 1)) {
            player[p] = g64_iclient_new_with(e, boot, n, members, none, p, CANVAS, WINDOW, DEADLINE, player_send,
                                             &ids[p]);
            ok &= player[p] != NULL;
        }
    }
    return host && ok;
}

/* Player p comes into the running session. */
static void join(Engine *e, const void *boot, int p, unsigned members) {
    uint32_t none[16][2];
    memset(none, 0, sizeof none);
    player[p] = g64_iclient_new_with(e, boot, players, members, none, p, CANVAS, WINDOW, DEADLINE, player_send, &ids[p]);
}

/* Player p leaves the session. */
static void leave(int p) {
    g64_ihost_drop(host, p);
    g64_iclient_free(player[p]);
    player[p] = NULL;
}

static void stop(Engine *e, const uint8_t *rom, unsigned long romSize) {
    int p;
    for (p = 0; p < MAX_PLAYERS; p++) {
        g64_iclient_free(player[p]);
        player[p] = NULL;
    }
    g64_ihost_free(host);
    g64_instances_pack_script(0, 0);
    g64_instances_boss_free(-1, 0, 0);
    g64_instances_canvas(0, 0);
    engine_set_rom(e, rom, romSize);
    free(withScript);
    withScript = NULL;
}

static void clean(const char *what) {
    char text[300];
    unsigned desyncs = 0;
    unsigned long long again = 0;
    int p, live = 0, noGround;
    for (p = 0; p < MAX_PLAYERS; p++)
        if (player[p]) {
            desyncs += g64_iclient_desyncs(player[p]);
            again += g64_iclient_rollback_frames(player[p]);
            live++;
        }
    first();
    noGround = num("tNoGround");
    snprintf(text, sizeof text,
             "%s: %u desyncs, %u hash checks, %u mismatches, frames run again: %s, the script runs: %s, gloves put "
             "where there is no ground: %d",
             what, desyncs, g64_ihost_hash_matches(host), g64_ihost_hash_mismatches(host),
             again > 0 ? "some" : "none", stopped ? "no" : "yes", noGround);
    check(desyncs == 0 && g64_ihost_hash_matches(host) > 20 && g64_ihost_hash_mismatches(host) == 0 &&
              (live < 2 || again > 0) && !stopped && noGround == 0,
          text);
}

/* Runs until the script is in that phase, at most limit frames. Returns the frames it took, or -1. */
static int until(int phase, int limit) {
    int frames;
    for (frames = 0; frames < limit; frames++) {
        if (first() >= 0 && num("tPhase") == phase)
            return frames;
        run(1);
    }
    return -1;
}

/* ---- The controllers of the minigames that are played with buttons */

/* How each player plays: FLAG CALL and ECHO take skill[p] right answers, then a wrong one (0: no answer at all).
   LAVA SKIP takes skill[p] jumps. TUG and LONG SHOT press A every mash[p] frames (0: never). LONG SHOT stops at
   cap[p] presses (0: no stop). */
static int skill[MAX_PLAYERS], mash[MAX_PLAYERS], cap[MAX_PLAYERS];
static int answered[MAX_PLAYERS], jumped[MAX_PLAYERS], jumps[MAX_PLAYERS], lastGame, lastRound;
/* The frames before the lava's sweep at which a controller presses A. */
#define JUMP_LEAD 7

static void buttons(void) {
    int game = num("tGame"), phase = num("tPhase"), p;
    uint32_t f = now;
    if (num("tRound") != lastRound || game != lastGame) {
        lastRound = num("tRound");
        lastGame = game;
        memset(answered, 0, sizeof answered);
        memset(jumped, 0, sizeof jumped);
        memset(jumps, 0, sizeof jumps);
    }
    if (phase != PLAY)
        return;
    for (p = 0; p < players && p < 4; p++) {
        char name[16];
        if (game == 2) {
            /* Each player answers what their own machine shows. */
            int want, calls;
            in_game(p);
            want = num("tWant");
            calls = num("tCalls");
            first();
            if (want > 0 && answered[p] != calls && skill[p] > 0) {
                int right = calls <= skill[p];
                press[p] = (want == 1) == right ? A : B;
                answered[p] = calls;
            }
        } else if (game == 4) {
            int hit = num("tHit"), n = num("tJumps");
            if (hit == JUMP_LEAD && jumped[p] != n + 1 && jumps[p] < skill[p]) {
                press[p] = A;
                jumped[p] = n + 1;
                jumps[p]++;
            }
        } else if (game == 5) {
            if (num("tTurn") == p && f % 6 == 0)
                press[p] = A;
        } else if (game == 8) {
            int next;
            snprintf(name, sizeof name, "tNext%d", p);
            next = num(name);
            if (next > 0 && f % 6 == 0 && skill[p] > 0) {
                static const unsigned keys[4] = {0, A, B, Z};
                press[p] = num("tLen") <= skill[p] ? keys[next] : keys[next % 3 + 1];
            }
        } else if (game == 11 || game == 12) {
            snprintf(name, sizeof name, "tN%d", p);
            if (mash[p] > 0 && f % (uint32_t)mash[p] == 0 && !(game == 12 && cap[p] > 0 && num(name) >= cap[p]))
                press[p] = A;
        }
    }
}

/* ---- match: four players, every minigame once */

static void match(Engine *e, const void *boot) {
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    /* The winners of rounds 1 to 12, as a bit for each player. 0: the test reads them from the script. */
    static const int want[13] = {0, 1, 3, 1, 1, 0, 3, 1, 1, 1, 0, 0, 1};
    char text[400];
    int r, total = 0;
    if (!start(e, boot, 4, 15u, "tests/match.lua"))
        return;
    drive = buttons;
    lastGame = lastRound = -1;
    skill[0] = 99, skill[1] = 99, skill[2] = 1, skill[3] = 0;
    mash[0] = 2, mash[1] = 4, mash[2] = 8, mash[3] = 0;
    for (r = 1; r <= 12; r++) {
        int frames, game, win, expect, ok;
        if (r == 2)
            skill[1] = 99; /* FLAG CALL: players 0 and 1 answer all 30 calls */
        if (r == 4)
            skill[1] = 5; /* LAVA SKIP: player 1 jumps 5 times */
        if (r == 8)
            skill[1] = 4; /* ECHO: player 1 fails at length 5 */
        if (r == 11)
            mash[0] = mash[1] = mash[2] = mash[3] = 0; /* TUG: set below, by team */
        if (r == 12)
            mash[0] = 2, mash[1] = 4, mash[2] = 8, mash[3] = 0;
        frames = until(PLAY, 2000);
        if (frames >= 0 && r == 11) {
            int red = num("tRed"), p;
            for (p = 0; p < 4; p++)
                mash[p] = (red >> p) & 1 ? 2 : 0;
        }
        frames = until(RESULT, 4000);
        run(2);
        first();
        game = num("tGame");
        win = num("tWin");
        expect = want[r];
        if (game == 5) /* LAST GARIB: one winner, whoever the row leaves */
            ok = win == 1 || win == 2 || win == 4 || win == 8;
        else if (game == 10)
            ok = win == 1 << num("tGiant");
        else if (game == 11)
            ok = win == num("tRed") && win != 0 && win != 15;
        else
            ok = win == expect;
        total += win == 1 || win == 2 || win == 4 || win == 8 ? 1 : (win ? 2 : 0);
        snprintf(text, sizeof text, "match: round %d is minigame %d, and after %d frames of play its winners are %d (%s), points %s",
                 r, game, frames, win, info(), points());
        check(frames >= 0 && game == r && ok && num("tRound") == r, text);
        if (game == 9)
            check(num("tBig") == 1, "match: BIG GLOVE: the glove on the potion is big");
        check(num("tOwn") == (game == 11 || game == 12 ? 4 : 0),
              "match: in the result only TUG and LONG SHOT keep the players' own lines");
        if (r < 12 && until(PICK, 400) < 0)
            check(0, "match: the next round's pick starts");
    }
    r = until(FINAL, 400);
    run(2);
    first();
    snprintf(text, sizeof text, "match: the final after 12 rounds: %s, points %s, %d prizes given", info(), points(),
             total);
    check(r >= 0 && strcmp(info(), "WINNER P1") == 0, text);
    check(num("tFront") == 1, "match: in the final, player 0 stands alone in the front row of the stage");
    r = until(PICK, 400);
    first();
    snprintf(text, sizeof text, "match: a new match starts by itself: round %d, points %s", num("tRound"), points());
    check(r >= 0 && num("tRound") == 1 && strcmp(points(), "0,0,0,0,0,0,0,0") == 0, text);
    clean("match");
    stop(e, rom, romSize);
}

/* ---- ties: rounds without one winner */

static void ties(Engine *e, const void *boot) {
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    static const char *const what[8] = {
        "",
        "LAVA SKIP, no glove jumps: all are out in the same frame",
        "RING BASH, every glove leaves the ring in the same frame",
        "RING BASH, no glove moves: the time runs out",
        "LONG SHOT, players 0 and 1 press as often: both win",
        "TUG, no one pulls: the time runs out",
        "LAVA SKIP, every glove jumps all 25 times: all win",
        "RING BASH, player 2 leaves the ring, then players 0 and 1 in the same frame: they share the win",
    };
    static const int want[8] = {0, 0, 0, 0, 3, 0, 7, 3};
    static const char *const line[8] = {"",     "DRAW",         "DRAW",        "DRAW", "WINNER P1 P2",
                                        "DRAW", "WINNER P1 P2 P3", "WINNER P1 P2"};
    char text[400];
    int r, p;
    if (!start(e, boot, 3, 7u, "tests/ties.lua"))
        return;
    drive = buttons;
    lastGame = lastRound = -1;
    for (r = 1; r <= 7; r++) {
        int frames, win;
        for (p = 0; p < 3; p++) {
            skill[p] = r == 6 ? 99 : 0;
            /* LONG SHOT: players 0 and 1 press 10 times each, player 2 presses 5 times. */
            mash[p] = r == 4 ? 8 : 0;
            cap[p] = r == 4 ? (p == 2 ? 5 : 10) : 0;
        }
        until(PLAY, 2000);
        frames = until(RESULT, 4000);
        run(2);
        first();
        win = num("tWin");
        snprintf(text, sizeof text, "ties: round %d, %s: after %d frames of play the winners are %d (%s), points %s", r,
                 what[r], frames, win, info(), points());
        check(frames >= 0 && win == want[r] && strcmp(info(), line[r]) == 0, text);
    }
    memset(cap, 0, sizeof cap);
    r = until(FINAL, 400);
    run(2);
    first();
    snprintf(text, sizeof text, "ties: two players win the match: %s, points %s", info(), points());
    check(r >= 0 && strcmp(info(), "WINNER P1 P2") == 0 && strcmp(points(), "30,30,10,0,0,0,0,0") == 0, text);
    clean("ties");
    stop(e, rom, romSize);
}

/* ---- join: players who join late and players who leave */

static void joins(Engine *e, const void *boot) {
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    char text[400];
    int frames, in, out, win, giant, game, p, turn;
    if (!start(e, boot, 6, 3u, "tests/join.lua"))
        return;
    /* Round 1, LAST GARIB, players 0 and 1. No one presses: each turn takes 1 when its time is up. Player 2 joins
       during the play and stands out. Player 1 leaves on their turn, and player 0 wins. */
    until(PLAY, 2000);
    run(30);
    join(e, boot, 2, 3u);
    run(120);
    first();
    in = num("tIn");
    out = num("tOut");
    snprintf(text, sizeof text,
             "join: player 2 joins during LAST GARIB: the round's players are %d, player 2 stands out (%d), points %s", in,
             (out >> 2) & 1, points());
    check(in == 3 && ((out >> 2) & 1) == 1 && num("tGame") == 5 && num("tPhase") == PLAY, text);
    for (frames = 0; frames < 600 && !(first() >= 0 && num("tTurn") == 1); frames++)
        run(1);
    turn = num("tTurn");
    leave(1);
    frames = until(RESULT, 600);
    run(2);
    first();
    win = num("tWin");
    snprintf(text, sizeof text, "join: player 1 leaves on their turn (%d): after %d frames player 0 wins (%d, %s), points %s",
             turn, frames, win, info(), points());
    check(turn == 1 && frames >= 0 && frames < 100 && win == 1, text);
    /* Round 2, TUG, players 0 and 2, one on each team. Players 3 and 4 join during the play. Player 2, a whole team,
       leaves: player 0 wins. */
    until(PICK, 400);
    until(PLAY, 2000);
    first();
    in = num("tIn");
    run(20);
    join(e, boot, 3, 3u);
    join(e, boot, 4, 3u);
    run(160);
    first();
    out = num("tOut");
    game = num("tGame");
    leave(2);
    frames = until(RESULT, 600);
    run(2);
    first();
    win = num("tWin");
    snprintf(text, sizeof text,
             "join: TUG with players %d: players 3 and 4 join and stand out (%d); player 2, a whole team, leaves: after "
             "%d frames player 0 wins (%d, %s), points %s",
             in, out, frames, win, info(), points());
    check(game == 11 && in == 5 && out == 24 && frames >= 0 && frames < 100 && win == 1, text);
    /* Round 3, GIANT TAG, players 0, 3 and 4. When the giant is not the host, the giant leaves and the runners win.
       When it is, the runners leave and the giant wins. */
    until(PICK, 400);
    until(PLAY, 2000);
    first();
    in = num("tIn");
    giant = num("tGiant");
    game = num("tGame");
    run(40);
    if (giant != 0) {
        leave(giant);
    } else {
        leave(3);
        leave(4);
    }
    frames = until(RESULT, 600);
    run(2);
    first();
    win = num("tWin");
    snprintf(text, sizeof text,
             "join: GIANT TAG with players %d, the giant is player %d; %s: after %d frames the winners are %d (%s), "
             "points %s",
             in, giant, giant ? "the giant leaves" : "the runners leave", frames, win, info(), points());
    check(game == 10 && in == 25 && frames >= 0 && frames < 100 && win == (giant ? (25 & ~(1 << giant)) : 1), text);
    /* Every other player leaves during the result. Round 4, LONG SHOT, is a round for one player, with its goal. */
    for (p = 1; p < 6; p++)
        if (player[p])
            leave(p);
    until(PICK, 400);
    drive = buttons;
    lastGame = lastRound = -1;
    mash[0] = 2;
    until(PLAY, 2000);
    first();
    in = num("tIn");
    p = num("tSolo");
    frames = until(RESULT, 600);
    run(2);
    first();
    win = num("tWin");
    snprintf(text, sizeof text,
             "join: the others leave: LONG SHOT with players %d is a round for one (%d), won with %d presses (%d, %s)", in, p,
             num("tN0"), win, info());
    check(num("tGame") == 12 && in == 1 && p == 1 && win == 1 && num("tN0") >= 40, text);
    drive = NULL;
    /* Round 5: ONLY GAME names GIANT TAG, which one player can't play: the wheel picks another minigame. Player 5
       joins during the round, and stands out when the round is still on. */
    until(PLAY, 2000);
    first();
    game = num("tGame");
    in = num("tIn");
    join(e, boot, 5, 3u);
    out = 0;
    for (frames = 0; frames < 4000 && first() >= 0 && num("tRound") == 5; frames++) {
        if (G64LuaGlobal("tHas5") == 1 && num("tPhase") <= PLAY)
            out |= num("tOut") & 32 ? 1 : 2;
        run(1);
    }
    snprintf(text, sizeof text,
             "join: one player and ONLY GAME 10: the round is minigame %d with players %d; player 5 joins: %s", game, in,
             out == 0 ? "after the round" : out == 1 ? "during the round, and stands out" : "during the round, and plays");
    check(game != 10 && game >= 1 && game <= 12 && in == 1 && out < 2, text);
    /* Round 6, RING BASH, players 0 and 5. Player 5 leaves, and player 0 wins. */
    until(PICK, 400);
    until(PLAY, 2000);
    first();
    in = num("tIn");
    out = num("tOut");
    run(40);
    leave(5);
    frames = until(RESULT, 600);
    run(2);
    first();
    win = num("tWin");
    snprintf(text, sizeof text,
             "join: RING BASH with players %d (out: %d): player 5 leaves, and after %d frames player 0 wins (%d, %s)", in,
             out, frames, win, info());
    check(num("tGame") == 1 && in == 33 && out == 0 && frames >= 0 && frames < 100 && win == 1, text);
    frames = until(FINAL, 400);
    run(2);
    first();
    snprintf(text, sizeof text, "join: the final: %s, points %s", info(), points());
    check(frames >= 0 && strcmp(info(), "WINNER P1") == 0, text);
    clean("join");
    stop(e, rom, romSize);
}

/* ---- many: eight players who press at random */

static uint32_t botRng = 13579;
static unsigned heldButtons[MAX_PLAYERS];
static int heldX[MAX_PLAYERS], heldY[MAX_PLAYERS];

static uint32_t bot_rnd(void) {
    botRng ^= botRng << 13;
    botRng ^= botRng >> 17;
    botRng ^= botRng << 5;
    return botRng;
}

static void random_pads(void) {
    int p;
    for (p = 0; p < players; p++) {
        if (bot_rnd() % 8 == 0) {
            heldX[p] = (int)(bot_rnd() % 161) - 80;
            heldY[p] = (int)(bot_rnd() % 161) - 80;
        }
        if (bot_rnd() % 3 == 0) {
            static const unsigned keys[4] = {0, A, B, Z};
            heldButtons[p] = keys[bot_rnd() % 4];
        }
        press[p] = heldButtons[p];
        stickX[p] = heldX[p] ? heldX[p] : 1;
        stickY[p] = heldY[p];
    }
}

static void many(Engine *e, const void *boot) {
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    char text[400];
    if (!start(e, boot, 8, 0xFFu, "tests/many.lua"))
        return;
    drive = random_pads;
    run(3000);
    first();
    snprintf(text, sizeof text,
             "many: 8 players press at random for 3000 frames: %d rounds and %d matches end, a round has up to %d "
             "players, points %s",
             num("tRounds"), num("tMatches"), num("tMaxIn"), points());
    check(num("tRounds") >= 4 && num("tMaxIn") == 8, text);
    clean("many");
    stop(e, rom, romSize);
}

/* ---- throws: a cartwheel raises the game's cap on a glove's speed, and a throw must not show it */

static void one_cartwheel(void) {
    if (num("tPhase") == PICK && num("tCart") == 0 && now % 20 < 2)
        press[1] = Z;
}

static void throws(Engine *e, const void *boot) {
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    char text[400];
    double top[2];
    int frames;
    if (!start(e, boot, 2, 3u, "tests/throws.lua"))
        return;
    drive = one_cartwheel;
    frames = until(PLAY, 2000);
    run(60);
    first();
    top[0] = G64LuaGlobal("tTop0"), top[1] = G64LuaGlobal("tTop1");
    snprintf(text, sizeof text,
             "throws: only player 1 did a cartwheel (%d), and the same throw moves the gloves at %.1f and %.1f units a frame",
             num("tCart"), top[0], top[1]);
    check(frames >= 0 && num("tCart") == 2 && top[0] > 10 && fabs(top[0] - top[1]) < 2, text);
    clean("throws");
    stop(e, rom, romSize);
}

/* ---- solo: one player through every minigame */

static void solo(Engine *e, const void *boot) {
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    /* The minigames that the test's player must win alone. The others may end either way. */
    static const int must[13] = {0, 0, 1, 1, 1, 0, 1, 0, 1, 1, 0, 1, 1};
    char text[400];
    int r, seen = 0;
    if (!start(e, boot, 1, 1u, "tests/solo.lua"))
        return;
    drive = buttons;
    lastGame = lastRound = -1;
    skill[0] = 99;
    mash[0] = 2;
    for (r = 1; r <= 12; r++) {
        int frames, game, win;
        until(PLAY, 2000);
        frames = until(RESULT, 4000);
        run(2);
        first();
        game = num("tGame");
        win = num("tWin");
        seen |= 1 << game;
        snprintf(text, sizeof text, "solo: round %d is minigame %d: after %d frames of play: %s, points %s", r, game, frames,
                 info(), points());
        check(frames >= 0 && num("tSolo") == 1 && game >= 1 && game <= 12 && game != 10 && (win == 1 || !must[game]) &&
                  strcmp(info(), win ? "WINNER P1" : "MISS") == 0,
              text);
        if (r < 12)
            until(PICK, 400);
    }
    snprintf(text, sizeof text, "solo: every minigame for one player was played (%d)", seen);
    check(seen == 0x1BFE, text);
    clean("solo");
    stop(e, rom, romSize);
}

int main(int argc, char **argv) {
    EngineOptions opt;
    Engine *e;
    char err[256];
    void *boot;
    const char *only = argc > 3 ? argv[3] : NULL;
    FILE *rom = argc > 2 ? fopen(argv[1], "rb") : NULL;
    if (!rom) {
        printf("skipped: no ROM (party ROM PACK)\n");
        return 0;
    }
    fclose(rom);
    pack = argv[2];
    engine_default_options(&opt);
    e = engine_create(argv[1], &opt, err, sizeof err);
    if (!e) {
        printf("FAIL the engine did not start: %s\n", err);
        return 1;
    }
    boot = malloc(engine_state_size(e));
    if (!boot) {
        printf("FAIL out of memory\n");
        return 1;
    }
    engine_save(e, boot);
    if (!only || !strcmp(only, "match"))
        match(e, boot);
    if (!only || !strcmp(only, "ties"))
        ties(e, boot);
    if (!only || !strcmp(only, "join"))
        joins(e, boot);
    if (!only || !strcmp(only, "throws"))
        throws(e, boot);
    if (!only || !strcmp(only, "many"))
        many(e, boot);
    if (!only || !strcmp(only, "solo"))
        solo(e, boot);
    printf("%s Party Games keeps its rules and the game the same on every machine\n", failed ? "FAIL" : "ok  ");
    free(boot);
    engine_free(e);
    return failed;
}
