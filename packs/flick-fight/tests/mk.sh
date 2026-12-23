#!/bin/bash
# mk.sh [sed expressions...]: a test copy of the pack in work/t with changes, and a debug log of the match's events.
cd "$(dirname "$0")"
rm -rf t; cp -r .. t.tmp; rm -rf t; mv t.tmp t; rm -rf t/docs t/tests t/README.md
for e in "$@"; do sed -i "$e" t/script.lua; done
cat >> t/script.lua <<'LUA'
-- Test log.
local base_frame = on_frame
local lastPhase
function on_frame()
  local ok, err = pcall(base_frame)
  if not ok then game.log("T ERROR " .. err) error(err) end
  local f = game.frame()
  if phase ~= lastPhase then
    lastPhase = phase
    game.log("T f " .. f .. " phase " .. phase)
    if phase == "play" or phase == "count" then
      for p = 0, 15 do
        if here[p] then local x, y, z = game.pos(p) game.log("T p" .. p .. " at " .. int(x) .. " " .. int(y) .. " " .. int(z)) end
      end
      for n = 1, #pads do game.log("T pad " .. n .. " " .. pads[n].kind .. " " .. (pads[n].flick or 0) .. " at " .. int(pads[n].x) .. " " .. int(pads[n].y) .. " " .. int(pads[n].z) .. " k " .. (pads[n].k or -1)) end
      for n = 1, #spawns do game.log("T spawn " .. n .. " at " .. int(spawns[n][1]) .. " " .. int(spawns[n][2]) .. " " .. int(spawns[n][3])) end
    end
  end
  if f % 20 == 0 and (phase == "play" or phase == "count") then
    local t = "T f " .. f
    for p = 0, 15 do
      if here[p] then
        local s = S[p]
        local x, y, z = game.pos(p)
        t = t .. " | p" .. p .. " " .. s.state .. " hp " .. int(s.hp) .. " ar " .. int(s.ar) .. " fl " .. s.flick .. " sc " .. s.score .. " at " .. int(x) .. " " .. int(y) .. " " .. int(z) .. " h " .. int(s.hx * 100) .. " " .. int(s.hz * 100)
      end
    end
    game.log(t)
  end
end
LUA
[ -n "$HARNESS" ] && cat $HARNESS >> t/script.lua
"$PACK_TOOL" check t | tail -1
