-- Scheduled key presses with snapshots, from boot (docs/undocumented.md, area select guide).
-- Env: SCHED "frame:key+key,frame:key" (each press held HOLD frames, default 4; key = MAME field name,
-- e.g. "P1 A", "1 Player Start", "Coin 1"), SNAPS "frame=name,..." (snapshot NAME.png),
-- EVERY (also a snapshot every EVERY frames, default off), LAST (exit frame), POKE "frame:addr=val" (byte write),
-- WATCH (hex address: printed with each snapshot).
local scr = manager.machine.screens[":screen"]
if os.getenv("EXTRA") then dofile(os.getenv("EXTRA")) end
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local fields = {}
for _, port in pairs(manager.machine.ioport.ports) do for name, f in pairs(port.fields) do fields[name] = f end end
local HOLD = tonumber(os.getenv("HOLD") or "4")
local press = {}
for item in (os.getenv("SCHED") or ""):gmatch("[^,]+") do
  local f, keys = item:match("^(%d+):(.+)$")
  local l = {}
  for k in keys:gmatch("[^+]+") do assert(fields[k], "no field " .. k); l[#l + 1] = fields[k] end
  press[tonumber(f)] = l
end
local snaps = {}
for item in (os.getenv("SNAPS") or ""):gmatch("[^,]+") do
  local f, name = item:match("^(%d+)=(.+)$"); snaps[tonumber(f)] = name
end
local pokes = {}
for item in (os.getenv("POKE") or ""):gmatch("[^,]+") do
  local f, a, v = item:match("^(%d+):(%x+)=(%x+)$"); pokes[tonumber(f)] = {tonumber(a, 16), tonumber(v, 16)}
end
local EVERY = tonumber(os.getenv("EVERY") or "0")
local LAST = tonumber(os.getenv("LAST") or "3000")
local WATCH = os.getenv("WATCH") and tonumber(os.getenv("WATCH"), 16)
local held, until_ = {}, 0
local n = 0
emu.register_frame_done(function()
  n = n + 1
  if press[n] then held = press[n]; until_ = n + HOLD end
  for _, f in pairs(fields) do if f.type_class ~= "dipswitch" and f.type_class ~= "config" then f:set_value(0) end end
  if n < until_ then for _, f in ipairs(held) do f:set_value(1) end end
  if pokes[n] then sp:write_u8(pokes[n][1], pokes[n][2]) end
  local name = snaps[n] or (EVERY > 0 and n % EVERY == 0 and string.format("f%05d", n))
  if name then
    scr:snapshot(name .. ".png")
    if WATCH then print(string.format("%d %s %02X", n, name, sp:read_u8(WATCH))) end
  end
  if n >= LAST then manager.machine:exit() end
end)
