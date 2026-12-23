/* Plays a scripted match of the pack with the real game: a host and up to 16 players in one process, over a network
 * that delays and loses messages. The game's own tests do the same (tests/rom/rules.c in Glovebox-360).
 *
 * Usage: match ROM SCRIPT EXTRA PLAYERS LEVEL FRAMES PLAN [N=VALUE ...]
 *   SCRIPT   the pack's script. EXTRA is a file of test lines that go after it.
 *   PLAN     a file of lines:
 *              in P FROM TO X Y BUTTONS     player P's stick and buttons (hex) in its frames FROM to TO - 1
 *              tap P FROM TO EVERY BUTTONS  the buttons for the first half of every EVERY frames
 *              strafe P FROM TO EVERY       the stick right for the first half of every EVERY frames, then left
 *              aim P Q FROM TO DEGREES      player P's view looks at player Q, turned by DEGREES
 *              look P FROM TO YAW PITCH     player P's view looks along YAW and PITCH, in degrees
 *              join P TICK                  player P is not there at the start, and joins at TICK
 *              drop P TICK                  player P leaves at TICK
 *   N=VALUE  the host's option N of the script.
 * It prints the script's global texts TLOG1, TLOG2 and so on, and its global numbers T1 to T24 as machine 0 has them. It exits with 1
 * when a machine was told of a desync, a hash check failed, the script stopped, or two machines differ in a number.
 * The test lines must stop changing the numbers some frames before the end. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "src/client/instances.h"
#include "src/client/bossfree.h"

int G64Level(void);
int G64LuaActive(void);
int G64PlayerPosition(int p, float *x, float *y, float *z);
double G64LuaGlobal(const char *name);
const char *G64LuaGlobalText(const char *name);
const char *G64LuaStopLine(void);

#define MAX_PLAYERS 16
#define LATENCY 2
#define LOSS 30 /* per 1000 messages */
#define MAX_PACKETS 65536
#define DEADLINE 4
#define WINDOW 32
#define NUMBERS 24

typedef struct {
    uint32_t at;
    int to, from;
    size_t len;
    uint8_t data[1400];
} packet;

typedef struct {
    char kind; /* 'i' in, 't' tap, 's' strafe, 'a' aim, 'l' look */
    int every;
    int p, q;
    uint32_t from, to;
    int x, y;
    unsigned buttons;
    float yaw, pitch;
} span;

static packet *packets;
static int count, players;
static uint32_t now, rng = 24680;
static g64_ihost *host;
static g64_iclient *player[MAX_PLAYERS];
static int ids[MAX_PLAYERS];
static span spans[4096];
static int nspans;
static int joinAt[MAX_PLAYERS], dropAt[MAX_PLAYERS];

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

#ifdef MATCH_LOOK
/* The direction as an input carries it (firstperson.h in Glovebox-360). */
static void set_look(rb_input *in, float yaw, float pitch) {
    long steps = lroundf(yaw * (32768.0f / 3.14159265f));
    long tilt = lroundf(pitch * (32767.0f / 1.57079633f));
    tilt = tilt > 32767 ? 32767 : tilt < -32767 ? -32767 : tilt;
    in->look_yaw = (uint16_t)(steps & 0xFFFF);
    in->look_pitch = (uint16_t)(32768 + tilt);
}
#endif

static rb_input controller(int p, uint32_t f) {
    rb_input in;
    int i;
    memset(&in, 0, sizeof in);
    in.present = 1;
    for (i = 0; i < nspans; i++) {
        const span *s = &spans[i];
        if (s->p != p || f < s->from || f >= s->to)
            continue;
        if (s->kind == 't' && (f - s->from) % (uint32_t)s->every < (uint32_t)s->every / 2)
            in.buttons |= (uint16_t)s->buttons;
        if (s->kind == 's')
            in.x = (f - s->from) % (uint32_t)s->every < (uint32_t)s->every / 2 ? 80 : -80;
        if (s->kind == 'i') {
            in.x = (int8_t)s->x;
            in.y = (int8_t)s->y;
            in.buttons |= (uint16_t)s->buttons;
        }
#ifdef MATCH_LOOK
        if (s->kind == 'l')
            set_look(&in, s->yaw * 3.14159265f / 180.0f, s->pitch * 3.14159265f / 180.0f);
        if (s->kind == 'a' && g64_iclient_game(player[p])) {
            /* The player's own machine aims, with what its own game shows. */
            float a[3], b[3];
            rb_engine_game_enter(g64_iclient_game(player[p]));
            if (G64PlayerPosition(p, &a[0], &a[1], &a[2]) && G64PlayerPosition(s->q, &b[0], &b[1], &b[2]))
                set_look(&in, atan2f(b[0] - a[0], b[2] - a[2]) + s->yaw * 3.14159265f / 180.0f, 0.0f);
        }
#endif
    }
    return in;
}

static uint8_t *slurp(const char *file, long *size) {
    FILE *f = fopen(file, "rb");
    uint8_t *b;
    *size = 0;
    if (!f)
        return NULL;
    fseek(f, 0, SEEK_END);
    *size = ftell(f);
    fseek(f, 0, SEEK_SET);
    b = malloc((size_t)*size + 1);
    if (!b || fread(b, 1, (size_t)*size, f) != (size_t)*size) {
        fclose(f);
        *size = 0;
        return NULL;
    }
    fclose(f);
    return b;
}

static void read_plan(const char *file) {
    FILE *in = fopen(file, "r");
    char line[200];
    int p;
    for (p = 0; p < MAX_PLAYERS; p++)
        joinAt[p] = dropAt[p] = -1;
    if (!in)
        return;
    while (fgets(line, sizeof line, in)) {
        span s;
        int at;
        memset(&s, 0, sizeof s);
        if (sscanf(line, "in %d %u %u %d %d %x", &s.p, &s.from, &s.to, &s.x, &s.y, &s.buttons) == 6)
            s.kind = 'i';
        else if (sscanf(line, "tap %d %u %u %d %x", &s.p, &s.from, &s.to, &s.every, &s.buttons) == 5 && s.every > 1)
            s.kind = 't';
        else if (sscanf(line, "strafe %d %u %u %d", &s.p, &s.from, &s.to, &s.every) == 4 && s.every > 1)
            s.kind = 's';
        else if (sscanf(line, "aim %d %d %u %u %f", &s.p, &s.q, &s.from, &s.to, &s.yaw) == 5)
            s.kind = 'a';
        else if (sscanf(line, "look %d %u %u %f %f", &s.p, &s.from, &s.to, &s.yaw, &s.pitch) == 5)
            s.kind = 'l';
        else if (sscanf(line, "join %d %d", &p, &at) == 2 && p >= 0 && p < MAX_PLAYERS)
            joinAt[p] = at;
        else if (sscanf(line, "drop %d %d", &p, &at) == 2 && p >= 0 && p < MAX_PLAYERS)
            dropAt[p] = at;
        if (s.kind && nspans < 4096 && s.p >= 0 && s.p < MAX_PLAYERS && s.q >= 0 && s.q < MAX_PLAYERS)
            spans[nspans++] = s;
    }
    fclose(in);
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
    int n, level, frames, p, a, k, bad = 0, first = -1;
    unsigned desyncs = 0, members = 0;
    double numbers[NUMBERS];
    if (argc < 8) {
        printf("usage: match ROM SCRIPT EXTRA PLAYERS LEVEL FRAMES PLAN [N=VALUE ...]\n");
        return 2;
    }
    n = atoi(argv[4]);
    level = atoi(argv[5]);
    frames = atoi(argv[6]);
    if (n < 1 || n > MAX_PLAYERS)
        return 2;
    read_plan(argv[7]);
    packets = malloc(sizeof(packet) * MAX_PACKETS);
    engine_default_options(&opt);
    e = engine_create(argv[1], &opt, err, sizeof err);
    if (!e || !packets) {
        printf("FAIL engine: %s\n", err);
        return 1;
    }
    boot = malloc(engine_state_size(e));
    engine_save(e, boot);
    rom = engine_rom(e, &romSize);
    script = slurp(argv[2], &ssize);
    extra = slurp(argv[3], &xsize);
    if (!script) {
        printf("FAIL no script\n");
        return 1;
    }
    {
        /* The pack has bosses=off: the boss arenas come without their bosses, as the client makes them. */
        g64_boss_free arenas;
        size_t end = romSize + (size_t)ssize + (size_t)xsize, at = (end + 7) & ~(size_t)7;
        memset(&arenas, 0, sizeof arenas);
        if (g64_boss_free_make(rom, romSize, -1, &arenas) != NULL) {
            printf("FAIL arenas\n");
            return 1;
        }
        all = calloc(1, at + arenas.dataSize);
        memcpy(all, rom, romSize);
        memcpy(all + romSize, script, (size_t)ssize);
        if (extra)
            memcpy(all + romSize + ssize, extra, (size_t)xsize);
        g64_instances_boss_free(-1, 0, 0);
        for (p = 0; p < arenas.count; p++)
            g64_instances_boss_free(arenas.level[p], (unsigned)(at + arenas.at[p]), (unsigned)arenas.size[p]);
        memcpy(all + at, arenas.data, arenas.dataSize);
        end = at + arenas.dataSize;
        g64_boss_free_release(&arenas);
        engine_set_rom(e, all, end);
    }
    g64_instances_pack_script((unsigned)romSize, (unsigned)(ssize + xsize));
    memset(none, 0, sizeof none);
    players = n;
    for (p = 0; p < n; p++)
        if (joinAt[p] < 0)
            members |= 1u << p;
    host = g64_ihost_new_with(e, boot, n, members, none, level, DEADLINE, host_send, NULL);
    for (p = 0; p < n; p++) {
        ids[p] = p;
        if (joinAt[p] < 0)
            player[p] = g64_iclient_new_with(e, boot, n, members, none, p, level, WINDOW, DEADLINE, player_send, &ids[p]);
    }
    for (a = 8; a < argc; a++) {
        int key, v;
        if (sscanf(argv[a], "%d=%d", &key, &v) == 2)
            g64_ihost_set_option(host, key, v);
    }
    while (frames-- > 0) {
        for (p = 0; p < n; p++) {
            if (joinAt[p] == (int)now && !player[p])
                player[p] = g64_iclient_new_with(e, boot, n, members, none, p, level, WINDOW, DEADLINE, player_send,
                                                 &ids[p]);
            if (dropAt[p] == (int)now && player[p]) {
                g64_ihost_drop(host, p);
                g64_iclient_free(player[p]);
                player[p] = NULL;
            }
        }
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < n; p++)
            if (player[p])
                g64_iclient_step(player[p], controller(p, g64_iclient_frame(player[p])));
        now++;
    }
    for (p = 0; p < n; p++) {
        if (!player[p] || !g64_iclient_game(player[p]))
            continue;
        desyncs += g64_iclient_desyncs(player[p]);
        rb_engine_game_enter(g64_iclient_game(player[p]));
        if (!G64LuaActive()) {
            printf("FAIL machine %d: the script stopped: %s\n", p, G64LuaStopLine());
            bad = 1;
        }
        for (k = 0; k < NUMBERS; k++) {
            char name[16];
            double v;
            snprintf(name, sizeof name, "T%d", k + 1);
            v = G64LuaGlobal(name);
            if (first < 0)
                numbers[k] = v;
            else if (v != numbers[k]) {
                printf("FAIL machine %d: %s is %g, machine %d has %g\n", p, name, v, first, numbers[k]);
                bad = 1;
            }
        }
        if (first < 0) {
            first = p;
            for (k = 1; k <= 400; k++) {
                char name[16];
                const char *line;
                snprintf(name, sizeof name, "TLOG%d", k);
                line = G64LuaGlobalText(name);
                if (!line[0])
                    break;
                printf("%s\n", line);
            }
            for (k = 0; k < NUMBERS; k++)
                if (numbers[k] != -1)
                    printf("T%d=%g\n", k + 1, numbers[k]);
        }
    }
    printf("END level %d, %u desyncs, %u hash checks, %u mismatches\n", G64Level(), desyncs,
           g64_ihost_hash_matches(host), g64_ihost_hash_mismatches(host));
    if (desyncs || g64_ihost_hash_mismatches(host) || g64_ihost_hash_matches(host) < 5 || first < 0)
        bad = 1;
    return bad;
}
