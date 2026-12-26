-- Notes of one tune as the YM2610 receives them, to compare with the walk of tools/music.py (music.py ... --compare).
-- From frame START (default 1200) the game's own sound codes are replaced by $00; then $07 (the reset of this driver), 30 frames later the tune.
-- Env: CMD=<hex code>, FRAMES=<length, default 1800>, NOTELOG=<csv> "seconds,unit,value":
--      unit 1-4 = FM channel, value = block and F-number (hex) at the key on; unit A1-A6 = ADPCM-A channel, value = start of the sample;
--      unit B = ADPCM-B, value = delta-N. The time is that of the emulated machine.
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local zio = manager.machine.devices[":audiocpu"].spaces["io"]
local scr = manager.machine.screens[":screen"]
local cmd = tonumber(os.getenv("CMD"), 16)
local start, len = tonumber(os.getenv("START") or "1200"), tonumber(os.getenv("FRAMES") or "1800")
local log = assert(io.open(os.getenv("NOTELOG"), "w"))
log:write("seconds,unit,value\n")
local mine, on = false, false
local a, b, ra, rb = 0, 0, {}, {}
local function put(unit, value)
  if on then log:write(string.format("%.4f,%s,%04X\n", manager.machine.time:as_double(), unit, value)) end
end
local function tap68()
  if SND_TAP then SND_TAP:remove() end
  SND_TAP = sp:install_write_tap(0x320000, 0x320001, "sndblock", function(offset, data) if mine then return data end return 0 end)
end
local function tapz80()
  if YM_TAP then YM_TAP:remove() end
  YM_TAP = zio:install_write_tap(0x0000, 0xFFFF, "ymlog", function(offset, data)
    local p = offset & 0xFF
    if p == 4 then a = data elseif p == 6 then b = data
    elseif p == 5 then
      ra[a] = data
      if a == 0x28 and (data & 0xF0) ~= 0 then
        local r = (data & 4) ~= 0 and rb or ra
        put(tostring((data & 3) + ((data & 4) ~= 0 and 2 or 0)),       -- 1, 2, 5, 6 = channels 1 to 4
            (r[0xA4 + (data & 3)] or 0) << 8 | (r[0xA0 + (data & 3)] or 0))
      elseif a == 0x10 and (data & 0x80) ~= 0 then put("B", (ra[0x1A] or 0) << 8 | (ra[0x19] or 0)) end
    elseif p == 7 then
      rb[b] = data
      if b == 0 and (data & 0x80) == 0 then
        for c = 0, 5 do if data >> c & 1 == 1 then put("A" .. (c + 1), (rb[0x18 + c] or 0) << 8 | (rb[0x10 + c] or 0)) end end
      end
    end
  end)
end
local function send(v) mine = true; sp:write_u8(0x320000, v); mine = false end
FRAME = emu.add_machine_frame_notifier(function()
  local f = scr:frame_number()
  if f < start then return end
  tap68(); tapz80()                                                 -- MAME drops the taps when the banks change
  if f == start then send(0x07)
  elseif f == start + 30 then on = true; send(cmd)
  elseif f == start + 30 + len then log:close(); manager.machine:exit() end
end)
