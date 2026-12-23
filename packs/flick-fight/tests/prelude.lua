
-- Test lines, after the pack's script (tests/run.sh). They put the spawn points in a row near the level's start,
-- count what happens in the numbers T1 to T24, and keep a log in TLOG1, TLOG2 and so on. A case's own lines follow.
TLOGN = 0
TSPACE = TSPACE or 140            -- units between two spawn points
TEND = TEND or 100000             -- the numbers stay as they are from this frame on
-- TPLAYERS: how many spawn points the row has (2). TKEEP: the level's own spawn points stay.
THITS, TKOS, TOUTS = {}, {}, {}   -- by player: hits taken, knockouts made, times knocked out
for p = 0, 15 do THITS[p], TKOS[p], TOUTS[p] = 0, 0, 0 end
TFRIENDLY = 0                     -- hits by a player with the hit player's team number
local function str(v)
  if v == nil then return "nil" end
  if v == true then return "yes" end
  if v == false then return "no" end
  return "" .. v
end
function tlog(text)
  if TLOGN < 400 then
    TLOGN = TLOGN + 1
    _G["TLOG" .. TLOGN] = string.sub(game.frame() .. " " .. text, 1, 120)
  end
end
function steps(t) end
function finish() end
local real_hurt, real_out = hurt, knocked_out
function hurt(q, points, by)
  local ok = real_hurt(q, points, by)
  if ok and game.frame() < TEND then
    THITS[q] = THITS[q] + 1
    if by and by ~= q and by % 2 == q % 2 then TFRIENDLY = TFRIENDLY + 1 end
    tlog("hit p" .. q .. " by " .. str(by) .. " " .. int(points) .. " hp " .. int(S[q].hp) .. " ar " .. int(S[q].ar))
  end
  return ok
end
function knocked_out(q, by, natural)
  local was = S[q].state
  real_out(q, by, natural)
  if was == "alive" and game.frame() < TEND then
    TOUTS[q] = TOUTS[q] + 1
    if by and by ~= q then TKOS[by] = TKOS[by] + 1 end
    tlog("out p" .. q .. " by " .. str(by) .. (natural and " natural" or ""))
  end
end
local playFrom, lastPhase, placed
local real_frame = on_frame
function on_frame()
  local f = game.frame()
  if not placed and #spawns > 0 and originX then
    placed = true
    TSPAWNS, TPADS = #spawns, #pads
    tlog("scan: " .. #spawns .. " spawns, " .. #pads .. " pads")
    local n = TPLAYERS or 2
    if not TKEEP then spawns = {} else n = 0 end
    for k = 1, n do
      local x = originX + (k - 1 - (n - 1) / 2) * TSPACE
      local g = game.ground(x, originY + 60, originZ)
      spawns[k] = { x, g or originY, originZ }
    end
    -- The garib or the crystal starts where player THOME starts.
    if THOME then home.x, home.y, home.z = spawns[THOME + 1][1], spawns[THOME + 1][2], spawns[THOME + 1][3] end
  end
  local ok, err = pcall(real_frame)
  if not ok then
    T24 = 1
    tlog("ERROR " .. str(err))
    return
  end
  if phase ~= lastPhase then
    lastPhase = phase
    tlog("phase " .. phase)
    if phase == "play" then playFrom = f else playFrom = nil end
  end
  if f >= TEND then
    if f == TEND then finish() end
    return
  end
  if playFrom then
    ok, err = pcall(steps, f - playFrom)
    if not ok then
      T24 = 1
      tlog("ERROR in the test: " .. str(err))
    end
  end
end
