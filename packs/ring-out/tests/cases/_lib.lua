
-- The tests' part. The runner adds it after the script, and a case's file after it. They see the script's locals.
T_PASS, T_FAIL = 0, 0
local T_done = {}
local function check(name, ok, note)
  if T_done[name] then return end
  T_done[name] = true
  if ok then T_PASS = T_PASS + 1 else T_FAIL = T_FAIL + 1 end
  game.log((ok and "ok   " or "FAIL ") .. name .. (note and ("  " .. note) or ""))
end
local function near(a, b) return a - b < 0.001 and b - a < 0.001 end
-- Puts fighter a at the middle and fighter b at dz from it. a faces b. Both are at rest and can be hit. A glove
-- that holds its ball is there 3 frames later.
local function stand(a, b, dz, ax, az)
  local st = S.stage
  local fa, fb = S.fighters[a], S.fighters[b]
  ax, az = ax or st.cx, az or st.cz
  for _, f in ipairs({fa, fb}) do
    f.launch, f.attack, f.stunUntil, f.coolUntil, f.safeUntil, f.settle = nil, nil, 0, 0, 0, nil
    f.backAt, f.eye = nil, nil
    f.guard, f.guarding, f.bDown, f.charging, f.slamUntil = GUARD_FULL, false, nil, false, 0
  end
  put(fa, ax, az, 0)
  if is_shadow(b) then
    put_shadow(fb, ax, game.ground(ax, st.floor + 100, az + dz) or st.floor, az + dz, 200)
  else
    put(fb, ax, az + dz, 0)
  end
  fa.fx, fa.fz = 0, 1
  fa.lx, fa.lz = nil, nil
end
local T_base = on_frame
local T_actions = {}
local T_base_action = on_action
function on_action(p, name)
  T_actions[name] = (T_actions[name] or 0) + 1
  T_base_action(p, name)
end
