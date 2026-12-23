/* Runs the pack's script in one arena with a few players over a lossy network, as the game's own tests do.

   arena ROM SCRIPT DRIVER LEVEL PLAYERS FRAMES

   DRIVER is a Lua file that is added to the end of the script's text, so it sees the script's own variables. It
   moves the gloves with the script calls and checks what the script did. It puts its lines in the globals out1 to
   outN and counts failed checks in the global fails. Its comment lines give the controllers and the options:

       -- input PLAYER FROM TO BUTTONS    the buttons (hex) that the player holds from frame FROM to frame TO
       -- option N VALUE                  the host's option N

   The last lines give a hash of the game's memory. tests/run.sh compares it between Linux and Windows.

   The program fails when a check failed, the script stopped, a game went out of step or a hash did not match. */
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
unsigned int port_hash_ram(void);
const char *G64LuaStopLine(void);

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
#define MAX_INPUTS 256
static struct {
    int p;
    uint32_t from, to;
    unsigned buttons;
} inputs[MAX_INPUTS];
static int inputCount;
static int options[16], optionSet[16];

static rb_input controller(int p, uint32_t f) {
    rb_input in;
    int i;
    memset(&in, 0, sizeof in);
    in.present = 1;
    for (i = 0; i < inputCount; i++)
        if (inputs[i].p == p && f >= inputs[i].from && f <= inputs[i].to)
            in.buttons |= (uint16_t)inputs[i].buttons;
    return in;
}

/* Reads a whole file. The caller frees it. */
static char *read_file(const char *path, long *size) {
    FILE *f = fopen(path, "rb");
    char *data;
    long n;
    if (!f)
        return NULL;
    fseek(f, 0, SEEK_END);
    n = ftell(f);
    fseek(f, 0, SEEK_SET);
    data = malloc((size_t)n + 1);
    if (fread(data, 1, (size_t)n, f) != (size_t)n) {
        fclose(f);
        free(data);
        return NULL;
    }
    fclose(f);
    data[n] = 0;
    *size = n;
    return data;
}

/* The driver's comment lines that give inputs and options. */
static void read_lines(const char *text) {
    const char *at = text;
    while (at && *at) {
        int p, n, v;
        unsigned from, to, b;
        if (sscanf(at, "-- input %d %u %u %x", &p, &from, &to, &b) == 4 && inputCount < MAX_INPUTS) {
            inputs[inputCount].p = p;
            inputs[inputCount].from = from;
            inputs[inputCount].to = to;
            inputs[inputCount].buttons = b;
            inputCount++;
        } else if (sscanf(at, "-- option %d %d", &n, &v) == 2 && n >= 0 && n < 16) {
            options[n] = v;
            optionSet[n] = 1;
        }
        at = strchr(at, '\n');
        if (at)
            at++;
    }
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
    char *script, *driver, *text;
    long n, scriptSize, driverSize;
    int p, i, level, frames, players, k, fails, active;
    unsigned desyncs = 0;
    g64_boss_free arenas;
    size_t end, at;
    if (argc < 7) {
        printf("usage: arena ROM SCRIPT DRIVER LEVEL PLAYERS FRAMES\n");
        return 1;
    }
    level = atoi(argv[4]);
    players = atoi(argv[5]);
    frames = atoi(argv[6]);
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
    script = read_file(argv[2], &scriptSize);
    driver = read_file(argv[3], &driverSize);
    if (!script || !driver) {
        printf("FAIL: no script or no driver\n");
        return 1;
    }
    read_lines(driver);
    n = scriptSize + 1 + driverSize;
    text = malloc((size_t)n);
    memcpy(text, script, (size_t)scriptSize);
    text[scriptSize] = '\n';
    memcpy(text + scriptSize + 1, driver, (size_t)driverSize);
    end = romSize + (size_t)n;
    at = (end + 7) & ~(size_t)7;
    memset(&arenas, 0, sizeof arenas);
    if (g64_boss_free_make(rom, romSize, -1, &arenas) != NULL) {
        printf("no arenas\n");
        return 1;
    }
    with = calloc(1, at + arenas.dataSize);
    memcpy(with, rom, romSize);
    memcpy(with + romSize, text, (size_t)n);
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
    for (i = 0; i < 16; i++)
        if (optionSet[i])
            g64_ihost_set_option(host, i, options[i]);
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
    active = G64LuaActive();
    k = (int)G64LuaGlobal("outN");
    for (i = 1; i <= k; i++) {
        snprintf(name, sizeof name, "out%d", i);
        printf("%s\n", G64LuaGlobalText(name));
    }
    fails = (int)G64LuaGlobal("fails");
    for (p = 0; p < players; p++)
        desyncs += g64_iclient_desyncs(player[p]);
    /* The game's memory after the last frame: the Linux and the Windows program must print the same. */
    printf("state %08x\n", port_hash_ram());
    if (!active)
        printf("%s\n", G64LuaStopLine());
    printf("script %s, failed checks %d, desyncs %u, hash matches %u, mismatches %u\n", active ? "runs" : "STOPPED",
           fails, desyncs, g64_ihost_hash_matches(host), g64_ihost_hash_mismatches(host));
    if (k <= 0)
        printf("the driver made no check\n");
    if (!active || k <= 0 || fails != 0 || desyncs != 0 || g64_ihost_hash_mismatches(host) != 0 ||
        g64_ihost_hash_matches(host) == 0) {
        printf("FAIL\n");
        return 1;
    }
    printf("ok\n");
    return 0;
}
