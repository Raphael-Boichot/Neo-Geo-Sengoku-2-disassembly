-- Short MAME run from a saved state (or from power-on), for prompts that a bot cannot answer on time.
-- Env: ST=<state name> (in -state_directory; omitted: start at power-on), NF=<frames to run after the
--      load, or after frame 400 at power-on>, TAPS="k:Input name,k:Input name" (4-frame taps, k counted
--      from the load), FORCE_AES=1 (writes 0 to BIOS_MVS_FLAG from frame 400), TAG (snapshots every
--      SNAP_EVERY=30 frames), TRACEFILE (starts the debugger trace, needs -debug: mame_coverage.sh SCRIPT=).
-- Prints $100090 (the game's frame routine), $1001F6, $10DD76 (card present), BIOS_PLAYER_MOD1, lives.
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local scr = manager.machine.screens[":screen"]
local dbg = manager.machine.debugger
if dbg and os.getenv("TRACEFILE") then
  dbg:command("trace " .. os.getenv("TRACEFILE") .. ",maincpu,noloop"); dbg:command("go")
end
local n, k0 = 0, nil
local taps = {}
for k, v in string.gmatch(os.getenv("TAPS") or "", "(%d+):([^,]+)") do taps[#taps + 1] = {tonumber(k), v} end
local function field(name) for _, p in pairs(manager.machine.ioport.ports) do if p.fields[name] then return p.fields[name] end end end
local pokes = {}   -- POKES="addr=value,..." (hex bytes) written every frame from frame 400 (forced, tag I)
for a, v in string.gmatch(os.getenv("POKES") or "", "(%x+)=(%x+)") do pokes[#pokes + 1] = {tonumber(a, 16), tonumber(v, 16)} end
local st, nf, every = os.getenv("ST"), tonumber(os.getenv("NF") or "1200"), tonumber(os.getenv("SNAP_EVERY") or "30")
emu.register_frame_done(function()
  n = n + 1
  if os.getenv("FORCE_AES") and n >= 400 then sp:write_u8(0x10FD82, 0) end
  if n >= 400 then for _, p in ipairs(pokes) do sp:write_u8(p[1], p[2]) end end
  if st and n == 10 then manager.machine:load(st); return end
  if not k0 then
    if (st and n >= 12) or (not st and n >= 400) then k0 = n else return end
  end
  local k = n - k0
  local on = {}
  for _, t in ipairs(taps) do on[t[2]] = on[t[2]] or (k >= t[1] and k < t[1] + 4) end
  for name, v in pairs(on) do local f = field(name); if f then f:set_value(v and 1 or 0) else print("no input " .. name) end end
  if k % every == 0 then
    print(k, string.format("%08X F6=%04X card=%02X MOD1=%02X lives=%02X", sp:read_u32(0x100090), sp:read_u16(0x1001F6),
      sp:read_u8(0x10DD76), sp:read_u8(0x10FDB6), sp:read_u8(0x1001AF)))
    if os.getenv("TAG") then scr:snapshot(string.format("%s_%04d.png", os.getenv("TAG"), k)) end
  end
  if k >= nf then manager.machine:exit() end
end)
