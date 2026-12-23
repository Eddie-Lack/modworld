/* A test rig for the pack Trick Run: it plays the real game with the pack's script and reads a tape.
 *
 * A host and 1 to 4 players run in one process over a simulated network that delays and loses messages, as in the
 * game's own tests (Glovebox-360, g64coopdx/tests/rom/mods.c). The tape says what each player's controller holds,
 * how many frames to run, and what the script's variables must hold then. The rig adds the tape's Lua lines to the
 * end of the script. They are part of the same chunk and can read its local variables.
 *
 * A tape is a text file. Each line is one command:
 *   players N            the number of players, 1 to 4 (before "start"; 1 when left out)
 *   level N              the level's number (before "start"; 10 when left out)
 *   lua TEXT             a line of Lua for the end of the script (before "start")
 *   start                starts the session
 *   option N V           the host sets option N to V
 *   pad P BUTTONS X Y    player P's controller from now on: the buttons in hex, the stick's x and y
 *   tap P BUTTONS        player P presses these buttons for the next 2 frames of "run", then holds the pad's again
 *   run N                runs N frames
 *   num NAME OP VALUE    checks the script's global number NAME: OP is one of == != < > <= >=
 *   show P TEXT          checks that the text on player P's screen contains TEXT
 *   board L TEXT         checks that the board's line L (1 to 8) contains TEXT
 *   print NAME           prints the script's global number NAME
 *   say NAME             prints the script's global text NAME
 *   watch NAME           from now on, prints the script's global text NAME each time it changes
 *   # ...                a comment
 * At the end the rig checks that no machine saw a desync and that every hash check matched.
 *
 * Usage: rig ROM script.lua tape. Without a ROM file it prints that it was skipped and exits with 0. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "../../src/client/instances.h"

int G64Level(void);
int G64LuaActive(void);
double G64LuaGlobal(const char *name);
unsigned G64LuaStops(void);
const char *G64LuaShown(int player);
const char *G64LuaGlobalText(const char *name);
const char *G64HideBoardLine(int line);

#define MAX_PLAYERS 4
#define LATENCY 2
#define LOSS 30 /* per 1000 messages */
#define MAX_PACKETS 8192
#define DEADLINE 4
#define WINDOW 32

typedef struct {
    uint32_t at;
    int to; /* a player, or -1 for the host */
    int from;
    size_t len;
    uint8_t data[1400];
} packet;

static packet packets[MAX_PACKETS];
static int count;
static uint32_t now, rng = 24680;
static g64_ihost *host;
static g64_iclient *player[MAX_PLAYERS];
static int ids[MAX_PLAYERS];
static int players = 1, failed;
static rb_input pad[MAX_PLAYERS];
static uint16_t tapButtons[MAX_PLAYERS];
static int tapFrames[MAX_PLAYERS];
static char watchName[64], watchLast[128];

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
        else if (player[p->to])
            g64_iclient_receive(player[p->to], p->data, p->len);
    }
    count = kept;
}

static void check(int ok, const char *what) {
    printf("%s %s\n", ok ? "ok  " : "FAIL", what);
    failed |= !ok;
}

static int in_game(int p);

static void run(int frames) {
    int p;
    while (frames-- > 0) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < players; p++) {
            rb_input in = pad[p];
            if (tapFrames[p] > 0) {
                in.buttons |= tapButtons[p];
                tapFrames[p]--;
            }
            in.present = 1;
            g64_iclient_step(player[p], in);
        }
        now++;
        if (watchName[0] && in_game(0)) {
            const char *got = G64LuaGlobalText(watchName);
            if (strcmp(got, watchLast)) {
                snprintf(watchLast, sizeof watchLast, "%s", got);
                printf("     %u %s\n", (unsigned)now, got);
            }
        }
    }
}

static int in_game(int p) {
    rb_engine_game *g = p >= 0 && p < players && player[p] ? g64_iclient_game(player[p]) : NULL;
    if (!g)
        return 0;
    rb_engine_game_enter(g);
    return 1;
}

static int compare(double a, const char *op, double b) {
    if (!strcmp(op, "=="))
        return a == b;
    if (!strcmp(op, "!="))
        return a != b;
    if (!strcmp(op, "<"))
        return a < b;
    if (!strcmp(op, ">"))
        return a > b;
    if (!strcmp(op, "<="))
        return a <= b;
    if (!strcmp(op, ">="))
        return a >= b;
    return 0;
}

int main(int argc, char **argv) {
    EngineOptions opt;
    Engine *e;
    char err[256], line[2048], text[2600];
    static char extra[65536] = "\n";
    void *boot;
    uint8_t *withScript = NULL;
    unsigned long romSize = 0;
    const uint8_t *romBytes;
    FILE *rom = argc > 3 ? fopen(argv[1], "rb") : NULL, *tape, *script;
    int level = 10, started = 0, p, lineNo = 0;
    if (!rom) {
        printf("skipped: no ROM (rig ROM script.lua tape)\n");
        return 0;
    }
    fclose(rom);
    tape = fopen(argv[3], "r");
    if (!tape) {
        printf("FAIL no tape %s\n", argv[3]);
        return 1;
    }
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
    romBytes = engine_rom(e, &romSize);
    while (fgets(line, sizeof line, tape)) {
        char cmd[32] = "", a[128] = "", b[8] = "";
        int n = 0, v = 0, x = 0, y = 0;
        unsigned buttons = 0;
        double value = 0;
        size_t len = strlen(line);
        const char *rest;
        lineNo++;
        while (len > 0 && (line[len - 1] == '\n' || line[len - 1] == '\r'))
            line[--len] = 0;
        if (sscanf(line, "%31s", cmd) != 1 || cmd[0] == '#')
            continue;
        rest = line + strlen(cmd) + (line[strlen(cmd)] == ' ');
        if (!strcmp(cmd, "players") && !started) {
            players = atoi(rest);
            if (players < 1 || players > MAX_PLAYERS)
                players = 1;
        } else if (!strcmp(cmd, "level") && !started) {
            level = atoi(rest);
        } else if (!strcmp(cmd, "lua") && !started) {
            if (strlen(extra) + strlen(rest) + 2 < sizeof extra) {
                strcat(extra, rest);
                strcat(extra, "\n");
            }
        } else if (!strcmp(cmd, "start") && !started) {
            uint32_t none[16][2];
            long size;
            size_t extraSize = strlen(extra);
            script = fopen(argv[2], "rb");
            if (!script) {
                printf("FAIL no script %s\n", argv[2]);
                return 1;
            }
            fseek(script, 0, SEEK_END);
            size = ftell(script);
            fseek(script, 0, SEEK_SET);
            withScript = malloc(romSize + (size_t)size + extraSize);
            if (!withScript || fread(withScript + romSize, 1, (size_t)size, script) != (size_t)size) {
                printf("FAIL the script is not read\n");
                return 1;
            }
            fclose(script);
            memcpy(withScript, romBytes, romSize);
            memcpy(withScript + romSize + size, extra, extraSize);
            engine_set_rom(e, withScript, romSize + (size_t)size + extraSize);
            g64_instances_pack_script((unsigned)romSize, (unsigned)((size_t)size + extraSize));
            memset(none, 0, sizeof none);
            host = g64_ihost_new_with(e, boot, players, (1u << players) - 1, none, level, DEADLINE, host_send, NULL);
            for (p = 0; p < players; p++) {
                ids[p] = p;
                player[p] = g64_iclient_new_with(e, boot, players, (1u << players) - 1, none, p, level, WINDOW,
                                                 DEADLINE, player_send, &ids[p]);
                if (!player[p])
                    host = NULL;
            }
            if (!host) {
                printf("FAIL the session did not start\n");
                return 1;
            }
            started = 1;
        } else if (!started) {
            printf("FAIL line %d: %s before start\n", lineNo, cmd);
            return 1;
        } else if (!strcmp(cmd, "option") && sscanf(rest, "%d %d", &n, &v) == 2) {
            g64_ihost_set_option(host, n, v);
        } else if (!strcmp(cmd, "pad") && sscanf(rest, "%d %x %d %d", &p, &buttons, &x, &y) == 4 && p >= 0 &&
                   p < players) {
            pad[p].buttons = (uint16_t)buttons;
            pad[p].x = (int8_t)x;
            pad[p].y = (int8_t)y;
        } else if (!strcmp(cmd, "tap") && sscanf(rest, "%d %x", &p, &buttons) == 2 && p >= 0 && p < players) {
            tapButtons[p] = (uint16_t)buttons;
            tapFrames[p] = 2;
        } else if (!strcmp(cmd, "run")) {
            run(atoi(rest));
        } else if (!strcmp(cmd, "num") && sscanf(rest, "%127s %7s %lf", a, b, &value) == 3) {
            double got = in_game(0) ? G64LuaGlobal(a) : -1;
            snprintf(text, sizeof text, "line %d: %s %s %g (it is %g)", lineNo, a, b, value, got);
            check(compare(got, b, value), text);
        } else if (!strcmp(cmd, "show") && sscanf(rest, "%d", &p) == 1 && strchr(rest, ' ')) {
            const char *want = strchr(rest, ' ') + 1;
            const char *got = in_game(0) ? G64LuaShown(p) : "";
            snprintf(text, sizeof text, "line %d: player %d's text has [%s] (it is [%s])", lineNo, p, want, got);
            check(strstr(got, want) != NULL, text);
        } else if (!strcmp(cmd, "board") && sscanf(rest, "%d", &n) == 1 && strchr(rest, ' ')) {
            const char *want = strchr(rest, ' ') + 1;
            const char *got = in_game(0) ? G64HideBoardLine(n - 1) : "";
            got = got ? got : "";
            snprintf(text, sizeof text, "line %d: the board's line %d has [%s] (it is [%s])", lineNo, n, want, got);
            check(strstr(got, want) != NULL, text);
        } else if (!strcmp(cmd, "print")) {
            printf("     %s = %g\n", rest, in_game(0) ? G64LuaGlobal(rest) : -1);
        } else if (!strcmp(cmd, "watch")) {
            snprintf(watchName, sizeof watchName, "%s", rest);
        } else if (!strcmp(cmd, "say")) {
            printf("     %s = [%s]\n", rest, in_game(0) ? G64LuaGlobalText(rest) : "");
        } else {
            printf("FAIL line %d: %s\n", lineNo, line);
            failed = 1;
        }
    }
    fclose(tape);
    if (started) {
        unsigned desyncs = 0, stops = 0;
        int same = 1;
        for (p = 0; p < players; p++) {
            desyncs += g64_iclient_desyncs(player[p]);
            if (in_game(p)) {
                stops += G64LuaStops();
                same &= G64LuaActive() != 0;
            }
        }
        snprintf(text, sizeof text, "the script runs on every machine and never stopped (%u stops)", stops);
        check(same && stops == 0, text);
        snprintf(text, sizeof text, "%u desyncs, %u hash checks, %u mismatches", desyncs, g64_ihost_hash_matches(host),
                 g64_ihost_hash_mismatches(host));
        check(desyncs == 0 && g64_ihost_hash_matches(host) > 20 && g64_ihost_hash_mismatches(host) == 0, text);
    }
    printf("%s %s\n", failed ? "FAIL" : "ok  ", argv[3]);
    return failed;
}
