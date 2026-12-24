/* The pack Cursed Gloves (packs/cursed-gloves) with the real game, with the ROM.
 *
 * A host and six players run in one process over a simulated network that delays and loses messages, as the game's
 * own tests/rom/hide.c does. A seventh player joins during the first round. The pack is a script alone, played in
 * Atlantis 1. The test puts the lines of tests/round.lua after the pack's script. Those lines play three rounds step by
 * step on every machine, ask this program for button presses, and copy the script's state into global variables.
 * This program presses the buttons, and checks the variables and what each machine's screen shows.
 *   - Round 1: the roles of six players, each on its own screen alone. A slap. The pouch, VENOM, and the slap that
 *     puts a glove out: its body, its player's view, the longer round. The seer's search, the trace, the board. A
 *     fall. A HEX and its count. A player who joins late. The seer's WELL. A slam. The cursed glove wins.
 *   - Round 2: seven players. Harm to the own side costs trust. VANISH, FROG and RADAR. The time runs out, the true
 *     gloves win, and the session's value keeps the lost trust.
 *   - Round 3: one cursed glove in three. The cursed see each other. Less trust is less harm. ARMOR, HEX and UNHEX.
 *     The true gloves put both cursed gloves out and win.
 *   - No machine is told of a desync, and every hash check of the host matches.
 *
 * Usage: round ROM SCRIPT LINES. Without a ROM file it prints that it was skipped and exits with 0. tests/run.sh
 * builds and runs it. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "src/client/instances.h"
#include "src/client/pack.h"
#include "weemitt/src/port/g64hud.h"

double G64LuaGlobal(const char *name);
const char *G64LuaShown(int player);
int G64HideWatching(int player);
const char *G64HideBoardLine(int line);

enum { ATLANTIS1 = 10 };

#define PLAYERS 7
#define LATENCY 2
#define LOSS 30 /* per 1000 messages */
#define MAX_PACKETS 16384
#define DEADLINE 4
#define WINDOW 32
#define SEED 0x5EED1234u

typedef struct {
    uint32_t at;
    int to; /* a player, or -1 for the host */
    int from;
    size_t len;
    uint8_t data[1400];
} packet;

static packet packets[MAX_PACKETS];
static int count;
static uint32_t now, rng = 97531;
static g64_ihost *host;
static g64_iclient *player[PLAYERS];
static int ids[PLAYERS];
static int failed;
static Engine *engine;
static void *boot;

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

static int in_game(int p);
const char *G64LuaShown(int player);
const char *G64HideBoardLine(int line);

/* A failed check prints what machine 0 shows: the board, and each player's rows. */
static void check(int ok, const char *what) {
    int p;
    printf("%s %s\n", ok ? "ok  " : "FAIL", what);
    failed |= !ok;
    if (ok || !in_game(0))
        return;
    for (p = 0; p < 8; p++)
        if (G64HideBoardLine(p)[0])
            printf("     board %d: %s\n", p + 1, G64HideBoardLine(p));
    for (p = 0; p < PLAYERS; p++)
        if (player[p])
            printf("     player %d: %s\n", p, G64LuaShown(p));
}

/* Puts machine p's game in the engine. 0 when it has none. */
static int in_game(int p) {
    rb_engine_game *g = player[p] ? g64_iclient_game(player[p]) : NULL;
    if (!g)
        return 0;
    rb_engine_game_enter(g);
    return 1;
}

static double global(int p, const char *name) {
    return in_game(p) ? G64LuaGlobal(name) : -1;
}

static int num(const char *name) {
    return (int)global(0, name);
}

/* The players stand still. A player presses the button that the test's lines ask for, as machine 0 has them. The
   late joiner comes in when the lines ask for it. */
static void run(int frames) {
    int p;
    while (frames-- > 0) {
        int who = num("tPressP"), buttons = num("tPressB");
        if (!player[6] && num("tJoin") == 1) {
            uint32_t none[16][2];
            memset(none, 0, sizeof none);
            player[6] = g64_iclient_new_with(engine, boot, PLAYERS, 0x3Fu, none, 6, ATLANTIS1, WINDOW, DEADLINE,
                                             player_send, &ids[6]);
        }
        deliver();
        g64_ihost_tick(host);
        for (p = 0; p < PLAYERS; p++)
            if (player[p]) {
                rb_input in;
                memset(&in, 0, sizeof in);
                in.present = 1;
                if (p == who && buttons > 0)
                    in.buttons = (uint16_t)buttons;
                g64_iclient_step(player[p], in);
            }
        now++;
    }
}

/* Runs until the lines' count of marks reaches the value on machine 0. */
static int run_to_mark(int mark, int limit) {
    while (limit-- > 0) {
        run(1);
        if (num("tMark") >= mark)
            return 1;
    }
    return 0;
}

/* 1 when machine m shows player p a text that holds part. */
static int shows(int m, int p, const char *part) {
    return in_game(m) && strstr(G64LuaShown(p), part) != NULL;
}

/* 1 when every machine with a game shows player p a text that holds part. */
static int all_show(int p, const char *part) {
    int m, ok = 1, any = 0;
    for (m = 0; m < PLAYERS; m++)
        if (in_game(m)) {
            ok &= shows(m, p, part);
            any = 1;
        }
    return ok && any;
}

/* 1 when every machine with a game has a large text or a search result that holds part on player p's screen. */
static int all_large(int p, const char *part) {
    static G64HudItem items[G64_HUD_MAX];
    int m, ok = 1, any = 0;
    for (m = 0; m < PLAYERS; m++) {
        int has = 0, i, n;
        if (!in_game(m))
            continue;
        n = G64LuaHud(p, items, G64_HUD_MAX);
        for (i = 0; i < n; i++)
            has |= strstr(items[i].text, part) != NULL;
        ok &= has;
        any = 1;
    }
    return ok && any;
}

/* 1 when a line of the board holds part, on every machine with a game. */
static int board_has(const char *part) {
    int m, line, ok = 1, any = 0;
    for (m = 0; m < PLAYERS; m++) {
        int has = 0;
        if (!in_game(m))
            continue;
        for (line = 0; line < 8; line++) {
            const char *text = G64HideBoardLine(line);
            has |= text && strstr(text, part) != NULL;
        }
        ok &= has;
        any = 1;
    }
    return ok && any;
}

/* 1 when every machine with a game has the same value of the lines' global. */
static int same(const char *name) {
    int p, first = -1, ok = 1;
    for (p = 0; p < PLAYERS; p++) {
        if (!in_game(p))
            continue;
        if (first < 0)
            first = p;
        else
            ok &= global(p, name) == global(first, name);
    }
    return ok && first >= 0;
}

static uint8_t *read_file(const char *name, size_t *size) {
    FILE *f = fopen(name, "rb");
    uint8_t *data;
    long n;
    if (!f)
        return NULL;
    fseek(f, 0, SEEK_END);
    n = ftell(f);
    fseek(f, 0, SEEK_SET);
    data = malloc((size_t)n + 1);
    if (!data || fread(data, 1, (size_t)n, f) != (size_t)n) {
        fclose(f);
        free(data);
        return NULL;
    }
    fclose(f);
    *size = (size_t)n;
    return data;
}

int main(int argc, char **argv) {
    EngineOptions opt;
    char err[256], text[400];
    uint32_t none[16][2];
    unsigned long romSize = 0;
    const uint8_t *rom;
    uint8_t *script, *lines, *with;
    size_t scriptSize = 0, linesSize = 0;
    unsigned desyncs = 0;
    int p, ok, c, s, t1, t3, t4, n;
    FILE *file = argc > 3 ? fopen(argv[1], "rb") : NULL;
    if (!file) {
        printf("skipped: no ROM (round ROM SCRIPT LINES)\n");
        return 0;
    }
    fclose(file);
    engine_default_options(&opt);
    engine = engine_create(argv[1], &opt, err, sizeof err);
    if (!engine) {
        printf("FAIL the engine did not start: %s\n", err);
        return 1;
    }
    boot = malloc(engine_state_size(engine));
    script = read_file(argv[2], &scriptSize);
    lines = read_file(argv[3], &linesSize);
    if (!boot || !script || !lines) {
        printf("FAIL the script or the test's lines were not read\n");
        return 1;
    }
    engine_save(engine, boot);
    /* The pack's script with the test's lines after it, as the game reads a pack's script: after the ROM's bytes. */
    rom = engine_rom(engine, &romSize);
    with = calloc(1, romSize + scriptSize + linesSize);
    if (!with) {
        printf("FAIL out of memory\n");
        return 1;
    }
    memcpy(with, rom, romSize);
    memcpy(with + romSize, script, scriptSize);
    memcpy(with + romSize + scriptSize, lines, linesSize);
    engine_set_rom(engine, with, romSize + scriptSize + linesSize);
    g64_instances_pack_script((unsigned)romSize, (unsigned)(scriptSize + linesSize));
    g64_instances_canvas(0, SEED);
    memset(none, 0, sizeof none);
    host = g64_ihost_new_with(engine, boot, PLAYERS, 0x3Fu, none, ATLANTIS1, DEADLINE, host_send, NULL);
    ok = host != NULL;
    for (p = 0; p < PLAYERS; p++) {
        ids[p] = p;
        player[p] = p < 6 ? g64_iclient_new_with(engine, boot, PLAYERS, 0x3Fu, none, p, ATLANTIS1, WINDOW, DEADLINE,
                                                 player_send, &ids[p])
                          : NULL;
        ok &= p >= 6 || player[p] != NULL;
    }
    check(ok, "a host and six players start the pack in Atlantis 1");
    if (!ok)
        return 1;

    run(60);
    snprintf(text, sizeof text,
             "the options' defaults: ready %d frames, a round %d, %d for each glove out, one cursed in %d, a seer "
             "from %d players",
             num("tReadyDefault"), num("tRoundDefault"), num("tOutDefault"), num("tShareDefault"), num("tSeerDefault"));
    check(num("tReadyDefault") == 400 && num("tRoundDefault") == 4800 && num("tOutDefault") == 600 &&
              num("tShareDefault") == 4 && num("tSeerDefault") == 5,
          text);
    ok = shows(0, 0, "READY  100 HP  TRUST 100") && board_has("ROUND 1   READY");
    check(ok, "the ready time: each screen has READY, the points and the trust; the board counts down");

    /* ---- Round 1 */
    ok = run_to_mark(1, 1500);
    c = num("tC"), s = num("tS"), t1 = num("tT1"), t3 = num("tT3"), t4 = num("tT4");
    snprintf(text, sizeof text,
             "round 1: the gloves found %d places to stand; %d cursed (player %d), %d seer (player %d), %d true; "
             "charms %d, %d and %d",
             num("tSpots"), num("tCursed1"), c, num("tSeer1"), s, num("tTrue1"), num("tCharmsC"), num("tCharmsS"),
             num("tCharmsT"));
    check(ok && num("tSpots") >= 10 && num("tCursed1") == 1 && num("tSeer1") == 1 && num("tTrue1") == 4 &&
              num("tCharmsC") == 2 && num("tCharmsS") == 1 && num("tCharmsT") == 0 && same("tC") && same("tS"),
          text);
    if (!ok)
        return 1;
    ok = all_show(c, "CURSED  100 HP\nCHARMS 2") && all_show(s, "SEER  100 HP") && all_show(t1, "TRUE  100 HP");
    for (p = 0; p < 6; p++)
        if (p != c)
            ok &= !shows(0, p, "CURSED");
    snprintf(text, sizeof text, "SEER {%d}   0/6 FOUND", s);
    check(ok && board_has(text), "each player's own rows name their own role alone; the board names the seer");

    ok = run_to_mark(2, 300);
    snprintf(text, sizeof text, "a slap: the true glove has %d points and %d of the game's 3; no trust is at stake (%d)",
             num("tSlapPoints"), num("tSlapHealth"), num("tSlapLost"));
    check(ok && num("tSlapPoints") == 80 && num("tSlapHealth") == 3 && num("tSlapLost") == 0, text);
    check(num("tPouch") == 1 && all_show(c, "VENOM  COST 2  HAVE 2"), "L opens the pouch at VENOM");

    ok = run_to_mark(3, 300);
    snprintf(text, sizeof text,
             "VENOM costs 2 charms (%d left, set %d); B closes the pouch (%d); the next slap puts the glove out: in "
             "play %d, cause %d, by player %d, venom left %d",
             num("tVenomCharms"), num("tVenom"), num("tPouchClosed"), num("tOutAlive"), num("tOutCause"),
             num("tOutDoer"), num("tVenomLeft"));
    check(ok && num("tVenomCharms") == 0 && num("tVenom") == 1 && num("tPouchClosed") == 1 && num("tOutAlive") == 0 &&
              num("tOutCause") == 4 && num("tOutDoer") == c && num("tVenomLeft") == 0,
          text);
    n = num("tOutWatch");
    ok = n >= 0 && n != t1;
    for (p = 0; p < 6; p++)
        ok &= in_game(p) && G64HideWatching(t1) == n;
    snprintf(text, sizeof text,
             "its body lies (state %d, out %d, a clone %d units from the glove); its player watches player %d on "
             "every machine; the round is %d frames longer",
             num("tOutBody"), num("tOutIsOut"), num("tCloneFar"), n, num("tExtra"));
    check(ok && num("tOutBody") == 3 && num("tOutIsOut") == 1 && num("tCloneFar") >= 0 && num("tCloneFar") < 5 &&
              num("tExtra") == 600 && all_show(t1, "OUT  TRUE\nVIEW P"),
          text);

    ok = run_to_mark(4, 300);
    snprintf(text, sizeof text,
             "A gives the out player the next view (player %d); the seer's search: found %d, %d on the list, a trace "
             "on player %d, %d lines; the board's clock has the longer round only after the search (%d, then %d frames)",
             num("tOutWatch2"), num("tFound"), num("tFoundList"), num("tTrace"), num("tCard"), num("tExtraHidden"),
             num("tExtraTold"));
    check(ok && num("tOutWatch2") >= 0 && num("tOutWatch2") != n && num("tOutWatch2") != t1 && num("tFound") == 1 &&
              num("tFoundList") == 1 && num("tTrace") == c && num("tCard") == 3 && num("tExtraHidden") == 0 &&
              num("tExtraTold") == 600,
          text);
    snprintf(text, sizeof text, "{%d} TRUE", t1);
    check(board_has(text) && board_has("1/6 FOUND") && all_show(s, "TRACE "),
          "the board names the body and its role; the seer's row has the trace");

    ok = run_to_mark(5, 1200);
    snprintf(text, sizeof text,
             "a true glove's search: %d lines, no trace (%d), still %d on the list; a fall: killed %d, cause %d, in "
             "play %d, the body %d units from where the glove stood; the round is %d frames longer; the cursed have "
             "%d charm for two true gloves out",
             num("tCard2"), num("tTrace2"), num("tFoundList2"), num("tKill"), num("tFallCause"), num("tFallAlive"),
             num("tFallFar"), num("tExtra2"), num("tFallCharms"));
    check(ok && num("tCard2") == 2 && num("tTrace2") == 0 && num("tFoundList2") == 1 && num("tKill") == 1 &&
              num("tFallCause") == 6 && num("tFallAlive") == 0 && num("tFallFar") < 30 && num("tExtra2") == 1200 &&
              num("tFallCharms") == 2,
          text);
    snprintf(text, sizeof text, "HEX costs 1 charm (%d left, %d laid); a glove near it sees its count", num("tHexCharms"),
             num("tHexes"));
    check(num("tHexCharms") == 1 && num("tHexes") == 1 && all_large(t3, "HEX "), text);

    ok = run_to_mark(6, 1500);
    snprintf(text, sizeof text,
             "the hex bursts: cause %d, by player %d, %d hexes left; a player who joins late: a role %d, out %d, "
             "watches player %d",
             num("tHexCause"), num("tHexDoer"), num("tHexes2"), num("tJoinRole"), num("tJoinOut"), num("tJoinWatch"));
    check(ok && num("tHexCause") == 5 && num("tHexDoer") == c && num("tHexes2") == 0 && num("tJoinRole") == 0 &&
              num("tJoinOut") == 1 && num("tJoinWatch") >= 0 && all_show(6, "NEXT ROUND"),
          text);

    ok = run_to_mark(7, 1500);
    check(num("tLate") == 0x40, "the script reads the late joiner's buttons");
    snprintf(text, sizeof text,
             "the seer's WELL: %d charms left, %d well, the glove goes from %d to %d points, %d left in the well; a "
             "slam: the seer has %d and the true glove %d, cause %d",
             num("tWellCharms"), num("tWells"), num("tWellBefore"), num("tWellAfter"), num("tWellLeft"), num("tSlamS"),
             num("tSlamT"), num("tSlamCause"));
    check(ok && num("tWellCharms") == 0 && num("tWells") == 1 && num("tWellBefore") == 80 && num("tWellAfter") == 100 &&
              num("tWellLeft") == 130 && num("tSlamS") == 60 && num("tSlamT") == 60 && num("tSlamCause") == 2,
          text);
    snprintf(text, sizeof text,
             "the cursed glove gets %d charm for the seer; with no true glove and no seer left the cursed win (%d); "
             "every trust is %d; a glove put out brings a cursed glove from 50 to %d points, and to %d when it is alone "
             "against five (%d)",
             num("tSeerCharm"), num("tWinner1"), num("tTrustMin"), num("tKillPoints"), num("tLonePoints"), num("tLone"));
    check(num("tSeerCharm") == 1 && num("tWinner1") == 1 && num("tTrustMin") == 100 && num("tKillPoints") == 90 &&
              num("tLonePoints") == 100 && num("tLone") == 1,
          text);
    snprintf(text, sizeof text, "CURSED {%d}", c);
    ok = all_large(t4, "CURSED GLOVES WIN") && board_has(text);
    snprintf(text, sizeof text, "SEER {%d}", s);
    ok &= board_has(text);
    snprintf(text, sizeof text, "{%d}  SLAP  {%d}", c, t4);
    check(ok && board_has(text) && all_show(t4, "TRUE  TRUST 100"),
          "each screen names the winners, and the board every role and the last gloves out");

    /* ---- Round 2 */
    ok = run_to_mark(8, 2500);
    c = num("tC"), s = num("tS");
    snprintf(text, sizeof text,
             "round 2: %d players, %d cursed, %d seer; two slaps on the own side: %d points, %d trust at stake; "
             "VANISH (%d charm left) and FROG (%d left); RADAR: set %d, %d meters (the cursed glove is at %d), %d "
             "charms left",
             num("tPlayers2"), num("tCursed2"), num("tSeer2"), num("tFriendPoints"), num("tFriendLost"),
             num("tVanishCharms"), num("tFrogCharms"), num("tRadar"), num("tRadarShown"), num("tRadarWant"),
             num("tRadarCharms"));
    check(ok && num("tPlayers2") == 7 && num("tCursed2") == 1 && num("tSeer2") == 1 && num("tFriendPoints") == 60 &&
              num("tFriendLost") == 40 && num("tVanishCharms") == 1 && num("tFrogCharms") == 0 && num("tRadar") == 1 &&
              num("tRadarShown") == num("tRadarWant") && num("tRadarShown") >= 0 && num("tRadarCharms") == 0 &&
              all_show(s, "RADAR "),
          text);
    check(num("tHeldZ") == 1, "Z held opens the pouch, and R picks in it");
    if (!ok)
        return 1;

    /* ---- Round 3 */
    ok = run_to_mark(9, 2500);
    snprintf(text, sizeof text,
             "the time runs out after %d frames and the true gloves win (%d); the glove that harmed its own side has "
             "%d trust, the other %d; the session's value keeps %d",
             num("tPlayFrames"), num("tWinner2"), num("tTrustA"), num("tTrustV"), num("tSession"));
    check(ok && num("tPlayFrames") == 500 && num("tWinner2") == 2 && num("tTrustA") == 95 && num("tTrustV") == 100 &&
              num("tSession") == 5 && same("tSession"),
          text);
    check(num("tVanishOn") == 1 && num("tVanishOff") == 1,
          "VANISH makes the glove look like an object, and it has its own look back after that");
    if (!ok)
        return 1;
    c = num("tC"), s = num("tS");
    snprintf(text, sizeof text, "CURSED P%d", num("tC2") + 1);
    ok = num("tCursed3") == 2 && all_show(c, text);
    snprintf(text, sizeof text, "CURSED P%d", c + 1);
    ok &= all_show(num("tC2"), text);
    for (p = 0; p < 7; p++)
        if (p != c && p != num("tC2"))
            ok &= !shows(0, p, "CURSED");
    check(ok, "round 3: one glove in three is cursed; the two cursed see each other, and no one else sees them");

    ok = run_to_mark(10, 2500);
    check(num("tSafePoints") == 100, "a slap in the safe time after the deal takes no points");
    n = 100 - 20 * num("tPercentC") / 100 * 70 / 100;
    snprintf(text, sizeof text,
             "a glove with %d trust takes %d points with a slap; ARMOR (%d): the seer has %d points after a slap "
             "(%d wanted); HEX %d, after UNHEX %d, %d charm left",
             num("tPercentA"), 100 - num("tWeakPoints"), num("tArmor"), num("tArmorPoints"), n, num("tHexes3"),
             num("tUnhex"), num("tUnhexCharms"));
    check(ok && num("tPercentA") == 95 && num("tWeakPoints") == 81 && num("tArmor") == 1 && num("tArmorPoints") == n &&
              num("tHexes3") == 1 && num("tUnhex") == 0 && num("tUnhexCharms") == 1,
          text);
    snprintf(text, sizeof text,
             "the seer gets %d charm for a cursed glove out; the round goes on with one cursed glove left (%d); "
             "with none left the true gloves win (%d)",
             num("tSeerCharm3"), num("tPhaseMid"), num("tWinner3"));
    check(num("tSeerCharm3") == 1 && num("tPhaseMid") == 1 && num("tWinner3") == 2 && num("tDone") == 1 &&
              board_has("ROUND 3") && all_large(c, "TRUE GLOVES WIN"),
          text);
    snprintf(text, sizeof text, "no step of the test's lines ran out of time (step %d)", num("tFail"));
    check(num("tFail") == 0, text);

    run(100);
    for (p = 0; p < PLAYERS; p++)
        if (player[p])
            desyncs += g64_iclient_desyncs(player[p]);
    snprintf(text, sizeof text, "three rounds: %u desyncs, %u hash checks, %u mismatches", desyncs,
             g64_ihost_hash_matches(host), g64_ihost_hash_mismatches(host));
    check(desyncs == 0 && g64_ihost_hash_matches(host) > 100 && g64_ihost_hash_mismatches(host) == 0, text);
    printf("%s Cursed Gloves keeps its rules and the game the same on every machine\n", failed ? "FAIL" : "ok  ");
    return failed;
}
