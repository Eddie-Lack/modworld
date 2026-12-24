#!/usr/bin/env python3
"""Writes level.xml, the level's source for the level tool: the course's ground, a flag in every cup, the aim
marker and the rings. Usage: make_level.py HOME, where HOME is the level tool's user folder that holds the imported
models (build.sh). The models' ids come from that folder's meta.json files."""

import json
import os
import sys

import make_course as course

PIN, MARK, RING = course.PIN, course.MARK, course.RING
# A checkpoint of the game's own, where the gloves start. Its object comes from each player's ROM.
HOOP = "0x70210547"


def pieces(home):
    found = {}
    root = os.path.join(home, "custom")
    for name in sorted(os.listdir(root)):
        with open(os.path.join(root, name, "meta.json")) as f:
            meta = json.load(f)
        found[meta["name"]] = meta["pieces"]
    return found


def main():
    models = pieces(sys.argv[1])
    out = ["<?xml version='1.0' encoding='utf-8'?>",
           '<Level name="GOLF" libgarib-version="unknown+gcf87929" data-format-version="87197ff">']
    first = course.HOLES[0]
    tx, tz = first["tee"]
    ty = course.height(tx, tz)
    out += ['  <Platform object_id="%s" name="hoop.nd">' % HOOP,
            '    <PlatSetInitialPos x="%.1f" y="%.1f" z="%.1f"/>' % (tx, ty + 40.0, tz - 40.0),
            '    <PlatCheckpoint u16_0x17="0" theta="0.0"/>',
            '    <PlatNoClip/>',
            '  </Platform>']
    ground = sorted((name for name in models if name.startswith("course")), key=lambda name: int(name[6:]))
    for name in ground:
        # A piece that the level tool cut has a crack where it was cut.
        assert len(models[name]) == 1
        p = models[name][0]
        o = p["offset"]
        out.append('  <LandActor object_id="%s" name="%s" x="%.3f" y="%.3f" z="%.3f"/>' % (
            p["id"], p["name"], o[0], o[1], o[2]))

    def platform(model, tag, x, y, z, solid=False):
        # The game moves only a platform that things can touch, so the marker and the rings are solid.
        p = models[model][0]
        o = p["offset"]
        rows = ['  <Platform object_id="%s" name="%s">' % (p["id"], p["name"]),
                '    <PlatSetInitialPos x="%.3f" y="%.3f" z="%.3f"/>' % (x + o[0], y + o[1], z + o[2]),
                '    <PlatSetTag tag="%d"/>' % tag]
        if not solid:
            rows.append('    <PlatNoClip/>')
        return rows + ['  </Platform>']

    ring = 0
    for k, h in enumerate(course.HOLES):
        cx, cz = round(h["cup"][0] / course.CELL) * course.CELL, round(h["cup"][1] / course.CELL) * course.CELL
        out += platform("pin", PIN + k, cx, course.height(cx, cz), cz)
        for r in h["rings"]:
            out += platform("ring%d" % course.ring_facing(h, r), RING + ring, r[0], course.height(r[0], r[1]) + r[2], r[1], solid=True)
            ring += 1
    out += platform("mark", MARK, tx, ty - 200.0, tz, solid=True)
    out += ['  <AmbientLight r="130" g="130" b="130"/>',
            '  <DiffuseLight r="200" g="200" b="190" theta_x="0.0" theta_y="3.7"/>',
            '  <DiffuseLight r="120" g="120" b="140" theta_x="4.28" theta_y="0.0"/>',
            '  <FogConfiguration fog_enabled="1" r="170" g="210" b="255" fog_distance="996" near_clip="1500"/>',
            '  <BallSpawnPoint type="0" x="%.1f" y="%.1f" z="%.1f"/>' % (tx, ty + 12.0, tz),
            '  <EndLevelData/>',
            '</Level>']
    with open(os.path.join(course.HERE, "level.xml"), "w", newline="\n") as f:
        f.write("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
