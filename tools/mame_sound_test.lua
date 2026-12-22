-- Sound test: sends each sound command to the Z80 driver and logs what the driver does with the YM2610.
-- From frame START (default 1200) the game's own writes to REG_SOUND ($320000) are replaced by $00 (the
-- driver's no-op), then for each command: $03 (driver reset), 30 frames later the command, and SLOT frames
-- (default 480) of listening. Run MAME with -wavwrite to record the sound; the slots are cut by
-- tools/sound_split.py from SOUNDLOG.
-- CMDS entries above $FF are sent as two bytes on two frames (prefix $18, $1A, $14, $0A then the code).
-- Env: SOUNDLOG=<csv> "cmd,frame,fm_keyon,ssg,adpcma_keyon,adpcmb_start,ym_writes";
--      CMDS="20,21,..." (hex; default: every command the driver's type table at $596E gives a handler,
--      $20-$FF); SLOT, START.
--      ADDRLOG=<csv>: every sample started, "cmd,codec,start,end,delta_n" (V ROM address in units of 256 bytes;
--      ADPCM-A from part B registers $10-$2D at each key-on, ADPCM-B from part A $12-$15 at each start).
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local zio = manager.machine.devices[":audiocpu"].spaces["io"]
local scr = manager.machine.screens[":screen"]
local slot = tonumber(os.getenv("SLOT") or "480")
local start = tonumber(os.getenv("START") or "1200")
local cmds = {}
if os.getenv("CMDS") then
  for h in string.gmatch(os.getenv("CMDS"), "%x+") do cmds[#cmds + 1] = tonumber(h, 16) end
else
  local m1 = manager.machine.memory.regions[":cslot1:audiocpu"]
  for c = 0x20, 0xFF do if m1:read_u8(0x596E + c) ~= 0 then cmds[#cmds + 1] = c end end
end
local mine = false
SND_TAP = nil
local function tap68()
  if SND_TAP then SND_TAP:remove() end
  SND_TAP = sp:install_write_tap(0x320000, 0x320001, "sndblock", function(offset, data, mask)
    if mine then return data end
    return 0
  end)
end
-- YM2610 writes: port 4/5 = address/data of part A, 6/7 = part B
local a4, a6 = 0, 0
local ra, rb = {}, {}
local alog = os.getenv("ADDRLOG") and assert(io.open(os.getenv("ADDRLOG"), "w"))
if alog then alog:write("cmd,codec,start,end,delta_n\n") end
local cur = nil
YM_TAP = nil
local function tapz80()
  if YM_TAP then YM_TAP:remove() end
  YM_TAP = zio:install_write_tap(0x0000, 0xFFFF, "ymlog", function(offset, data, mask)
    local p = offset & 0xFF
    if not cur then return data end
    if p == 4 then a4 = data elseif p == 6 then a6 = data
    elseif p == 5 then
      ra[a4] = data
      if alog and a4 == 0x10 and (data & 0x80) ~= 0 then
        alog:write(string.format("%04X,B,%04X,%04X,%04X\n", cur.cmd, (ra[0x13] or 0) * 256 + (ra[0x12] or 0), (ra[0x15] or 0) * 256 + (ra[0x14] or 0), (ra[0x1A] or 0) * 256 + (ra[0x19] or 0)))
      end
      cur.ym = cur.ym + 1
      if a4 == 0x28 and (data & 0xF0) ~= 0 then cur.fm = cur.fm + 1 end
      if a4 >= 0x08 and a4 <= 0x0A and (data & 0x1F) ~= 0 then cur.ssg = cur.ssg + 1 end
      if a4 == 0x10 and (data & 0x80) ~= 0 then cur.adb = cur.adb + 1 end
    elseif p == 7 then
      rb[a6] = data
      if alog and a6 == 0x00 and (data & 0x80) == 0 then
        for ch = 0, 5 do
          if (data >> ch) & 1 == 1 then
            alog:write(string.format("%04X,A,%04X,%04X", cur.cmd, (rb[0x18 + ch] or 0) * 256 + (rb[0x10 + ch] or 0), (rb[0x28 + ch] or 0) * 256 + (rb[0x20 + ch] or 0)) .. ",\n")
          end
        end
      end
      cur.ym = cur.ym + 1
      if a6 == 0x00 and (data & 0x80) == 0 and (data & 0x3F) ~= 0 then cur.ada = cur.ada + 1 end
    end
    return data
  end)
end
local log = assert(io.open(os.getenv("SOUNDLOG") or "soundlog.csv", "w"))
log:write("cmd,frame,fm_keyon,ssg,adpcma_keyon,adpcmb_start,ym_writes\n")
local i, t0 = 0, nil
local function flush()
  if cur then log:write(string.format("%04X,%d,%d,%d,%d,%d,%d\n", cur.cmd, cur.frame, cur.fm, cur.ssg, cur.ada, cur.adb, cur.ym)); log:flush() end
end
local function send(v) mine = true; sp:write_u8(0x320000, v); mine = false end
emu.register_frame_done(function()
  local f = scr:frame_number()
  if f < start then return end
  tap68(); tapz80()
  if not t0 then t0 = f; print("sound test from frame " .. f .. ", " .. #cmds .. " commands") end
  local k = f - t0
  local n = k // slot + 1
  local r = k % slot
  if n > #cmds then flush(); cur = nil; log:close(); manager.machine:exit(); return end
  if r == 0 then flush(); cur = nil; if not os.getenv("NORESET") then send(tonumber(os.getenv("RESETCMD") or "03", 16)) end end
  -- a command above $FF is a pair sent on two frames, as the game does: prefix (high byte), then low byte
  if r == 30 then
    cur = {cmd = cmds[n], frame = f, fm = 0, ssg = 0, ada = 0, adb = 0, ym = 0}
    if cmds[n] > 0xFF then send(cmds[n] >> 8) else send(cmds[n]) end
  end
  if r == 31 and cmds[n] > 0xFF then send(cmds[n] & 0xFF) end
end)
