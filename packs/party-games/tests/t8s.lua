TEST_GAME = 8
local seq, was, at, asking = {}, "", 0, false
local bits = {A = 0x8000, B = 0x4000, Z = 0x2000}
function test_before(f)
  testButtons = 0
  local cue = nil
  for k in pairs(bits) do
    if string.find(testHud, "[" .. k .. "]", 1, true) then cue = k end
  end
  if cue and was ~= cue then
    if asking then seq, asking = {}, false end
    seq[#seq + 1] = cue
  end
  was = cue or ""
  if string.find(testHud, "[?]", 1, true) then
    if not asking then asking, at = true, f end
    local i, step = (f - at) // 6 + 1, (f - at) % 6
    if step == 2 and seq[i] then testButtons = bits[seq[i]] end
  end
end