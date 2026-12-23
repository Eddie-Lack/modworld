/* Runs a pack's script with the real game, with the ROM: a host and two players in one process over a simulated
 * network that delays and loses messages, as the game's own tests/rom/mods.c does.
 *
 * Usage: tdrun ROM SCRIPT LEVEL FRAMES [EXTRA [INPUTS]]
 *   EXTRA   a file of Lua lines added after the script. Every machine runs them.
 *   INPUTS  a file of lines "PLAYER FROM TO BUTTONS X Y": the player holds the buttons (hex) and the stick from frame
 *           FROM up to, not including, frame TO.
 * Every 20 frames it prints the text global tdLine of machine 0 when it changed. At the end it prints the text globals
 * tdOut1 to tdOut40 of both machines, the count of stops, and the hash checks. It exits with 1 when the machines
 * differ, when a script stopped (it prints why), or when the global tdFail is not 0. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "../../src/client/bossfree.h"
#include "../../src/client/instances.h"

int G64LuaActive(void);
double G64LuaGlobal(const char *name);
unsigned G64LuaStops(void);
const char *G64LuaShown(int player);
const char *G64LuaGlobalText(const char *name);
void G64LuaWorkPeak(long long *frame, long long *hooks);
const char *G64LuaStopLine(void);

#define PLAYERS 2
#define LATENCY 2
#define LOSS 30 /* per 1000 messages */
#define MAX_PACKETS 8192
#define DEADLINE 4
#define WINDOW 32
#define MAX_INPUTS 512

typedef struct {
    uint32_t at;
    int to; /* a player, or -1 for the host */
    int from;
    size_t len;
    uint8_t data[1400];
} packet;

typedef struct {
    int player;
    uint32_t from, to;
    unsigned buttons;
    int x, y;
} held;

static packet packets[MAX_PACKETS];
static int count;
static uint32_t now, rng = 13579;
static g64_ihost *host;
static g64_iclient *player[PLAYERS];
static int ids[PLAYERS];
static held inputs[MAX_INPUTS];
static int inputCount;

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

static rb_input controller(int p, uint32_t f) {
    rb_input in;
    int i;
    memset(&in, 0, sizeof in);
    in.present = 1;
    for (i = 0; i < inputCount; i++)
        if (inputs[i].player == p && f >= inputs[i].from && f < inputs[i].to) {
            in.buttons |= (uint16_t)inputs[i].buttons;
            in.x = (int8_t)inputs[i].x;
            in.y = (int8_t)inputs[i].y;
        }
    return in;
}

static int in_game(int p) {
    rb_engine_game *g = player[p] ? g64_iclient_game(player[p]) : NULL;
    if (!g)
        return 0;
    rb_engine_game_enter(g);
    return 1;
}

static char *read_file(const char *name, size_t *size) {
    FILE *f = fopen(name, "rb");
    char *data;
    long n;
    if (!f)
        return NULL;
    fseek(f, 0, SEEK_END);
    n = ftell(f);
    fseek(f, 0, SEEK_SET);
    data = malloc((size_t)n + 1);
    if (!data || fread(data, 1, (size_t)n, f) != (size_t)n) {
        fclose(f);
        return NULL;
    }
    fclose(f);
    data[n] = 0;
    *size = (size_t)n;
    return data;
}

int main(int argc, char **argv) {
    EngineOptions opt;
    Engine *e;
    char err[256], last[256] = "", name[16];
    void *boot;
    uint32_t none[16][2];
    unsigned long romSize = 0;
    const uint8_t *rom;
    uint8_t *with;
    char *script, *extra = NULL;
    size_t scriptSize = 0, extraSize = 0;
    int level, frames, p, i, f, failed = 0;
    long long work = 0, hooks = 0;
    unsigned desyncs;
    if (argc < 5) {
        printf("usage: tdrun ROM SCRIPT LEVEL FRAMES [EXTRA [INPUTS]]\n");
        return 2;
    }
    level = atoi(argv[3]);
    frames = atoi(argv[4]);
    script = read_file(argv[2], &scriptSize);
    if (!script) {
        printf("FAIL no script %s\n", argv[2]);
        return 1;
    }
    if (argc > 5 && argv[5][0] && strcmp(argv[5], "-") != 0) {
        extra = read_file(argv[5], &extraSize);
        if (!extra) {
            printf("FAIL no file %s\n", argv[5]);
            return 1;
        }
    }
    if (argc > 6) {
        FILE *in = fopen(argv[6], "r");
        held h;
        if (!in) {
            printf("FAIL no file %s\n", argv[6]);
            return 1;
        }
        while (inputCount < MAX_INPUTS
               && fscanf(in, "%d %u %u %x %d %d", &h.player, &h.from, &h.to, &h.buttons, &h.x, &h.y) == 6)
            inputs[inputCount++] = h;
        fclose(in);
    }
    engine_default_options(&opt);
    e = engine_create(argv[1], &opt, err, sizeof err);
    if (!e) {
        printf("skipped: the engine did not start: %s\n", err);
        return 0;
    }
    boot = malloc(engine_state_size(e));
    engine_save(e, boot);
    rom = engine_rom(e, &romSize);
    {
        /* The pack has bosses=off: the boss arenas go after the script, as the client puts them (netplay.c). */
        g64_boss_free arenas;
        size_t end = romSize + scriptSize + 1 + extraSize, at = (end + 7) & ~(size_t)7;
        memset(&arenas, 0, sizeof arenas);
        if (g64_boss_free_make(rom, romSize, -1, &arenas) != NULL) {
            printf("FAIL the boss arenas were not made\n");
            return 1;
        }
        with = calloc(1, arenas.count ? at + arenas.dataSize : end);
        memcpy(with, rom, romSize);
        memcpy(with + romSize, script, scriptSize);
        with[romSize + scriptSize] = '\n';
        if (extra)
            memcpy(with + romSize + scriptSize + 1, extra, extraSize);
        g64_instances_boss_free(-1, 0, 0);
        for (p = 0; p < arenas.count; p++)
            g64_instances_boss_free(arenas.level[p], (unsigned)(at + arenas.at[p]), (unsigned)arenas.size[p]);
        if (arenas.count) {
            memcpy(with + at, arenas.data, arenas.dataSize);
            end = at + arenas.dataSize;
        }
        g64_boss_free_release(&arenas);
        engine_set_rom(e, with, end);
    }
    g64_instances_pack_script((unsigned)romSize, (unsigned)(scriptSize + 1 + extraSize));
    /* The session's seed, as the client gives it to every game. */
    g64_instances_canvas(0, 0x5EED1234u);
    memset(none, 0, sizeof none);
    host = g64_ihost_new_with(e, boot, PLAYERS, 3u, none, level, DEADLINE, host_send, NULL);
    for (p = 0; p < PLAYERS; p++) {
        ids[p] = p;
        player[p] = g64_iclient_new_with(e, boot, PLAYERS, 3u, none, p, level, WINDOW, DEADLINE, player_send, &ids[p]);
    }
    if (!host || !player[0] || !player[1]) {
        printf("FAIL the session did not start\n");
        return 1;
    }
    for (f = 0; f < frames; f++) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < PLAYERS; p++)
            g64_iclient_step(player[p], controller(p, g64_iclient_frame(player[p])));
        now++;
        if (f % 20 == 19 && in_game(0)) {
            const char *line = G64LuaGlobalText("tdLine");
            if (line && strcmp(line, last) != 0) {
                snprintf(last, sizeof last, "%s", line);
                printf("%6d %s\n", f + 1, last);
            }
            /* A stopped script ends the run. */
            if (G64LuaStops())
                break;
        }
    }
    for (p = 0; p < PLAYERS; p++) {
        if (!in_game(p))
            continue;
        printf("machine %d: active %d, stops %u, tdFail %.0f\n", p, G64LuaActive(), G64LuaStops(), G64LuaGlobal("tdFail"));
        if (G64LuaStops())
            printf("  %s\n", G64LuaStopLine());
        failed |= G64LuaStops() != 0 || G64LuaGlobal("tdFail") != 0;
        for (i = 1; i <= 40; i++) {
            const char *text;
            snprintf(name, sizeof name, "tdOut%d", i);
            text = G64LuaGlobalText(name);
            if (text && text[0])
                printf("  %s: %s\n", name, text);
        }
    }
    in_game(0);
    G64LuaWorkPeak(&work, &hooks);
    desyncs = g64_iclient_desyncs(player[0]) + g64_iclient_desyncs(player[1]);
    printf("%u desyncs, %u hash checks, %u mismatches, a frame's work up to %lld of 2000000\n", desyncs,
           g64_ihost_hash_matches(host), g64_ihost_hash_mismatches(host), work);
    failed |= desyncs != 0 || g64_ihost_hash_mismatches(host) != 0;
    printf("%s\n", failed ? "FAIL" : "ok");
    return failed;
}
