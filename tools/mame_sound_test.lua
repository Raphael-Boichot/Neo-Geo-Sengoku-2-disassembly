-- Sound test: sends each sound command to the Z80 driver and logs what the driver does with the YM2610.
-- From frame START (default 1200) the game's own writes to REG_SOUND ($320000) are replaced by $00 (the
-- driver's no-op), then for each command: $03 (driver reset), $07 (allow music and effects: after $03 the drivers
-- refuse everything until then), 30 frames after the reset the command, and SLOT frames
-- (default 480) of listening. Run MAME with -wavwrite to record the sound; the slots are cut by
-- tools/sound_split.py from SOUNDLOG.
-- CMDS entries above $FF are sent as two bytes on two frames (prefix $18, $1A, $14, $0A then the code).
-- Env: SOUNDLOG=<csv> "cmd,frame,fm_keyon,ssg,adpcma_keyon,adpcmb_start,ym_writes,last_note";
--      last_note: frames from the command to the last note or sample started
--      CMDS="20,21,..." (hex; default: every command the driver's type table at TYPES (hex address, required then) gives a handler,
--      $20-$FF); SLOT, START.
--      SAMPLES=<csv> "cmd,unit,start,end,delta": every ADPCM sample started (addresses in 256-byte units), once per command.
-- RESETCMD=<hex>: one command instead of $03 and $07; notes of the command before may then be counted.
-- For the drivers "by MAKOTO" and "by Mr.Pac". TYPES is $6836 in King of the Monsters 2.
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local zio = manager.machine.devices[":audiocpu"].spaces["io"]
local scr = manager.machine.screens[":screen"]
local slot = tonumber(os.getenv("SLOT") or "480")
local start = tonumber(os.getenv("START") or "1200")
local cmds = {}
if os.getenv("CMDS") then
  for h in string.gmatch(os.getenv("CMDS"), "%x+") do cmds[#cmds + 1] = tonumber(h, 16) end
else
  local TYPES = assert(tonumber(os.getenv("TYPES") or "", 16), "give CMDS or TYPES")
  local m1 = manager.machine.memory.regions[":cslot1:audiocpu"]
  for c = 0x20, 0xFF do if m1:read_u8(TYPES + c) ~= 0 then cmds[#cmds + 1] = c end end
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
local reg_a, reg_b, seen = {}, {}, {}
local samples = os.getenv("SAMPLES") and assert(io.open(os.getenv("SAMPLES"), "w"))
if samples then samples:write("cmd,unit,start,end,delta\n") end
local cur = nil
local function sample(unit, first, last, delta)
  local line = string.format("%04X,%s,%04X,%04X,%04X", cur.cmd, unit, first, last, delta)
  if samples and not seen[line] then seen[line] = true; samples:write(line, "\n"); samples:flush() end
end
YM_TAP = nil
local function tapz80()
  if YM_TAP then YM_TAP:remove() end
  YM_TAP = zio:install_write_tap(0x0000, 0xFFFF, "ymlog", function(offset, data, mask)
    local p = offset & 0xFF
    if not cur then return data end
    local notes = cur.fm + cur.ssg + cur.ada + cur.adb
    if p == 4 then a4 = data elseif p == 6 then a6 = data
    elseif p == 5 then
      cur.ym = cur.ym + 1
      reg_a[a4] = data
      if a4 == 0x28 and (data & 0xF0) ~= 0 then cur.fm = cur.fm + 1 end
      if a4 >= 0x08 and a4 <= 0x0A and (data & 0x1F) ~= 0 then cur.ssg = cur.ssg + 1 end
      if a4 == 0x10 and (data & 0x80) ~= 0 then
        cur.adb = cur.adb + 1
        local r = function(n) return reg_a[n] or 0 end
        sample("B", r(0x12) | r(0x13) << 8, r(0x14) | r(0x15) << 8, r(0x19) | r(0x1A) << 8)
      end
    elseif p == 7 then
      cur.ym = cur.ym + 1
      reg_b[a6] = data
      if a6 == 0x00 and (data & 0x80) == 0 and (data & 0x3F) ~= 0 then
        cur.ada = cur.ada + 1
        for ch = 0, 5 do
          if data & (1 << ch) ~= 0 then
            local r = function(n) return reg_b[n + ch] or 0 end
            sample("A", r(0x10) | r(0x18) << 8, r(0x20) | r(0x28) << 8, 0)
          end
        end
      end
    end
    if cur.fm + cur.ssg + cur.ada + cur.adb ~= notes then cur.last = scr:frame_number() - cur.frame end
    return data
  end)
end
local log = assert(io.open(os.getenv("SOUNDLOG") or "soundlog.csv", "w"))
log:write("cmd,frame,fm_keyon,ssg,adpcma_keyon,adpcmb_start,ym_writes,last_note\n")
local i, t0 = 0, nil
local function flush()
  if cur then log:write(string.format("%04X,%d,%d,%d,%d,%d,%d,%d\n", cur.cmd, cur.frame, cur.fm, cur.ssg, cur.ada, cur.adb, cur.ym, cur.last)); log:flush() end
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
  if r == 20 and not os.getenv("NORESET") and not os.getenv("RESETCMD") then send(0x07) end      -- allow all, as the system ROM does
  -- a command above $FF is a pair sent on two frames, as the game does: prefix (high byte), then low byte
  if r == 30 then
    cur = {cmd = cmds[n], frame = f, fm = 0, ssg = 0, ada = 0, adb = 0, ym = 0, last = 0}
    if cmds[n] > 0xFF then send(cmds[n] >> 8) else send(cmds[n]) end
  end
  if r == 31 and cmds[n] > 0xFF then send(cmds[n] & 0xFF) end
end)
