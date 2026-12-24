-- run: players=2 level=38,18 frames=900 options=3=3,5=0
-- Items come at random places inside the stage and go away after a while. The items with a meaning of the mod's own
-- are taken by a touch: one takes damage away, one adds damage and launches. The ring's marks cannot be taken.
local kinds, most, d0 = {}, 0, 0
local old
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if not a or not b then return end
  local st = S.stage
  if #S.items > most then most = #S.items end
  for i = 1, #S.items do
    local it = S.items[i]
    kinds[it.kind] = true
    local x, y, z, kind, there = game.pickup(it.index)
    check("an item is inside the stage", x and (x - st.cx) ^ 2 + (z - st.cz) ^ 2 <= st.edge ^ 2)
    check("an item is one of the game's pick-ups", kind == it.kind and there)
  end
  if st.marks and t == 300 then
    check("the ring has its marks", S.marks == st.marks)
    game.place(1, st.cx, st.floor + 13, st.cz + st.ring - 3)
  end
  if st.marks and t == 330 then
    local x, y, z, kind, there = game.pickup(0)
    check("a mark cannot be taken", kind == MARK and there and game.pickup_count() >= st.marks)
    put(b, st.cx, st.cz - 100, 0)
  end
  -- The test makes an item of each of the mod's own kinds, and player 0 touches it.
  local function make(kind, dx)
    local x, z = st.cx + dx, st.cz + 60
    local index = game.pickup_count()
    local y = (game.ground(x, st.floor + 100, z) or st.floor) + 14
    check("the test's item " .. kind .. " is made", game.spawn_pickup(kind, x, y, z))
    S.items[#S.items + 1] = {index = index, kind = kind, born = t}
    return index, x, y, z
  end
  if t == 420 then
    local index, x, y, z = make(HEAL, 0)
    a.dmg, a.safeUntil = 50, 0
    game.place(0, x, y, z)
  end
  if t == 435 then check("the heal item takes 40 away", a.dmg == 10, "damage " .. a.dmg) end
  if t == 440 then
    local index, x, y, z = make(MINE, 40)
    a.dmg, a.safeUntil = 0, 0
    game.place(0, x, y, z)
  end
  if t == 455 then check("the mine adds 25", a.dmg == 25, "damage " .. a.dmg) end
  if t == 460 then
    put(a, st.cx, st.cz - 60, 0)
    old = make(GIANT, 80)
  end
  if t == 470 then check("an item lies there", select(5, game.pickup(old)) == true) end
  if t == 460 + ITEM_LIFE + 5 then check("an item goes away after a while", select(5, game.pickup(old)) ~= true) end
  if t == 890 then check("items came", most >= 1 and most <= ITEM_MAX + 1, "most " .. most) end
end
