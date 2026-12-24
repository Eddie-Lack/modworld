-- bots 4 9300
-- The bots' run (tools/bots.sh): the bots gather the garibs of a path, walk through it to the exit and reach the lair
-- behind it. The first bot's menu then takes everyone back to the town, fills the bank and leads to more regions.
outN, fails = 1, 0
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  trace = string.format("want %s, at %d, go %d, loop %d, time %d, purse %d, bank %d, cycle %d, keep %d", botWant or "-",
    val(AT) - 1, val(GO) - 1, val(LOOP), elapsed(), val(PURSE), val(BANK), val(CYCLE), val(KEEP))
  out1 = string.format("level %d, loop %d, a path walked: %s, the bank: %d", level, val(LOOP),
    val(CYCLE) & 15 > 0 and "yes" or "no", val(BANK))
  fails = (val(CYCLE) & 15 > 0 and val(BANK) >= 20 and val(LOOP) >= 1) and 0 or 1
end
