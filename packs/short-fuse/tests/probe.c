/* A probe: runs one script in one level with a few players and prints the script's global texts out1..outN. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "../../src/client/bossfree.h"
#include "../../src/client/cheats.h"
#include "../../src/client/instances.h"
#include "../../src/client/pack.h"

int G64Level(void);
int G64LuaActive(void);
double G64LuaGlobal(const char *name);
const char *G64LuaGlobalText(const char *name);
const char *G64LuaShown(int player);

#define PLAYERS 4
#define LATENCY 2
#define LOSS 30
#define MAX_PACKETS 8192
#define DEADLINE 4
#define WINDOW 32
#define SEED 0x5EED1234u

typedef struct {
    uint32_t at;
    int to, from;
    size_t len;
    uint8_t data[1400];
} packet;

static packet packets[MAX_PACKETS];
static int count;
static uint32_t now, rng = 97531;
static g64_ihost *host;
static g64_iclient *player[PLAYERS];
static int ids[PLAYERS];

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
    memset(&in, 0, sizeof in);
    in.present = 1;
    in.x = (int8_t)((f / 13) % 2 ? 3 : -3);
    (void)p;
    return in;
}

int main(int argc, char **argv) {
    EngineOptions opt;
    Engine *e;
    char err[256], name[32];
    void *boot;
    uint32_t none[16][2];
    unsigned long romSize = 0;
    const uint8_t *rom;
    uint8_t *with;
    FILE *f;
    long n;
    int p, i, level, frames, players, k;
    g64_boss_free arenas;
    size_t end, at;
    if (argc < 6) {
        printf("usage: probe ROM SCRIPT LEVEL PLAYERS FRAMES\n");
        return 1;
    }
    level = atoi(argv[3]);
    players = atoi(argv[4]);
    frames = atoi(argv[5]);
    engine_default_options(&opt);
    e = engine_create(argv[1], &opt, err, sizeof err);
    if (!e) {
        printf("FAIL engine: %s\n", err);
        return 1;
    }
    boot = malloc(engine_state_size(e));
    engine_save(e, boot);
    rom = engine_rom(e, &romSize);
    f = fopen(argv[2], "rb");
    if (!f) {
        printf("no script\n");
        return 1;
    }
    fseek(f, 0, SEEK_END);
    n = ftell(f);
    fseek(f, 0, SEEK_SET);
    end = romSize + (size_t)n;
    at = (end + 7) & ~(size_t)7;
    memset(&arenas, 0, sizeof arenas);
    if (g64_boss_free_make(rom, romSize, -1, &arenas) != NULL) {
        printf("no arenas\n");
        return 1;
    }
    with = calloc(1, at + arenas.dataSize);
    memcpy(with, rom, romSize);
    if (fread(with + romSize, 1, (size_t)n, f) != (size_t)n)
        return 1;
    fclose(f);
    g64_instances_boss_free(-1, 0, 0);
    for (p = 0; p < arenas.count; p++)
        g64_instances_boss_free(arenas.level[p], (unsigned)(at + arenas.at[p]), (unsigned)arenas.size[p]);
    memcpy(with + at, arenas.data, arenas.dataSize);
    end = at + arenas.dataSize;
    engine_set_rom(e, with, end);
    g64_instances_pack_script((unsigned)romSize, (unsigned)n);
    g64_instances_canvas(0, SEED);
    memset(none, 0, sizeof none);
    host = g64_ihost_new_with(e, boot, players, (1u << players) - 1, none, level, DEADLINE, host_send, NULL);
    for (p = 0; p < players; p++) {
        ids[p] = p;
        player[p] = g64_iclient_new_with(e, boot, players, (1u << players) - 1, none, p, level, WINDOW, DEADLINE,
                                         player_send, &ids[p]);
    }
    for (i = 0; i < frames; i++) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < players; p++)
            if (player[p])
                g64_iclient_step(player[p], controller(p, g64_iclient_frame(player[p])));
        now++;
    }
    rb_engine_game_enter(g64_iclient_game(player[0]));
    printf("level %d active %d stops? shown0=[%s]\n", G64Level(), G64LuaActive(), G64LuaShown(0));
    k = (int)G64LuaGlobal("outN");
    for (i = 1; i <= k; i++) {
        snprintf(name, sizeof name, "out%d", i);
        printf("%s\n", G64LuaGlobalText(name));
    }
    {
        unsigned desyncs = 0;
        for (p = 0; p < players; p++)
            desyncs += g64_iclient_desyncs(player[p]);
        printf("desyncs %u, hash matches %u, mismatches %u\n", desyncs, g64_ihost_hash_matches(host),
               g64_ihost_hash_mismatches(host));
    }
    return 0;
}
