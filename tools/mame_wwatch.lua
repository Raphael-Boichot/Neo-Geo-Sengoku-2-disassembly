-- WWATCH=addr,addr,... (hex, byte or word addresses): logs every CPU write to them into WWATCH_OUT
-- (default wwatch.txt): frame, pc, address, value. Loaded by mame_play.lua; does nothing without WWATCH.
local list = os.getenv("WWATCH")
if not list then return end
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local scr = manager.machine.screens[":screen"]
local out = io.open(os.getenv("WWATCH_OUT") or "wwatch.txt", "w")
WWATCH_TAPS = WWATCH_TAPS or {}
for a in list:gmatch("[^,]+") do
  local ad = tonumber(a, 16)
  local lo = ad & ~1
  WWATCH_TAPS[#WWATCH_TAPS + 1] = sp:install_write_tap(lo, lo + 1, "wwatch_" .. a, function(offset, data, mask)
    out:write(string.format("%d %06X %06X %04X %04X\n", scr:frame_number(), cpu.state["CURPC"].value, offset, data, mask))
    out:flush()
  end)
end
