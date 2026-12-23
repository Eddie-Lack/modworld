/* A runner for trying a pack's script with the real game: a host and N players in one process, as tests/rom/rules.c.
 * Usage: brawlrun ROM SCRIPT EXTRA PLAYERS LEVEL FRAMES INPUTS [opt=value ...]
 * INPUTS has lines "player from to x y buttonsHex", and may have a line "R seed from": random inputs for every player
 * from that frame on. EXTRA is Lua text that the runner adds after the script; a test counts its checks in the globals
 * T_PASS and T_FAIL. The program ends with 0 when the script runs, no check failed and the machines agree. With
 * BRAWL_LOG set, the game's log goes to stderr. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "src/client/instances.h"
#include "src/client/bossfree.h"
#include "src/rollback/engine_game.h"

int G64Level(void);
int G64LuaActive(void);
double G64LuaGlobal(const char *name);
const char *G64LuaShown(int player);
extern int engine_verbose;

#define MAX_PLAYERS 8
#define LATENCY 2
#define LOSS 30
#define MAX_PACKETS 16384
#define DEADLINE 4
#define WINDOW 32

typedef struct {
    uint32_t at;
    int to, from;
    size_t len;
    uint8_t data[1400];
} packet;

static packet packets[MAX_PACKETS];
static int count, players;
static uint32_t now, rng = 24680;
static g64_ihost *host;
static g64_iclient *player[MAX_PLAYERS];
static int ids[MAX_PLAYERS];

typedef struct { int p; uint32_t from, to; int x, y; unsigned buttons; } span;
static span spans[4096];
static int nspans;

static uint32_t rnd(void) { rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5; return rng; }

static void queue(int from, int to, const uint8_t *data, size_t len) {
    packet *p;
    if ((players > 1 && (int)(rnd() % 1000) < LOSS) || count >= MAX_PACKETS || len > sizeof p->data)
        return;
    p = &packets[count++];
    p->at = now + LATENCY; p->to = to; p->from = from; p->len = len;
    memcpy(p->data, data, len);
}
static void host_send(void *user, int to, const uint8_t *data, size_t len) { (void)user; queue(-1, to, data, len); }
static void player_send(void *user, int to, const uint8_t *data, size_t len) { (void)to; queue(*(int *)user, -1, data, len); }

static void deliver(void) {
    int i, kept = 0;
    for (i = 0; i < count; i++) {
        packet *p = &packets[i];
        if (p->at > now) { packets[kept++] = *p; continue; }
        if (p->to < 0) g64_ihost_receive(host, p->from, p->data, p->len);
        else if (p->to < players && player[p->to]) g64_iclient_receive(player[p->to], p->data, p->len);
    }
    count = kept;
}

/* With a line "R seed from" in INPUTS, every player presses buttons at random from that frame on. */
static uint32_t randomSeed, randomFrom;

static uint32_t mix(uint32_t v) {
    v ^= v >> 16; v *= 0x7feb352du; v ^= v >> 15; v *= 0x846ca68bu; v ^= v >> 16;
    return v;
}

static rb_input controller(int p, uint32_t f) {
    rb_input in;
    int i;
    memset(&in, 0, sizeof in);
    in.present = 1;
    if (randomSeed && f >= randomFrom) {
        uint32_t slow = mix(randomSeed + (uint32_t)p * 7919u + (f / 12) * 104729u);
        uint32_t fast = mix(randomSeed * 31u + (uint32_t)p * 15485863u + (f / 3) * 32452843u);
        in.x = (int8_t)((int)(slow & 0xFF) - 128) * 5 / 8;
        in.y = (int8_t)((int)((slow >> 8) & 0xFF) - 128) * 5 / 8;
        if (fast % 5 == 0) in.buttons |= 0x4000;
        if (fast % 11 == 1) in.buttons |= 0x8000;
        if (fast % 13 == 2) in.buttons |= 0x2000;
        if ((slow >> 16) % 9 == 0) in.buttons |= 0x0010;
        if ((slow >> 20) % 7 == 0) in.buttons |= 0x4000;
    }
    for (i = 0; i < nspans; i++)
        if (spans[i].p == p && f >= spans[i].from && f < spans[i].to) {
            in.x = (int8_t)spans[i].x; in.y = (int8_t)spans[i].y; in.buttons |= (uint16_t)spans[i].buttons;
        }
    return in;
}

static uint8_t *slurp(const char *file, long *size) {
    FILE *f = fopen(file, "rb");
    uint8_t *b;
    if (!f) { *size = 0; return NULL; }
    fseek(f, 0, SEEK_END); *size = ftell(f); fseek(f, 0, SEEK_SET);
    b = malloc((size_t)*size + 1);
    if (fread(b, 1, (size_t)*size, f) != (size_t)*size) { fclose(f); return NULL; }
    fclose(f);
    return b;
}

int main(int argc, char **argv) {
    EngineOptions opt;
    Engine *e;
    char err[256];
    void *boot;
    uint32_t none[16][2];
    unsigned long romSize = 0;
    const uint8_t *rom;
    uint8_t *script, *extra, *all;
    long ssize, xsize;
    int n, level, frames, p, a;
    unsigned desyncs = 0;
    FILE *in;
    if (argc < 8) { printf("usage\n"); return 2; }

    n = atoi(argv[4]); level = atoi(argv[5]); frames = atoi(argv[6]);
    in = fopen(argv[7], "r");
    if (in) {
        span s;
        char line[128];
        while (nspans < 4096 && fgets(line, sizeof line, in)) {
            if (sscanf(line, "R %u %u", &randomSeed, &randomFrom) == 2)
                continue;
            if (sscanf(line, "%d %u %u %d %d %x", &s.p, &s.from, &s.to, &s.x, &s.y, &s.buttons) == 6)
                spans[nspans++] = s;
        }
        fclose(in);
    }
    engine_default_options(&opt);
    opt.verbose = getenv("BRAWL_LOG") != NULL;
    e = engine_create(argv[1], &opt, err, sizeof err);
    if (!e) { printf("FAIL engine: %s\n", err); return 1; }
    boot = malloc(engine_state_size(e));
    engine_save(e, boot);
    rom = engine_rom(e, &romSize);
    script = slurp(argv[2], &ssize);
    extra = slurp(argv[3], &xsize);
    if (!script) { printf("FAIL no script\n"); return 1; }
    {
        g64_boss_free arenas;
        size_t end = romSize + (size_t)ssize + (size_t)xsize, at = (end + 7) & ~(size_t)7;
        memset(&arenas, 0, sizeof arenas);
        if (g64_boss_free_make(rom, romSize, -1, &arenas) != NULL) { printf("FAIL arenas\n"); return 1; }
        all = calloc(1, at + arenas.dataSize);
        memcpy(all, rom, romSize);
        memcpy(all + romSize, script, (size_t)ssize);
        if (extra) memcpy(all + romSize + ssize, extra, (size_t)xsize);
        g64_instances_boss_free(-1, 0, 0);
        for (p = 0; p < arenas.count; p++)
            g64_instances_boss_free(arenas.level[p], (unsigned)(at + arenas.at[p]), (unsigned)arenas.size[p]);
        memcpy(all + at, arenas.data, arenas.dataSize);
        end = at + arenas.dataSize;
        g64_boss_free_release(&arenas);
        engine_set_rom(e, all, end);
    }
    g64_instances_pack_script((unsigned)romSize, (unsigned)(ssize + xsize));
    g64_instances_canvas(0, 12345);
    memset(none, 0, sizeof none);
    players = n;
    host = g64_ihost_new_with(e, boot, n, (1u << n) - 1, none, level, DEADLINE, host_send, NULL);
    for (p = 0; p < n; p++) {
        ids[p] = p;
        player[p] = g64_iclient_new_with(e, boot, n, (1u << n) - 1, none, p, level, WINDOW, DEADLINE, player_send, &ids[p]);
    }
    for (a = 8; a < argc; a++) {
        int k, v;
        if (sscanf(argv[a], "%d=%d", &k, &v) == 2)
            g64_ihost_set_option(host, k, v);
    }
    while (frames-- > 0) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < n; p++)
            g64_iclient_step(player[p], controller(p, g64_iclient_frame(player[p])));
        now++;
    }
    for (p = 0; p < n; p++)
        desyncs += g64_iclient_desyncs(player[p]);
    rb_engine_game_enter(g64_iclient_game(player[0]));
    /* The state's hash is the same on Linux and Windows for the same game. */
    printf("HASH %016llx\n", (unsigned long long)rb_engine_game_hash(g64_iclient_game(player[0])));
    printf("END level %d active %d shown0 '%s' desyncs %u matches %u mismatches %u\n", G64Level(), G64LuaActive(),
           G64LuaShown(0), desyncs, g64_ihost_hash_matches(host), g64_ihost_hash_mismatches(host));
    {
        /* A test script counts its checks in T_PASS and T_FAIL. -1 is a script without them. */
        double pass = G64LuaGlobal("T_PASS"), fail = G64LuaGlobal("T_FAIL"), mismatches = g64_ihost_hash_mismatches(host);
        int active = G64LuaActive();
        printf("T_PASS %g T_FAIL %g\n", pass, fail);
        return desyncs == 0 && mismatches == 0 && active && fail <= 0 ? 0 : 1;
    }
}
