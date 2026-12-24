-- run: players=8 level=38,18,13,33,23 frames=1000 options=3=3,5=2
-- random: 7 150
-- Eight players who press buttons at random, with two shadows and many items, in every stage. The script runs to the
-- end, and every machine has the same game.
local hits, outs = 0, 0
local T_board, T_board_call = {}, game.board
game.board = function(n, text) T_board[n] = text T_board_call(n, text) end
function on_frame()
  T_base()
  local t = game.frame()
  local n = 0
  each_fighter(function(f)
    n = n + 1
    if f.dmg > 0 then hits = hits + 1 end
    outs = math.max(outs, f.falls)
  end)
  if t == 200 then check("ten fighters are in the match", n == 10, "fighters " .. n) end
  if t == 200 then
    check("the board shows the first three in the match", T_board[4] ~= "" and T_board[5] == "", T_board[5])
  end
  if S.phase == "end" and T_board[6] == "" then T_short = true end
  if t == 995 then check("the board shows all after the match", not T_short) end
  if t == 990 then
    local list, sorted = standings(), true
    for i = 2, #list do sorted = sorted and score(list[i - 1]) >= score(list[i]) end
    check("the board lists every fighter, the best first", #list == 10 and sorted)
    check("gloves were hit", hits > 0)
    check("the match is running", S.phase == "fight" or S.phase == "end" or S.phase == "count", S.phase)
  end
end
