#!/usr/bin/env python3
"""Pictures of Party Games in the real window, under Xvfb, through a lobby server on this machine.

A host starts with the pack in level 38 (--pack, --start-level 38), and a joiner takes the pack from the host. Both
windows save pictures at the game frames given. Look at them: the HUD's title, cue and each player's own line, the
legend, the board, and the marks on the floor. At the end both programs must have no desync, and the host no hash
mismatch. Keep the pictures outside the repository: they show the game.

    tests/window.py --rom ROM --game GAME --shots DIR [--frames F,F,...] [--input G64_TEST_INPUT]

GAME is the game's folder (game/g64coopdx after tools/game.sh client, and make server in it). It needs the ROM and
Xvfb, and skips without them.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import time

PACK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rom", required=True)
    ap.add_argument("--game", required=True)
    ap.add_argument("--shots", required=True)
    ap.add_argument("--frames", default="130,220,300,380,450,600,800,1000,1200,1400,1600,1800,2000,2200,2400")
    ap.add_argument("--input", default="")
    args = ap.parse_args()
    args.exe = os.path.join(args.game, "weemitt/build/studio64/weemitt-studio")
    args.lobby = os.path.join(args.game, "build/lobby")
    sys.path.insert(0, os.path.join(args.game, "tests/rom"))
    import startscreen
    from startscreen import Program, check
    from cheats_window import clean_end
    frames = [int(f) for f in args.frames.split(",")]
    if not shutil.which("Xvfb") or not os.path.exists(args.rom):
        print("skipped: no Xvfb or no ROM")
        return 0
    os.makedirs(args.shots, exist_ok=True)
    rd, wr = os.pipe()
    xvfb = subprocess.Popen(["Xvfb", "-noreset", "-displayfd", str(wr), "-screen", "0", "1280x960x24"], pass_fds=(wr,),
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.close(wr)
    display = ":" + os.read(rd, 16).decode().strip()
    lobby = subprocess.Popen([args.lobby], env=dict(os.environ, PORT=str(startscreen.LOBBY_PORT),
                                                    LOBBY_RELAY_PORT=str(startscreen.RELAY_PORT)),
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    work = tempfile.mkdtemp(prefix="party-window-")
    prefix = os.path.join(args.shots, "party-%s-")
    last = [(prefix % who) + "%05u.png" % frames[-1] for who in ("host", "join")]
    for who in ("host", "join"):
        for f in frames:
            old = (prefix % who) + "%05u.png" % f
            if os.path.exists(old):
                os.remove(old)
    ok = True
    host = joiner = None
    try:
        time.sleep(1)
        env = {"G64_LAUNCHER_AUTO": "host", "G64_LAUNCHER_START": "2", "SDL_VIDEO_WINDOW_POS": "0,0",
               "G64_TEST_SHOTS": (prefix % "host") + ":" + args.frames}
        if args.input:
            env["G64_TEST_INPUT"] = args.input
        host = Program(args, work, "host", display, env, ["--name", "HOSTY", "--pack", PACK, "--start-level", "38"])
        m = host.wait_for(r"Room code: ([A-Z0-9]{6})", 60)
        if not m:
            print(host.text()[-2000:])
            return 1
        joiner = Program(args, work, "join", display, {"G64_LAUNCHER_AUTO": "join:" + m.group(1),
                                                       "G64_LAUNCHER_PACK": "yes", "SDL_VIDEO_WINDOW_POS": "640,0",
                                                       "G64_TEST_SHOTS": (prefix % "join") + ":" + args.frames},
                         ["--name", "BUDDY"])
        deadline = time.time() + 900
        while time.time() < deadline and not all(os.path.exists(f) for f in last):
            time.sleep(1)
        ok &= check(all(os.path.exists(f) for f in last), "both windows took their pictures")
        time.sleep(2)
        ok &= check(clean_end(host) and clean_end(joiner, False), "no desync and no hash mismatch")
        for who in (host, joiner):
            text = who.text() + who.log()
            ok &= check("script:" not in text, "no script error in the log")
    finally:
        for who in (host, joiner):
            if who:
                who.stop()
        lobby.terminate()
        lobby.wait()
        xvfb.terminate()
        xvfb.wait()
        if os.environ.get("PARTY_KEEP"):
            print("the programs' folders: %s" % work)
        else:
            shutil.rmtree(work, ignore_errors=True)
    print("%s Party Games in the window" % ("ok  " if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
