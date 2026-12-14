-- ACTWATCH=hex: log every write of that character code to an object's +$72 (blocks start at $xx6C, so
-- +$72 is at $xxDE): frame, block, writer PC, with a snapshot (first 40). Loaded by mame_play.lua.
local code = tonumber(os.getenv("ACTWATCH") or "", 16)
if not code then return end
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local scr = manager.machine.screens[":screen"]
local log = io.open(os.getenv("ACTWATCH_LOG") or "actwatch.txt", "w")
local n = 0
ACTWATCH_TAP = sp:install_write_tap(0x100000, 0x10FFFF, "actwatch", function(offset, data, mask)
  if (offset & 0xFF) == 0xDE and mask == 0xFFFF and data == code then
    local f = scr:frame_number()
    log:write(string.format("%d %06X %06X %d\n", f, offset - 0x72, cpu.state["CURPC"].value, sp:read_u16(0x1001F6))); log:flush()
    n = n + 1
    if n <= 40 then scr:snapshot(string.format("act%02X_%06d.png", code, f)) end
  end
end)
