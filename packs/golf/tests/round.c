/* Plays the golf pack in the real game with players on one machine each: round ROM PACK PLAYERS FRAMES NAME.
   PACK is the pack's folder with a test's lines after its script (run.sh makes it). The test's lines play the game
   through tests/bot.lua and leave two globals: TEST_OK, 1 when the test passed, and TEST_TEXT, what it saw. The
   machines talk over a made-up network with a delay, so they guess each other's input and run frames again.
   It follows the game's tests/rom/rules.c. Build it with run.sh. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "src/client/instances.h"
#include "src/client/pack.h"
#include "src/client/packrom.h"
#include "src/client/rombanks.h"

int G64LuaActive(void);
double G64LuaGlobal(const char *name);
const char *G64LuaGlobalText(const char *name);
const char *G64LuaStopLine(void);

#define LEVEL 10
#define MAX_PLAYERS 4
#define LATENCY 2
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
static int count, players;
static uint32_t now;
static g64_ihost *host;
static g64_iclient *player[MAX_PLAYERS];
static int ids[MAX_PLAYERS];

static void queue(int from, int to, const uint8_t *data, size_t len) {
    packet *p;
    if (count >= MAX_PACKETS || len > sizeof p->data)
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

/* The test's players press through the script (tests/bot.lua). The last player's stick moves inside the game's dead
   zone, so the other machines' guesses about it are sometimes wrong and frames run again. */
static rb_input controller(int p, uint32_t f) {
    rb_input in;
    memset(&in, 0, sizeof in);
    in.present = 1;
    if (p == players - 1 && p > 0)
        in.x = (int8_t)((f / 13) % 2 ? 3 : -3);
    return in;
}

static void run(int frames) {
    int p;
    while (frames-- > 0) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < players; p++)
            g64_iclient_step(player[p], controller(p, g64_iclient_frame(player[p])));
        now++;
    }
}

/* Loads the pack's folder and puts its parts after the ROM, as the game does. */
static int start(Engine *e, void *boot, int n, const char *dir) {
    static g64_pack pack;
    uint32_t none[16][2];
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    g64_pack_banks banks;
    g64_pack_layout l;
    uint8_t *with;
    char err[256];
    int p, ok = 1;
    G64RomBanks *index = g64_rombanks_build_game(rom, romSize);
    banks.exists = g64_rombanks_game_range;
    banks.user = NULL;
    banks.rom = index;
    if (g64_pack_load(dir, &banks, &pack, err, sizeof err) != 0) {
        printf("FAIL the pack is read: %s\n", err);
        return 0;
    }
    g64_rombanks_free(index);
    g64_pack_layout_of(&pack, romSize, &l);
    with = malloc(l.size);
    if (!with)
        return 0;
    memcpy(with, rom, romSize);
    g64_pack_layout_fill(&pack, &l, with);
    engine_load(e, boot);
    engine_set_rom(e, with, l.size);
    g64_instances_pack(pack.level, (unsigned)l.levAt, (unsigned)pack.levSize);
    g64_instances_pack_script((unsigned)l.scriptAt, (unsigned)pack.scriptSize);
    g64_instances_pack_models((unsigned)l.texAt, (unsigned)l.texSize, (unsigned)l.objAt, (unsigned)l.objSize);
    g64_instances_pack_retail(pack.modelsInfo.flags & 1, pack.modelsInfo.tex, pack.modelsInfo.numTex,
                              pack.modelsInfo.obj, pack.modelsInfo.numObj);
    memset(none, 0, sizeof none);
    players = n;
    host = g64_ihost_new_with(e, boot, n, (1u << n) - 1, none, LEVEL, DEADLINE, host_send, NULL);
    for (p = 0; p < n; p++) {
        ids[p] = p;
        player[p] =
            g64_iclient_new_with(e, boot, n, (1u << n) - 1, none, p, LEVEL, WINDOW, DEADLINE, player_send, &ids[p]);
        ok &= player[p] != NULL;
    }
    return host && ok;
}

static int in_game(int p) {
    rb_engine_game *g = g64_iclient_game(player[p]);
    if (!g)
        return 0;
    rb_engine_game_enter(g);
    return 1;
}

int main(int argc, char **argv) {
    EngineOptions opt;
    Engine *e;
    char err[256];
    void *boot;
    unsigned desyncs = 0;
    unsigned long long again = 0;
    int n, frames, p, ok, same;
    if (argc < 6) {
        printf("round ROM PACK PLAYERS FRAMES NAME\n");
        return 2;
    }
    n = atoi(argv[3]);
    frames = atoi(argv[4]);
    if (n < 1 || n > MAX_PLAYERS)
        return 2;
    engine_default_options(&opt);
    e = engine_create(argv[1], &opt, err, sizeof err);
    if (!e) {
        printf("FAIL the engine did not start: %s\n", err);
        return 1;
    }
    boot = malloc(engine_state_size(e));
    if (!boot)
        return 1;
    engine_save(e, boot);
    if (!start(e, boot, n, argv[2])) {
        printf("FAIL %s: the game did not start\n", argv[5]);
        return 1;
    }
    run(frames);
    if (!in_game(0) || !G64LuaActive()) {
        printf("FAIL %s: the script stopped: %s\n", argv[5], G64LuaStopLine());
        return 1;
    }
    ok = G64LuaGlobal("TEST_OK") == 1;
    printf("%s %s: %s\n", ok ? "ok  " : "FAIL", argv[5], G64LuaGlobalText("TEST_TEXT"));
    for (p = 0; p < n; p++) {
        desyncs += g64_iclient_desyncs(player[p]);
        again += g64_iclient_rollback_frames(player[p]);
    }
    same = desyncs == 0 && g64_ihost_hash_matches(host) > 20 && g64_ihost_hash_mismatches(host) == 0 &&
           (n < 2 || again > 0);
    printf("%s %s: %d players, %u desyncs, %u hash checks, %u mismatches, %llu frames run again\n",
           same ? "ok  " : "FAIL", argv[5], n, desyncs, g64_ihost_hash_matches(host),
           g64_ihost_hash_mismatches(host), again);
    return !(ok && same);
}
