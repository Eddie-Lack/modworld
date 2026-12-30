/* Photo Safari with the real game, with the ROM.
 *
 * A host and two players run in one process over a simulated network that delays and loses messages, as the game's
 * own tests of its packs do (tests/rom/rules.c in g64coopdx). The test adds a few lines to the end of the pack's
 * script. They count what the script does in global variables that the test reads. Every machine runs the same lines.
 *   - A ride, Atlantis 1, two players, with the test copy of the pack (tests/make-test-pack.sh: a short ride, every
 *     item and course open). The script holds both cameras. Both players raise the viewfinder and take pictures.
 *     Player 0 throws bait, then a popper, and whistles, and turns its camera with the stick. The report shows,
 *     the album gets its scores, and the menu comes back. The album's page shows.
 *     A second ride shows the dark glove. Then the players choose Carnival, both arrive there with the album, and
 *     the ride starts.
 *   - The pack as it is, Atlantis 1, two players: a closed course moves no one, and B throws nothing.
 *   - No machine is told of a desync, and every hash check of the host matches.
 *
 * Usage: safari ROM TEST_SCRIPT SCRIPT. Without a ROM file it prints that it was skipped and exits with 0.
 * tests/run.sh builds and runs it on Linux and under Wine. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "src/client/instances.h"

int G64Level(void);
int G64LuaActive(void);
double G64LuaGlobal(const char *name);
const char *G64LuaGlobalText(const char *name);

enum { ATLANTIS1 = 10, CARNIVAL1 = 15 };

#define MAX_PLAYERS 2
#define LATENCY 2
#define LOSS 30 /* per 1000 messages */
#define MAX_PACKETS 8192
#define DEADLINE 4
#define WINDOW 32
#define A 0x8000
#define Z 0x2000
#define B 0x4000
#define L 0x0020
#define C_UP 0x0008
#define R 0x0010

typedef struct {
    uint32_t at;
    int to; /* a player, or -1 for the host */
    int from;
    size_t len;
    uint8_t data[1400];
} packet;

/* A player's controller for some frames. Later rows win. */
typedef struct {
    int p;
    uint32_t from, to;
    unsigned buttons;
    int x;
} press;

static packet packets[MAX_PACKETS];
static int count, players;
static uint32_t now, rng = 13579;
static g64_ihost *host;
static g64_iclient *player[MAX_PLAYERS];
static int ids[MAX_PLAYERS];
static int failed;
static const press *plan;
static int planCount;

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

/* The test's clock counts the frames of the whole test: a game's own count starts again in a new level. */
static rb_input controller(int p) {
    rb_input in;
    int i;
    memset(&in, 0, sizeof in);
    in.present = 1;
    /* The last player's stick moves inside the game's dead zone: the other machines' guesses about it are sometimes
       wrong, and the games go back and run frames again. */
    if (p == players - 1)
        in.x = (int8_t)((now / 13) % 2 ? 3 : -3);
    for (i = 0; i < planCount; i++)
        if (plan[i].p == p && now >= plan[i].from && now <= plan[i].to) {
            in.buttons = (uint16_t)plan[i].buttons;
            in.x = (int8_t)plan[i].x;
        }
    return in;
}

static void run(int frames) {
    int p;
    while (frames-- > 0) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < players; p++)
            if (player[p])
                g64_iclient_step(player[p], controller(p));
        now++;
    }
}

static uint8_t *withScript;

static int start(Engine *e, const void *boot, int n, const char *file, const char *extra) {
    uint32_t none[16][2];
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    FILE *f = fopen(file, "rb");
    long size;
    size_t extraSize = strlen(extra);
    int p, ok = 1;
    if (!f) {
        check(0, file);
        return 0;
    }
    fseek(f, 0, SEEK_END);
    size = ftell(f);
    fseek(f, 0, SEEK_SET);
    withScript = malloc(romSize + (size_t)size + extraSize);
    if (!withScript || fread(withScript + romSize, 1, (size_t)size, f) != (size_t)size) {
        fclose(f);
        check(0, "the pack's script is read");
        return 0;
    }
    fclose(f);
    memcpy(withScript, rom, romSize);
    memcpy(withScript + romSize + size, extra, extraSize);
    engine_set_rom(e, withScript, romSize + (size_t)size + extraSize);
    g64_instances_pack_script((unsigned)romSize, (unsigned)((size_t)size + extraSize));
    memset(none, 0, sizeof none);
    count = 0;
    now = 0;
    players = n;
    host = g64_ihost_new_with(e, boot, n, (1u << n) - 1, none, ATLANTIS1, DEADLINE, host_send, NULL);
    for (p = 0; p < n; p++) {
        ids[p] = p;
        player[p] =
            g64_iclient_new_with(e, boot, n, (1u << n) - 1, none, p, ATLANTIS1, WINDOW, DEADLINE, player_send, &ids[p]);
        ok &= player[p] != NULL;
    }
    return host && ok;
}

static void stop(Engine *e, const uint8_t *rom, unsigned long romSize) {
    int p;
    for (p = 0; p < players; p++) {
        g64_iclient_free(player[p]);
        player[p] = NULL;
    }
    g64_ihost_free(host);
    g64_instances_pack_script(0, 0);
    engine_set_rom(e, rom, romSize);
    free(withScript);
    withScript = NULL;
}

static int in_game(int p) {
    rb_engine_game *g = player[p] ? g64_iclient_game(player[p]) : NULL;
    if (!g)
        return 0;
    rb_engine_game_enter(g);
    return 1;
}

static void clean(const char *what) {
    char text[200];
    unsigned desyncs = 0;
    unsigned long long again = 0;
    int p;
    for (p = 0; p < players; p++) {
        desyncs += g64_iclient_desyncs(player[p]);
        again += g64_iclient_rollback_frames(player[p]);
    }
    snprintf(text, sizeof text, "%s: %u desyncs, %u hash checks, %u mismatches, %s", what, desyncs,
             g64_ihost_hash_matches(host), g64_ihost_hash_mismatches(host),
             again > 0 ? "frames were run again" : "no frame was run again");
    check(desyncs == 0 && g64_ihost_hash_matches(host) > 20 && g64_ihost_hash_mismatches(host) == 0 && again > 0, text);
}

/* The test's lines. They keep the board's first line, and count the script's log lines and calls. */
static const char extra[] =
    "\ntestBoard, testShots, testNone, testBait, testPop, testAdds, testNext, testHunter, testProps, testSum = "
    "'', 0, 0, 0, 0, 0, 0, 0, 0, 0\n"
    "testDance, testJump, testFeed, testLured = 0, 0, 0, 0\n"
    "local tBoard, tLog, tAdd, tNext, tHunter, tDisguise = game.board, game.log, game.add_session, game.pod_next, "
    "game.hunter, game.disguise\n"
    "game.board = function(i, t) if i == 1 then testBoard = t end; tBoard(i, t) end\n"
    "game.log = function(t)\n"
    "  if string.find(t, ' score ', 1, true) then testShots = testShots + 1 end\n"
    "  if string.find(t, 'no subject', 1, true) then testNone = testNone + 1 end\n"
    "  if string.find(t, 'BAIT lands', 1, true) then testBait = testBait + 1 end\n"
    "  if string.find(t, 'POPPER lands', 1, true) then testPop = testPop + 1 end\n"
    "  if string.find(t, 'state dance', 1, true) then testDance = testDance + 1 end\n"
    "  if string.find(t, 'state jump', 1, true) then testJump = testJump + 1 end\n"
    "  if string.find(t, 'state feed', 1, true) then testFeed = testFeed + 1 end\n"
    "  if string.find(t, 'state lured', 1, true) then testLured = testLured + 1 end\n"
    "  tLog(t)\n"
    "end\n"
    "game.add_session = function(k, n) testAdds = testAdds + 1; return tAdd(k, n) end\n"
    "game.pod_next = function(l) testNext = testNext + 1; return tNext(l) end\n"
    "game.hunter = function(k, d, x, y, z, w)\n"
    "  if d then testHunter = testHunter + 1; return tHunter(k, d, x, y, z, w) end\n"
    "  return tHunter(k)\n"
    "end\n"
    "game.disguise = function(p, k)\n"
    "  if k then testProps = testProps + 1; return tDisguise(p, k) end\n"
    "  return tDisguise(p)\n"
    "end\n"
    "testCams, testD0x, testD0z, testD1x, testD1z, testLift, testOff, testLow = 0, 0, 1, 0, 1, 0, 0, 0\n"
    "local tCamera = game.camera\n"
    "game.camera = function(p, x, y, z, ax, ay, az)\n"
    "  if not x then return tCamera(p) end\n"
    "  if mode == 'report' then return tCamera(p, x, y, z, ax, ay, az) end\n"
    "  testCams = testCams + 1\n"
    "  if p == 0 then testD0x, testD0z = (ax - x) / 100, (az - z) / 100 end\n"
    "  if p == 1 then testD1x, testD1z = (ax - x) / 100, (az - z) / 100 end\n"
    "  return tCamera(p, x, y, z, ax, ay, az)\n"
    "end\n"
    "local tFrame = on_frame\n"
    "function on_frame()\n"
    "  tFrame()\n"
    "  local _, prop = game.prop_pos(0)\n"
    "  local _, glove = game.pos(0)\n"
    "  if prop and glove and prop - glove > testLift then testLift = prop - glove end\n"
    "  for k, c in pairs(creatures) do\n"
    "    local x, y, z, _, alive = game.enemy(k)\n"
    "    if alive and c.kind == 12 and mode == 'ride' then testLow = math.max(testLow, c.hy - y) end\n"
    "    if alive and (c.state == 'jump' or c.state == 'flee' or c.state == 'lured') then\n"
    "      testOff = math.max(testOff, math.abs(x - c.x), math.abs(z - c.z))\n"
    "    end\n"
    "  end\n"
    "  testSum = 0\n"
    "  for k = 0, 12 do testSum = testSum + (game.session(k) or 0) end\n"
    "end\n";

static int board_is(const char *start) {
    const char *t = G64LuaGlobalText("testBoard");
    return t && !strncmp(t, start, strlen(start));
}

static int both(const char *start) {
    int p, ok = 1;
    for (p = 0; p < players; p++)
        ok &= in_game(p) && G64LuaActive() && board_is(start);
    return ok;
}

/* The first ride of 300 frames starts 60 frames after the choice. */
static const press ridePlan[] = {
    {0, 124, 127, A, 0},                          /* the menu: ATLANTIS */
    {0, 185, 485, Z, 0},      {1, 185, 440, Z, 0}, /* the viewfinder is up */
    {0, 215, 217, A | Z, 0},  {1, 225, 227, A | Z, 0}, {0, 245, 247, A | Z, 0}, {1, 265, 267, A | Z, 0},
    {0, 275, 277, B | Z, 0},                      /* bait */
    {0, 315, 317, A | Z, 0},  {1, 320, 322, A | Z, 0},
    {0, 335, 337, R | Z, 0},  {0, 345, 347, B | Z, 0}, /* the popper */
    {0, 365, 367, A | Z, 0},  {1, 371, 373, A | Z, 0},
    {0, 395, 397, C_UP | Z, 0},                   /* the whistle */
    {0, 410, 412, A | Z, 0},  {1, 415, 417, A | Z, 0}, {0, 445, 447, A | Z, 0},
    {1, 450, 452, A, 0},                          /* a picture with the viewfinder down */
    {0, 455, 470, 0, 80},                         /* player 0 turns the camera to the right */
};

static void ride(Engine *e, const void *boot, const char *script) {
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    char text[300];
    double shots, none, sum, same, right;
    int i, p, ok;
    if (!start(e, boot, 2, script, extra))
        return;
    plan = ridePlan;
    planCount = (int)(sizeof ridePlan / sizeof ridePlan[0]);
    run(95);
    check(both("PHOTO SAFARI"), "the menu shows in both games");
    run(160);
    in_game(1);
    check(G64LuaGlobal("testProps") == 2 && G64LuaGlobal("testCams") > 0,
          "the ride starts: both players are props, and the script holds their cameras");
    run(300);
    in_game(1);
    same = G64LuaGlobal("testD0x") * G64LuaGlobal("testD1x") + G64LuaGlobal("testD0z") * G64LuaGlobal("testD1z");
    snprintf(text, sizeof text,
             "player 0's stick turns its camera: the two cameras' directions give %.2f (1 is the same)", same);
    check(same < 0.9, text);
    /* With x to the right and z toward the viewer, the right of a direction (x, z) is (-z, x). */
    right = G64LuaGlobal("testD0z") * G64LuaGlobal("testD1x") - G64LuaGlobal("testD0x") * G64LuaGlobal("testD1z");
    check(right > 0, "the stick to the right turns the camera to the right");
    snprintf(text, sizeof text, "the shutter button leaves the view's height as it is (%.0f units higher)",
             G64LuaGlobal("testLift"));
    check(G64LuaGlobal("testLift") == 0, text);
    shots = G64LuaGlobal("testShots");
    none = G64LuaGlobal("testNone");
    snprintf(text, sizeof text, "pictures: %.0f with a subject, %.0f without", shots, none);
    check(shots > 0 && shots + none == 12, text);
    snprintf(text, sizeof text,
             "items: bait landed %.0f, popper %.0f; creatures curious %.0f, feeding %.0f, jumping %.0f, dancing %.0f",
             G64LuaGlobal("testBait"), G64LuaGlobal("testPop"), G64LuaGlobal("testLured"),
             G64LuaGlobal("testFeed"), G64LuaGlobal("testJump"), G64LuaGlobal("testDance"));
    check(G64LuaGlobal("testBait") == 1 && G64LuaGlobal("testPop") == 1 && G64LuaGlobal("testDance") > 0, text);
    snprintf(text, sizeof text, "the script's creatures are where it puts them (%.0f units off)",
             G64LuaGlobal("testOff"));
    check(G64LuaGlobal("testOff") < 1, text);
    snprintf(text, sizeof text, "every LIONFISH stays in its water (%.0f units under its first place)",
             G64LuaGlobal("testLow"));
    check(G64LuaGlobal("testLow") < 60, text);
    run(120);
    check(both("REPORT"), "the ride ends with the report in both games");
    in_game(0);
    sum = G64LuaGlobal("testSum");
    snprintf(text, sizeof text, "the album: %.0f requests, the session's values hold the scores",
             G64LuaGlobal("testAdds"));
    check(G64LuaGlobal("testAdds") > 0 && sum > 0, text);
    /* A steps through the report's pages to the menu. */
    for (i = 0; i < 12 && !both("PHOTO SAFARI"); i++) {
        static press next[1];
        next[0].p = 1;
        next[0].from = now + 2;
        next[0].to = now + 4;
        next[0].buttons = A;
        plan = next;
        planCount = 1;
        run(12);
    }
    check(both("PHOTO SAFARI"), "A steps through the report to the menu");
    /* The album: R six times, then A. B goes back. */
    {
        static press album[9];
        for (i = 0; i < 6; i++) {
            album[i].p = 0;
            album[i].from = now + 5 + (uint32_t)i * 8;
            album[i].to = album[i].from + 2;
            album[i].buttons = R;
        }
        album[6].p = 0, album[6].from = now + 60, album[6].to = now + 62, album[6].buttons = A;
        album[7].p = 1, album[7].from = now + 90, album[7].to = now + 92, album[7].buttons = B;
        /* Back in the menu the choice is still the album: R goes on to ATLANTIS, R again to CARNIVAL. */
        album[8].p = 0, album[8].from = now + 110, album[8].to = now + 112, album[8].buttons = R;
        plan = album;
        planCount = 9;
        run(80);
        check(both("ALBUM 1/1"), "the album's page shows");
        run(40);
        check(both("PHOTO SAFARI"), "B goes back to the menu");
    }
    /* A second ride: the dark glove shows to players who whistle. */
    {
        static press again[5];
        uint32_t t = now;
        again[0].p = 0, again[0].from = t + 5, again[0].to = t + 7, again[0].buttons = A;
        again[1].p = 0, again[1].from = t + 80, again[1].to = t + 370, again[1].buttons = Z;
        again[2].p = 0, again[2].from = t + 100, again[2].to = t + 102, again[2].buttons = L | Z;
        again[3].p = 0, again[3].from = t + 345, again[3].to = t + 347, again[3].buttons = A | Z;
        again[4].p = 0, again[4].from = t + 355, again[4].to = t + 357, again[4].buttons = A | Z;
        plan = again;
        planCount = 5;
        run(480);
        in_game(1);
        snprintf(text, sizeof text, "a second ride: the dark glove has shown %.0f times in the two rides",
                 G64LuaGlobal("testHunter"));
        check(G64LuaGlobal("testHunter") == 2, text);
        check(both("REPORT"), "the second ride ends with the report");
        for (i = 0; i < 12 && !both("PHOTO SAFARI"); i++) {
            static press next[1];
            next[0].p = 0, next[0].from = now + 2, next[0].to = now + 4, next[0].buttons = A;
            plan = next;
            planCount = 1;
            run(12);
        }
    }
    /* CARNIVAL: the choice is ATLANTIS after the ride. R, then A. */
    {
        static press go[2];
        go[0].p = 1, go[0].from = now + 5, go[0].to = now + 7, go[0].buttons = R;
        go[1].p = 1, go[1].from = now + 20, go[1].to = now + 22, go[1].buttons = A;
        plan = go;
        planCount = 2;
        run(200);
        ok = 1;
        for (p = 0; p < 2; p++)
            ok &= in_game(p) && G64LuaActive() && G64Level() == CARNIVAL1 && G64LuaGlobal("testSum") >= sum;
        check(ok, "CARNIVAL: both players arrive there with the album");
        /* The ride there starts by itself. */
        run(540);
        check(both("REPORT"), "a ride in Carnival starts without another choice and ends with the report");
    }
    clean("Photo Safari, the rides");
    stop(e, rom, romSize);
}

static void closed(Engine *e, const void *boot, const char *script) {
    unsigned long romSize = 0;
    const uint8_t *rom = engine_rom(e, &romSize);
    static const press p[] = {
        {0, 100, 102, R, 0}, {0, 115, 117, A, 0},  /* CARNIVAL, closed */
        {0, 140, 142, L, 0}, {0, 155, 157, A, 0},  /* back to ATLANTIS, a ride */
        {0, 230, 330, Z, 0}, {0, 260, 262, B | Z, 0}, {0, 280, 282, L | Z, 0}, {0, 300, 302, A | Z, 0},
    };
    char text[200];
    if (!start(e, boot, 2, script, extra))
        return;
    plan = p;
    planCount = (int)(sizeof p / sizeof p[0]);
    run(135);
    in_game(1);
    check(G64LuaGlobal("testNext") == 0 && G64Level() == ATLANTIS1 && board_is("PHOTO SAFARI"),
          "the pack as it is: a closed course moves no one");
    run(215);
    in_game(1);
    snprintf(text, sizeof text, "the pack as it is: the ride runs (%.0f props, %.0f pictures), and no item is open",
             G64LuaGlobal("testProps"), G64LuaGlobal("testShots") + G64LuaGlobal("testNone"));
    check(G64LuaGlobal("testProps") == 2 && G64LuaGlobal("testShots") + G64LuaGlobal("testNone") == 1 &&
              G64LuaGlobal("testBait") == 0 && G64LuaGlobal("testDance") == 0, text);
    clean("Photo Safari, the pack as it is");
    stop(e, rom, romSize);
}

int main(int argc, char **argv) {
    EngineOptions opt;
    Engine *e;
    char err[256];
    void *boot;
    FILE *rom = argc > 3 ? fopen(argv[1], "rb") : NULL;
    if (!rom) {
        printf("skipped: no ROM (safari ROM TEST_SCRIPT SCRIPT)\n");
        return 0;
    }
    fclose(rom);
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
    ride(e, boot, argv[2]);
    closed(e, boot, argv[3]);
    printf("%s Photo Safari keeps its rules and the game the same on every machine\n", failed ? "FAIL" : "ok  ");
    free(boot);
    engine_free(e);
    return failed;
}
