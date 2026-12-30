/* Three Dawns (packs/three-dawns) with the real game, with the ROM.
 *
 * A host and two players run in one process over a simulated network that delays and loses messages, as in the
 * game's tests/rom/mods.c, which this file follows. The test adds a few lines to the end of the pack's script. They
 * copy the script's values into global variables that the test reads, and carry out the test's commands, which the
 * host sends as the hidden option 15. Player 0 works the menu with the controller. The game's test exits take the
 * ends of three levels: no boss is beaten here. The test checks that a lair holds the exit of the kind that its test
 * exit takes.
 *
 * Usage: three_dawns_test ROM SCRIPT. Build it from the game's folder (tests/build.sh). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "src/client/instances.h"
#include "weemitt/src/port/g64hud.h"

typedef struct {
    int level, frame, player, type;
} G64TestExit;
extern G64TestExit g64TestExits[8];
int G64Level(void);
int G64LuaActive(void);
double G64LuaGlobal(const char *name);
unsigned G64LuaStops(void);
int G64FindExit(int type, float *x, float *y, float *z);

#define PLAYERS 2
#define LATENCY 2
#define LOSS 30 /* per 1000 messages */
#define MAX_PACKETS 8192
#define L_BUTTON 0x0020
#define A_BUTTON 0x8000
#define C_DOWN 0x0004
#define WORLD_EXIT 3

typedef struct {
    uint32_t at;
    int to, from;
    size_t len;
    uint8_t data[1400];
} packet;

static packet packets[MAX_PACKETS];
static int count, failed;
static uint32_t now, rng = 24680, pad;
static int padY;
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

static void check(int ok, const char *what) {
    printf("%s %s\n", ok ? "ok  " : "FAIL", what);
    fflush(stdout);
    failed |= !ok;
}

/* Player 0 holds the buttons in pad. Player 1 steps left and right: the other machine's guesses about them are
   sometimes wrong, and the games go back and run frames again. */
static void run(int frames) {
    int p;
    while (frames-- > 0) {
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < PLAYERS; p++)
            if (player[p]) {
                rb_input in;
                memset(&in, 0, sizeof in);
                in.present = 1;
                if (p == 0) {
                    in.buttons = (uint16_t)pad;
                    in.y = (int8_t)padY;
                }
                else
                    in.x = (int8_t)((g64_iclient_frame(player[p]) / 13) % 2 ? 50 : -50);
                g64_iclient_step(player[p], in);
            }
        now++;
    }
}

static void hold(uint32_t buttons, int frames) {
    pad = buttons;
    run(frames);
}

static void tap(uint32_t buttons) {
    hold(buttons, 3);
    hold(0, 3);
}

/* Opens the menu with L, steps down with C-down and presses A as often as asked. A row that leaves the menu open
   needs L again: close says so. */
static void menu(int downs, int presses, int close) {
    tap(L_BUTTON);
    while (downs-- > 0)
        tap(C_DOWN);
    while (presses-- > 0)
        tap(A_BUTTON);
    if (close)
        tap(L_BUTTON);
    hold(0, 4);
}


static int in_game(int p) {
    rb_engine_game *g = player[p] ? g64_iclient_game(player[p]) : NULL;
    if (!g)
        return 0;
    rb_engine_game_enter(g);
    return 1;
}

/* 1 when the level that player 0 is in holds an exit of this kind. */
static int has_exit(int type) {
    float x, y, z;
    return in_game(0) && G64FindExit(type, &x, &y, &z);
}

static double value(const char *name) {
    return in_game(0) ? G64LuaGlobal(name) : -2;
}

/* 1 when player 0's screen shows a text that holds this. */
static int on_screen(const char *part) {
    G64HudItem items[G64_HUD_MAX];
    int n, k;
    if (!in_game(0))
        return 0;
    n = G64LuaHud(0, items, G64_HUD_MAX);
    for (k = 0; k < n; k++)
        if (items[k].kind == 1 && strstr(items[k].text, part))
            return 1;
    return 0;
}

static void command(int n) {
    g64_ihost_set_option(host, 15, n);
    run(30);
    g64_ihost_set_option(host, 15, 0);
    run(12);
}

static int both_in(int level) {
    return g64_ihost_level_of(host, 0) == level && g64_ihost_level_of(host, 1) == level && in_game(0) &&
           G64Level() == level && G64LuaActive() && G64LuaStops() == 0;
}

/* The town is hub level 1 without a crystal, one level higher with each crystal, and level 7 once the tower is won. */
static int in_town(void) {
    int keep = (int)value("tKeep"), n = (keep & 1) + (keep >> 1 & 1) + (keep >> 2 & 1) + (keep >> 3 & 1);
    return both_in(value("tEnd") == 2 ? 7 : 1 + n);
}

/* The test's lines. The script's locals are in reach: these lines are the end of the same file. */
static const char extra[] =
    "\ntLoop, tKeep, tCycle, tPurse, tBank, tEnd, tFalls, tTime, tHalf, tGo, tWorn, tSlow = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0\n"
    "tMark, tProwler, tStalker, tTint, tFar, tHealth, tAway = -1, -1, 0, 0, -1, 3, 0\n"
    "local testFrame, testDone = on_frame, 0\n"
    "function on_frame()\n"
    "  local c = game.option(15, \"_TEST\", 0, 0, 1000000, 1)\n"
    "  if c ~= testDone and arrived then\n"
    "    testDone = c\n"
    "    if c >= 100 and c < 110 then add(SKIP, (c - 100) * (day_length() // 2) + 20 - elapsed()) end\n"
    "    if c >= 200 and c < 216 then for b = 0, 3 do if (c - 200) >> b & 1 == 1 then give(KEEP, b) end end end\n"
    "    if c == 300 then add(PURSE, 70) end\n"
    "    if c == 106 then add(SKIP, 3 * day_length() - day_length() // 4 + 20 - elapsed()) end\n"
    "    if c == 400 then add(SKIP, 3 * day_length() - 100 - elapsed()) end\n"
    "    if c == 500 then on_checkpoint(0) end\n"
    "    if c == 600 and markGarib then game.place(0, markX, markY, markZ) end\n"
    "    if c == 700 and prowler then on_enemy_death(prowler, 0) end\n"
    "    if c == 800 then local x, y, z = game.hunter_pos(0); safe[0] = nil; game.place(0, x, y, z) end\n"
    "    if c == 810 then stalkerNext = 0 end\n"
    "    if c == 900 then give(CYCLE, 0) end\n"
    "    if c == 950 then game.place(0, -1207, -31, 686) end\n"
    "    if c == 951 then game.place(0, 1189, -23, -686) end\n"
    "  end\n"
    "  testFrame()\n"
    "  tLoop, tKeep, tCycle, tPurse, tBank, tEnd, tFalls = val(LOOP), val(KEEP), val(CYCLE), val(PURSE), val(BANK), val(END), val(FALLS)\n"
    "  tMark, tProwler, tStalker, tTint = markGarib or -1, prowler or -1, stalker and 1 or 0, tinted ~= 0 and 1 or 0\n"
    "  if stalker and tFar < 0 then\n"
    "    local x, _, z = game.hunter_pos(0)\n"
    "    for p = 0, 1 do\n"
    "      local a, _, c = game.pos(p)\n"
    "      if x and a then\n"
    "        local d = ((a - x) ^ 2 + (c - z) ^ 2) ^ 0.5\n"
    "        tFar = tFar < 0 and d or math.min(tFar, d)\n"
    "      end\n"
    "    end\n"
    "  end\n"
    "  tHealth = game.health(0) or tHealth\n"
    "  tAway = stalkerNext - game.frame()\n"
    "  tTime, tHalf, tGo, tWorn, tSlow = elapsed(), half_of(elapsed()), val(GO), val(WORN), val(SLOW)\n"
    "end\n";

int main(int argc, char **argv) {
    static const G64TestExit exits[3] = {{10, 400, 0, 1}, {13, 400, 0, 3}, {33, 400, 0, 3}};
    EngineOptions opt;
    Engine *e;
    char err[256], text[240];
    void *boot;
    unsigned long romSize = 0;
    const uint8_t *rom;
    uint8_t *with;
    uint32_t none[16][2];
    FILE *f = argc > 2 ? fopen(argv[1], "rb") : NULL;
    long n;
    int p, i, day = 2 * 1200;
    double a, b;
    if (!f) {
        printf("skipped: no ROM (three_dawns_test ROM SCRIPT)\n");
        return 0;
    }
    fclose(f);
    engine_default_options(&opt);
    e = engine_create(argv[1], &opt, err, sizeof err);
    if (!e) {
        printf("FAIL the engine did not start: %s\n", err);
        return 1;
    }
    boot = malloc(engine_state_size(e));
    engine_save(e, boot);
    for (i = 0; i < 8; i++)
        g64TestExits[i] = i < 3 ? exits[i] : (G64TestExit){-1, 0, 0, 0};
    engine_save(e, boot);
    rom = engine_rom(e, &romSize);
    f = fopen(argv[2], "rb");
    if (!f) {
        printf("FAIL no script %s\n", argv[2]);
        return 1;
    }
    fseek(f, 0, SEEK_END);
    n = ftell(f);
    fseek(f, 0, SEEK_SET);
    with = malloc(romSize + (size_t)n + sizeof extra);
    memcpy(with, rom, romSize);
    if (fread(with + romSize, 1, (size_t)n, f) != (size_t)n)
        return 1;
    fclose(f);
    memcpy(with + romSize + n, extra, strlen(extra));
    engine_set_rom(e, with, romSize + (size_t)n + strlen(extra));
    g64_instances_pack_script((unsigned)romSize, (unsigned)((size_t)n + strlen(extra)));
    memset(none, 0, sizeof none);
    host = g64_ihost_new_with(e, boot, PLAYERS, 3u, none, 1, 4, host_send, NULL);
    for (p = 0; p < PLAYERS; p++) {
        ids[p] = p;
        player[p] = g64_iclient_new_with(e, boot, PLAYERS, 3u, none, p, 1, 32, 4, player_send, &ids[p]);
    }
    /* A day of 2 minutes. */
    g64_ihost_set_option(host, 0, 2);

    run(150);
    snprintf(text, sizeof text, "the town: the script runs, loop %.0f, time %.0f, the screen shows DAY 1", value("tLoop"),
             value("tTime"));
    check(in_town() && value("tLoop") == 1 && value("tTime") > 50 && value("tTime") < 200 && on_screen("DAY 1"), text);

    tap(L_BUTTON);
    check(on_screen("DAWN") && on_screen("GO ATLANTIS") && !on_screen("TOWER"), "L opens the menu, and it stays open");
    tap(L_BUTTON);
    check(!on_screen("GO ATLANTIS"), "L closes the menu");
    menu(4, 1, 0);
    check(on_screen("NOTES 0/5") && on_screen("N1 ATLANTIS BLUE GARIB") && !on_screen("GO ATLANTIS"),
          "NOTES shows the notes in the menu's place");
    tap(0x4000);
    check(on_screen("GO ATLANTIS") && !on_screen("BLUE GARIB"), "B leads back to the menu");
    tap(0x4000);
    check(!on_screen("GO ATLANTIS"), "B closes the menu");
    hold(0x2000, 14);
    hold(0, 3);
    check(on_screen("GO ATLANTIS"), "Z held opens the menu");
    tap(0x4000);
    check(!on_screen("GO ATLANTIS"), "B closes it");
    hold(0, 18);

    a = value("tTime");
    menu(6, 1, 0);
    run(200);
    b = value("tTime");
    snprintf(text, sizeof text, "GO ATLANTIS moves both players to Atlantis 1; the time goes on: %.0f then %.0f", a, b);
    check(both_in(10) && value("tGo") == 0 && b > a + 150 && b < a + 400, text);
    check(value("tMark") < 0 && value("tStalker") == 0, "by day Atlantis 1 has no marked garib and no stalker");
    command(300);

    run(500);
    snprintf(text, sizeof text, "the path's end leads to the lair: cycle %.0f, the purse %.0f", value("tCycle"),
             value("tPurse"));
    check(both_in(13) && value("tCycle") == 1 && value("tPurse") == 70, text);
    check(has_exit(WORLD_EXIT), "the lair holds its own exit, of the kind that the test's exit takes");

    run(650);
    snprintf(text, sizeof text, "the lair's end gives the crystal and leads to the town: keep %.0f", value("tKeep"));
    check(in_town() && value("tKeep") == 1 && value("tGo") == 0, text);

    menu(1, 1, 1);
    a = value("tTime");
    run(300);
    b = value("tTime");
    snprintf(text, sizeof text, "slow time: 300 frames are %.0f of the loop", b - a);
    check(value("tSlow") > 0 && b - a >= 95 && b - a <= 105 && on_screen("SLOW"), text);
    menu(1, 1, 1);
    a = value("tTime");
    run(200);
    b = value("tTime");
    snprintf(text, sizeof text, "time as usual again: 200 frames are %.0f of the loop", b - a);
    check(value("tSlow") == 0 && b - a >= 195 && b - a <= 205, text);

    a = value("tHalf");
    menu(2, 1, 0);
    run(10);
    snprintf(text, sizeof text, "SKIP: from half day %.0f to %.0f, at time %.0f", a, value("tHalf"), value("tTime"));
    check(value("tHalf") == a + 1 && (int)value("tTime") % (day / 2) < 60 && !on_screen("GO ATLANTIS"), text);

    menu(5, 1, 1);
    run(40);
    snprintf(text, sizeof text, "BANK: the bank %.0f, the purse %.0f, keep %.0f with the charm LUCK", value("tBank"),
             value("tPurse"), value("tKeep"));
    check(value("tBank") == 70 && value("tPurse") == 0 && value("tKeep") == 1 + 128, text);
    snprintf(text, sizeof text, "the first charm is worn at once: %.0f", value("tWorn"));
    check(value("tWorn") == 4, text);

    command(300);
    menu(0, 2, 0);
    run(60);
    snprintf(text, sizeof text,
             "DAWN, chosen twice: time %.0f, loop %.0f, cycle %.0f, the purse %.0f; kept: keep %.0f, the bank %.0f",
             value("tTime"), value("tLoop"), value("tCycle"), value("tPurse"), value("tKeep"), value("tBank"));
    check(in_town() && value("tTime") < 120 && value("tLoop") == 2 && value("tCycle") == 0 && value("tPurse") == 0 &&
              value("tKeep") == 129 && value("tBank") == 70,
          text);

    command(900);
    tap(L_BUTTON);
    check(on_screen("GO ATLANTIS*") && !on_screen("LAIR"), "a walked path whose crystal is held has no LAIR row");
    tap(L_BUTTON);
    command(101);
    menu(6, 1, 0);
    run(150);
    snprintf(text, sizeof text, "Atlantis 1 on night 1: garib %.0f is blue (%.0f), the stalker is out (%.0f)",
             value("tMark"), value("tTint"), value("tStalker"));
    check(both_in(10) && value("tMark") >= 0 && value("tTint") == 1 && value("tStalker") == 1, text);
    snprintf(text, sizeof text, "the stalker starts %.0f from the nearest player; player 0 has %.0f hearts", value("tFar"),
             value("tHealth"));
    check(value("tFar") >= 450 && value("tHealth") == 3, text);
    tap(L_BUTTON);
    command(800);
    snprintf(text, sizeof text, "the stalker takes no heart from a player in the menu (%.0f left) and ends (%.0f)",
             value("tHealth"), value("tStalker"));
    check(on_screen("DAWN") && value("tHealth") == 3 && value("tStalker") == 0, text);
    tap(L_BUTTON);
    command(810);
    check(value("tStalker") == 1, "the stalker is back");
    command(800);
    snprintf(text, sizeof text, "the stalker's touch takes one heart (%.0f left) and ends it (%.0f, back in %.0f frames)",
             value("tHealth"), value("tStalker"), value("tAway"));
    check(value("tHealth") == 2 && value("tStalker") == 0 && value("tAway") > 0, text);
    command(600);
    snprintf(text, sizeof text, "the blue garib taken at night gives the charm SWIFT: keep %.0f; worn stays %.0f", value("tKeep"),
             value("tWorn"));
    check(value("tKeep") == 129 + 16 && value("tWorn") == 4, text);
    run(300);
    check(in_town(), "the path's end with the crystal held leads to the town");

    command(102);
    menu(7, 1, 0);
    run(150);
    snprintf(text, sizeof text, "Carnival 1 on day 2: the prowler is enemy %.0f; no stalker by day (%.0f)", value("tProwler"),
             value("tStalker"));
    check(both_in(15) && value("tProwler") >= 0 && value("tStalker") == 0, text);
    command(700);
    snprintf(text, sizeof text, "the prowler beaten gives the charm LEAP: keep %.0f", value("tKeep"));
    check(value("tKeep") == 129 + 16 + 32, text);
    menu(5, 1, 0);
    run(150);
    check(in_town(), "TOWN leads back from Carnival 1");

    command(103);
    menu(9, 1, 0);
    run(150);
    command(600);
    snprintf(text, sizeof text, "Prehistoric 1 on night 2: the blue garib gives the lantern: cycle %.0f", value("tCycle"));
    check(both_in(25) && ((int)value("tCycle") & 16), text);
    menu(5, 1, 0);
    run(150);
    menu(6, 1, 1);
    run(20);
    snprintf(text, sizeof text, "LANTERN in the town gives the charm CALM: keep %.0f", value("tKeep"));
    check(in_town() && value("tKeep") == 129 + 16 + 32 + 256, text);

    command(104);
    menu(8, 1, 0);
    run(200);
    check(both_in(20) && value("tHalf") == 4, "GO PIRATES on day 3 leads to Pirates 1");
    command(500);
    snprintf(text, sizeof text, "a gate reached there on day 3 gives the charm MIGHT: keep %.0f", value("tKeep"));
    check(value("tKeep") == 433 + 64, text);
    menu(5, 1, 0);
    run(200);
    check(in_town(), "TOWN leads back to the town");

    command(215);
    command(105);
    check(on_screen("NIGHT 3"), "the last night shows on the screen");
    tap(L_BUTTON);
    check(on_screen("GO ATLANTIS") && !on_screen("TOWER"), "no TOWER before the last hours");
    tap(L_BUTTON);
    menu(2, 1, 0);
    run(10);
    snprintf(text, sizeof text, "the last night's SKIP leads to the last hours: time %.0f", value("tTime"));
    check((int)value("tTime") >= 3 * day - day / 4 && value("tTime") < 3 * day - day / 4 + 60, text);
    a = value("tFalls");
    menu(9, 1, 0);
    run(200);
    b = value("tTime");
    run(100);
    snprintf(text, sizeof text, "TOWER with four crystals leads to the tower; the time stands at %.0f", b);
    check(both_in(33) && value("tEnd") == 1 && value("tTime") == b && value("tKeep") == 433 + 64 + 14, text);
    check(has_exit(WORLD_EXIT), "the tower holds its own exit, of the kind that the test's exit takes");
    run(450);
    snprintf(text, sizeof text, "the tower's end: end %.0f, falls %.0f, back in the town", value("tEnd"), value("tFalls"));
    check(in_town() && value("tEnd") == 2 && value("tFalls") == a && on_screen("NEW DAY"), text);

    menu(0, 2, 0);
    run(200);
    snprintf(text, sizeof text, "DAWN after the win starts a new loop without the crystals: keep %.0f", value("tKeep"));
    check(in_town() && value("tEnd") == 0 && value("tLoop") == 3 && value("tKeep") == 496, text);
    command(900);
    tap(L_BUTTON);
    check(on_screen("LAIR ATLANTIS") && !on_screen("GO ATLANTIS"), "by day a walked path's row leads to the lair");
    tap(L_BUTTON);
    command(400);
    run(250);
    snprintf(text, sizeof text, "the three days run out: falls %.0f, loop %.0f, time %.0f, keep %.0f", value("tFalls"),
             value("tLoop"), value("tTime"), value("tKeep"));
    check(in_town() && value("tFalls") == a + 1 && value("tLoop") == 4 && value("tTime") < 300 &&
              value("tKeep") == 496,
          text);

    tap(L_BUTTON);
    padY = -80;
    run(3);
    padY = 0;
    run(3);
    tap(A_BUTTON);
    check(on_screen("TIME: SLOW"), "the stick moves the menu's cursor: one push down, then A, slows the time");
    tap(A_BUTTON);
    tap(L_BUTTON);
    check(value("tSlow") == 0 && !on_screen("GO ATLANTIS"), "the time runs as usual again, and the menu is closed");
    command(951);
    run(100);
    check(in_town() && value("tGo") == 0, "the tower's door leads nowhere before the last hours");
    command(950);
    run(200);
    check(both_in(15), "Carnival's door in the town leads both players to Carnival 1");

    {
        unsigned desyncs = g64_iclient_desyncs(player[0]) + g64_iclient_desyncs(player[1]);
        snprintf(text, sizeof text, "%u desyncs, %u hash checks, %u mismatches", desyncs, g64_ihost_hash_matches(host),
                 g64_ihost_hash_mismatches(host));
        check(desyncs == 0 && g64_ihost_hash_matches(host) > 100 && g64_ihost_hash_mismatches(host) == 0, text);
    }
    printf("%s Three Dawns keeps its rules and the game the same on every machine\n", failed ? "FAIL" : "ok  ");
    return failed;
}
