-- MIXED: T1: how many of the five flicks lie on pads. T2: 1 when a taken pad lost its object. T3: 1 when the object
-- came back with the item.
TEND = 680
TKEEP = 1
T1, T2, T3 = 0, 0, 0
local took
function steps(t)
  if t == 0 then
    local seen = {}
    for n = 1, #pads do
      if pads[n].flick and not seen[pads[n].flick] then
        seen[pads[n].flick] = true
        T1 = T1 + 1
      end
    end
  end
  if t == 5 then game.place(0, pads[1].x, pads[1].y + 12, pads[1].z) end
  if not took and pads[1].readyAt > game.frame() then took = true end
  if took and not pads[1].k then T2 = 1 end
  if T2 == 1 and pads[1].k and pads[1].readyAt <= game.frame() then T3 = 1 end
  -- The glove leaves the pad.
  if took and t == 60 then game.place(0, spawns[1][1], spawns[1][2] + 12, spawns[1][3]) end
end
