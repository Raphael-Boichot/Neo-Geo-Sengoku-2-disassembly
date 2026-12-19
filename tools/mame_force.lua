-- Force a code path and confirm it ran, from a saved state (owner method, 2026-12-19: poke, do not grind).
-- SAVE=1: plays the area 4 area-select route to frame SAVEAT and saves state "pre". Else: loads "pre",
-- applies the debugger commands FORCE ("||"-separated), logs the breakpoints WATCH (hex list); slash bot, invincible.
local scr = manager.machine.screens[":screen"]
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local dbg = manager.machine.debugger
local fields = {}
for _, port in pairs(manager.machine.ioport.ports) do for name, f in pairs(port.fields) do fields[name] = f end end
local OUT = os.getenv("OUT") or "."
local LAST = tonumber(os.getenv("LAST") or "3000")
local SAVE = os.getenv("SAVE")
local SAVEAT = tonumber(os.getenv("SAVEAT") or "25150")
local sched = {[1900]={"Coin 1"},[2560]={"1 Player Start"},[5360]={"P1 Up"},[5390]={"P1 Up"},[5420]={"P1 Up"},[5450]={"P1 A"}}
local held, until_, n = {}, 0, 0
local started = false
local seen, nlog = {}, 0
local BOT = os.getenv("BOT") or "slash"
emu.register_frame_done(function()
  n = n + 1
  for _, f in pairs(fields) do if f.type_class ~= "dipswitch" and f.type_class ~= "config" then f:set_value(0) end end
  if SAVE then
    if sched[n] then held = {}; for _, k in ipairs(sched[n]) do held[#held+1] = fields[k] end; until_ = n + 4 end
    if n < until_ then for _, f in ipairs(held) do f:set_value(1) end end
    if n == 2470 then sp:write_u8(0x100001, 0x10) end
    if n > 6000 then sp:write_u8(0x102CF3, 6)
      if (n // 90) % 8 < 6 then fields["P1 Right"]:set_value(1) elseif (n // 90) % 8 == 6 then fields["P1 Left"]:set_value(1) end
      if n % 10 < 3 then fields["P1 A"]:set_value(1) end
      if n % 150 < 4 then fields["P1 B"]:set_value(1) end
    end
    if n == SAVEAT then manager.machine:save("pre") end
    if n == SAVEAT + 5 then manager.machine:exit() end
    return
  end
  if n == 2 then manager.machine:load("pre") return end
  if n == 4 and not started then
    started = true
    for c in (os.getenv("FORCE") or ""):gmatch("[^|]+") do dbg:command(c) end
    for a in (os.getenv("WATCH") or ""):gmatch("%x+") do dbg:command("bpset " .. a .. ",1,{printf \"BP " .. a .. "\";g}") end
    dbg:command("go")
  end
  if n < 4 then return end
  sp:write_u8(0x102CF3, 6)
  if BOT == "slash" then
    if (n // 90) % 8 < 6 then fields["P1 Right"]:set_value(1) elseif (n // 90) % 8 == 6 then fields["P1 Left"]:set_value(1) end
    if n % 10 < 3 then fields["P1 A"]:set_value(1) end
  elseif BOT == "idle" then
    if (n // 60) % 2 == 0 then fields["P1 Left"]:set_value(1) end
  end
  local cl = dbg.consolelog
  while nlog < #cl do
    nlog = nlog + 1
    local a = cl[nlog]:match("^BP (%x+)")
    if a and not seen[a] then seen[a] = n; scr:snapshot(string.format("bp_%s_%05d.png", a, n)) end
  end
  if n >= LAST then
    local f = io.open(OUT .. "/seen.txt", "w")
    for a, fr in pairs(seen) do f:write(a, " ", fr, "\n") end
    f:close(); manager.machine:exit()
  end
end)
