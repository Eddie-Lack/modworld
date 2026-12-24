-- bots 4 9300
-- The bots' run (tools/bots.sh): the first bot's menu takes everyone to three regions and back, skips time twice
-- and ends in the fourth region.
outN, fails = 1, 0
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  trace = string.format("want %s, at %d, go %d, loop %d, skipped %d, bank %d", botWant or "-", val(AT) - 1,
    val(GO) - 1, val(LOOP), val(SKIP), val(BANK))
  out1 = string.format("level %d, loop %d, time skipped: %s", level, val(LOOP), val(SKIP) > 0 and "yes" or "no")
  fails = (level == 25 and val(SKIP) > 0 and val(LOOP) >= 1) and 0 or 1
end
