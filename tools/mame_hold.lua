-- HOLD_CODE=hex: as soon as an object with that character code (+$72) is in the task list, release
-- every player input for HOLD_FRAMES frames (default 18000, 5 minutes) so the enemy runs all its
-- attacks, with a snapshot every HOLD_SNAP frames (default 600), then stop MAME. Loaded after the bot,
-- so its zero inputs win. Use with POKES to hold the health (forced run, I). HOLD_POKES="addr=val,..."
-- (hex bytes) are written every frame of the hold only (e.g. 1001A3=07: the hardest DIFFICULTY).
local code = tonumber(os.getenv("HOLD_CODE") or "", 16)
local hold_at = tonumber(os.getenv("HOLD_AT") or "0")
local notsub = tonumber(os.getenv("HOLD_NOTSUB") or "-1", 16)  -- HOLD_NOTSUB=hex: skip objects of that sub-action (an effect sharing the code)      -- HOLD_AT=frame: start no earlier than this
local flee = os.getenv("HOLD_FLEE")                        -- HOLD_FLEE=1: in every 15 s the players
                                                           -- walk to the enemy for 2.5 s, then run away
                                                           -- for 4 s (owner: its running animation
                                                           -- needs distance)
local ram_a, ram_v = (os.getenv("HOLD_RAM") or ""):match("(%x+)=(%x+)")  -- HOLD_RAM=addr=word: start when
ram_a, ram_v = ram_a and tonumber(ram_a, 16), ram_v and tonumber(ram_v, 16)  -- that word holds the value
-- HOLD_SAVE=name: save a state at the start of the hold (state directory of the run), then go on.
-- HOLD_PLAY=1: do not release the inputs (the bot keeps playing); with HOLD_LOCK="off=val,..." (hex)
-- the enemy's block bytes are held (e.g. 87=08: the dragon's health, C from a dump of its block).
local save_as, play = os.getenv("HOLD_SAVE"), os.getenv("HOLD_PLAY")
local lock = {}
for o, v in string.gmatch(os.getenv("HOLD_LOCK") or "", "(%x+)=(%x+)") do lock[#lock + 1] = {tonumber(o, 16), tonumber(v, 16)} end
if not code and not ram_a then return end
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local scr = manager.machine.screens[":screen"]
local frames = tonumber(os.getenv("HOLD_FRAMES") or "18000")
local every = tonumber(os.getenv("HOLD_SNAP") or "600")
local fields = {}
for _, tag in ipairs({":edge:joy:JOY1", ":edge:joy:JOY2", ":edge:joy:START"}) do
  local p = manager.machine.ioport.ports[tag]
  if p then for _, f in pairs(p.fields) do fields[#fields + 1] = f end end
end
local t0
local hp = {}
for a, v in string.gmatch(os.getenv("HOLD_POKES") or "", "(%x+)=(%x+)") do hp[#hp + 1] = {tonumber(a, 16), tonumber(v, 16)} end
HOLD_CB = emu.register_frame_done(function()
  local f = scr:frame_number()
  if not t0 then
    if f < hold_at then return end
    if ram_a then
      if sp:read_u16(ram_a) == ram_v then t0 = f; code = code or 0; print(string.format("hold: $%06X = %04X at frame %d", ram_a, ram_v, f)) end
      return
    end
    local a = sp:read_u16(0x102E6C + 4)
    for _ = 1, 200 do
      if a == 0 or a == 0x2E6C or a == 0xFFFF then break end
      if sp:read_u16(0x100000 + a + 0x72) == code and sp:read_u16(0x100000 + a + 0x74) ~= notsub then t0 = f; ENEMY = 0x100000 + a; print(string.format("hold: code %02X at frame %d", code, f)); break end
      a = sp:read_u16(0x100000 + a + 4)
    end
    return
  end
  if save_as and f == t0 + 1 then manager.machine:save(save_as); print("hold: saved " .. save_as) end
  if ENEMY then for _, w in ipairs(lock) do sp:write_u8(ENEMY + w[1], w[2]) end end
  if not play then for _, x in ipairs(fields) do x:set_value(0) end end
  local ph = (f - t0) % 900
  if flee and not play and (ph < 150 or (ph >= 600 and ph < 840)) then   -- walk to it for 2.5 s, run away for 4 s
    local ex = sp:read_u16(ENEMY + 0x50)
    for p = 1, 2 do
      local px = sp:read_u16(0x102C6C + 0x100 * (p - 1) + 0x50)
      local away = ph >= 600
      local dir = ((px < ex) == away) and "Left" or "Right"
      local fl = manager.machine.ioport.ports[":edge:joy:JOY" .. p].fields["P" .. p .. " " .. dir]
      if fl then fl:set_value(1) end
    end
  end
  for _, w in ipairs(hp) do sp:write_u8(w[1], w[2]) end
  if (f - t0) % every == 0 then scr:snapshot(string.format("hold_%02X_%06d.png", code, f - t0)) end
  if f - t0 >= frames then print("hold done"); manager.machine:exit() end
end)
