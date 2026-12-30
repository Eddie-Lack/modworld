-- A test that no button leaves a glove unable to walk, for the runner with walk.txt (tests/README.md). A player
-- taps each button in turn: with a pick open, in the build time and in wave 1. After each tap the glove walks for a
-- second. C-up comes in each of the three, because under this mod's camera it once left the glove standing for good.
tdFail = 0
local fails, note = 0, ""
local taps = {
  {185, "C-up"},
  {255, "A"},
  {325, "B"},
  {395, "Z"},
  {465, "C-up"},
  {535, "Start"},
  {605, "D-pad up"},
  {675, "D-pad down"},
  {745, "D-pad left"},
  {815, "D-pad right"},
  {885, "L"},
  {955, "R"},
  {1025, "C-down"},
  {1095, "C-left"},
  {1165, "C-right"},
  {1235, "C-up"},
}
local at, phases = {}, {}
local old_frame = on_frame
function on_frame()
  old_frame()
  local f = game.frame()
  for i, tap in ipairs(taps) do
    if f == tap[1] then
      at[i] = game.pos(0)
      phases[i] = players[0].picks > 0 and "pick" or G.phase
    elseif f == tap[1] + 22 then
      local moved = math.abs(game.pos(0) - at[i])
      if moved < 30 then
        fails = fails + 1
        note = note .. tap[2] .. " (" .. phases[i] .. "): walked " .. math.floor(moved) .. "; "
      end
    end
  end
  if f == taps[#taps][1] + 22 then
    if phases[1] ~= "pick" or phases[5] ~= "build" or phases[#taps] ~= "wave" then
      fails = fails + 1
      note = note .. "C-up was not tried with a pick open, in the build time and in a wave; "
    end
    tdFail = fails
    tdOut1 = #taps .. " buttons, " .. fails .. " failed " .. note
  end
end
