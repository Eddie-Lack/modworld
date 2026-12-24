/* Plays a pack with the computer as every player (the Debug menu's Bots), over a lossy network, as the game's own
   tests do.

   bots ROM PACKDIR PLAYERS FRAMES

   The pack's script may end with a test's lines (tools/bots.sh adds a pack's tests/bots.lua). They put their lines in
   the globals out1 to outN and count failed checks in the global fails. The last lines give a hash of the game's
   memory. tools/bots.sh compares it between Linux and Windows.

   The program fails when a check failed, the script stopped, a game went out of step or a hash did not match. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "../../src/client/bossfree.h"
#include "../../src/client/instances.h"
#include "../../src/client/pack.h"
#include "../../src/client/rombanks.h"

int G64Level(void);
int G64LuaActive(void);
double G64LuaGlobal(const char *name);
const char *G64LuaGlobalText(const char *name);
const char *G64LuaStopLine(void);
unsigned int port_hash_ram(void);

#define PLAYERS 8
#define LATENCY 2
#define LOSS 30
#define MAX_PACKETS 16384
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
        else if (p->to < PLAYERS && player[p->to])
            g64_iclient_receive(player[p->to], p->data, p->len);
    }
    count = kept;
}

int main(int argc, char **argv) {
    static g64_pack pack;
    EngineOptions opt;
    Engine *e;
    char err[256], name[32], seen[256] = "";
    void *boot;
    uint32_t none[16][2];
    unsigned long romSize = 0;
    const uint8_t *rom;
    uint8_t *with;
    g64_pack_banks banks;
    g64_pack_layout l;
    g64_boss_free arenas;
    G64RomBanks *index;
    rb_input in;
    size_t arenasAt;
    int p, i, level, frames, players, k, fails, active, trace = getenv("BOTS_TRACE") != NULL;
    unsigned desyncs = 0;
    if (argc < 5) {
        printf("usage: bots ROM PACKDIR PLAYERS FRAMES\n");
        return 1;
    }
    players = atoi(argv[3]);
    frames = atoi(argv[4]);
    if (players < 1 || players > PLAYERS)
        return 1;
    engine_default_options(&opt);
    e = engine_create(argv[1], &opt, err, sizeof err);
    if (!e) {
        printf("FAIL engine: %s\n", err);
        return 1;
    }
    boot = malloc(engine_state_size(e));
    engine_save(e, boot);
    rom = engine_rom(e, &romSize);
    index = g64_rombanks_build_game(rom, romSize);
    banks.exists = g64_rombanks_game_range;
    banks.user = NULL;
    banks.rom = index;
    if (g64_pack_load(argv[2], &banks, &pack, err, sizeof err) != 0) {
        printf("FAIL the pack is read: %s\n", err);
        return 1;
    }
    g64_rombanks_free(index);
    level = pack.lev ? pack.level : pack.start >= 0 ? pack.start : 10;
    g64_pack_layout_of(&pack, romSize, &l);
    memset(&arenas, 0, sizeof arenas);
    if (pack.bossesOff && g64_boss_free_make(rom, romSize, pack.lev ? pack.level : -1, &arenas) != NULL) {
        printf("FAIL no arenas\n");
        return 1;
    }
    arenasAt = (l.size + 7) & ~(size_t)7;
    with = calloc(1, arenasAt + arenas.dataSize);
    memcpy(with, rom, romSize);
    g64_pack_layout_fill(&pack, &l, with);
    if (arenas.count)
        memcpy(with + arenasAt, arenas.data, arenas.dataSize);
    engine_set_rom(e, with, arenas.count ? arenasAt + arenas.dataSize : l.size);
    g64_instances_pack(pack.lev ? pack.level : -1, pack.lev ? (unsigned)l.levAt : 0, pack.lev ? (unsigned)pack.levSize : 0);
    g64_instances_boss_free(-1, 0, 0);
    for (p = 0; p < arenas.count; p++)
        g64_instances_boss_free(arenas.level[p], (unsigned)(arenasAt + arenas.at[p]), (unsigned)arenas.size[p]);
    g64_instances_pack_script((unsigned)l.scriptAt, (unsigned)pack.scriptSize);
    g64_instances_pack_models((unsigned)l.texAt, (unsigned)l.texSize, (unsigned)l.objAt, (unsigned)l.objSize);
    g64_instances_pack_retail(pack.modelsInfo.flags & 1, pack.modelsInfo.tex, pack.modelsInfo.numTex,
                              pack.modelsInfo.obj, pack.modelsInfo.numObj);
    g64_instances_canvas(0, SEED);
    g64_instances_single(1);
    g64_instances_bots((1u << players) - 1);
    memset(none, 0, sizeof none);
    host = g64_ihost_new_with(e, boot, players, (1u << players) - 1, none, level, DEADLINE, host_send, NULL);
    for (p = 0; p < players; p++) {
        ids[p] = p;
        player[p] = g64_iclient_new_with(e, boot, players, (1u << players) - 1, none, p, level, WINDOW, DEADLINE,
                                         player_send, &ids[p]);
    }
    memset(&in, 0, sizeof in);
    in.present = 1;
    for (i = 0; i < frames; i++) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < players; p++)
            if (player[p])
                g64_iclient_step(player[p], in);
        now++;
        /* BOTS_TRACE=1 prints the script's global trace when it changes, for whoever writes a bot. */
        if (trace && i % 20 == 0 && g64_iclient_game(player[0])) {
            const char *t;
            rb_engine_game_enter(g64_iclient_game(player[0]));
            t = G64LuaGlobalText("trace");
            if (t && t[0] && strcmp(t, seen) != 0) {
                snprintf(seen, sizeof seen, "%s", t);
                fprintf(stderr, "%6d level %d: %s\n", i, G64Level(), seen);
            }
            if (!G64LuaActive()) {
                fprintf(stderr, "%6d the script stopped: %s\n", i, G64LuaStopLine());
                break;
            }
        }
    }
    if (!g64_iclient_game(player[0])) {
        printf("FAIL the first player has no game\n");
        return 1;
    }
    rb_engine_game_enter(g64_iclient_game(player[0]));
    active = G64LuaActive();
    k = (int)G64LuaGlobal("outN");
    for (i = 1; i <= k; i++) {
        snprintf(name, sizeof name, "out%d", i);
        printf("%s\n", G64LuaGlobalText(name));
    }
    fails = (int)G64LuaGlobal("fails");
    /* A pack without a test has no count. */
    if (k <= 0 && fails < 0)
        fails = 0;
    for (p = 0; p < players; p++)
        desyncs += g64_iclient_desyncs(player[p]);
    /* The game's memory after the last frame: the Linux and the Windows program must print the same. */
    printf("level %d, state %08x\n", G64Level(), port_hash_ram());
    if (!active)
        printf("%s\n", G64LuaStopLine());
    printf("script %s, failed checks %d, desyncs %u, hash matches %u, mismatches %u\n", active ? "runs" : "STOPPED",
           fails, desyncs, g64_ihost_hash_matches(host), g64_ihost_hash_mismatches(host));
    if (!active || fails != 0 || desyncs != 0 || g64_ihost_hash_mismatches(host) != 0 ||
        g64_ihost_hash_matches(host) == 0) {
        printf("FAIL\n");
        return 1;
    }
    printf("ok\n");
    return 0;
}
