-- Force a code path and confirm it ran, from a saved state (owner method, 2026-12-19: poke, do not grind). Needs -debug -debugger none.
-- SAVE=1: play the area select route to frame SAVEAT and save state "pre" (P2=1: two players). Else: load "pre",
-- apply debugger commands FORCE ("||"-separated), log breakpoints WATCH (hex list), slash bot, invincible.
local scr = manager.machine.screens[":screen"]
dofile((debug.getinfo(1, "S").source:match("^@(.*[/\\])") or "") .. "mame_tiles.lua")   -- TILELOG
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local dbg = manager.machine.debugger
local fields = {}
for _, port in pairs(manager.machine.ioport.ports) do for name, f in pairs(port.fields) do fields[name] = f end end
local OUT = os.getenv("OUT") or "."
local LAST = tonumber(os.getenv("LAST") or "3000")
local SAVE = os.getenv("SAVE")
local SAVEAT = tonumber(os.getenv("SAVEAT") or "25150")
local sched = {[1900]={"Coin 1"},[2560]={"1 Player Start"},[5450]={"P1 A"}}
if os.getenv("P2") then sched[1950] = {"Coin 1"}; sched[2600] = {"2 Players Start"} end   -- P2=1: second player joins
local UPS = tonumber(os.getenv("UPS") or "3")
for i = 1, UPS do sched[5330 + 30 * i - 60 + 30] = {"P1 Up"} end
local SAVEON = os.getenv("SAVEON")
local saved_at = nil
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
    if os.getenv("SNAPS") then for f in os.getenv("SNAPS"):gmatch("%d+") do if tonumber(f) == n then scr:snapshot(string.format("snap_%05d.png", n)) end end end
    if os.getenv("SCRIPTPTR") and n == tonumber(os.getenv("SCRIPTAT") or "6500") then sp:write_u32(0x100B44, tonumber(os.getenv("SCRIPTPTR"), 16)) end
    if os.getenv("WAVEPOKE") and n >= tonumber(os.getenv("SCRIPTAT") or "6500") and n < tonumber(os.getenv("SCRIPTAT") or "6500") + 600 then sp:write_u16(0x100B4A, tonumber(os.getenv("WAVEPOKE"))) end
    if n > 6000 then sp:write_u8(0x102CF3, 6)
      if (n // 90) % 8 < 6 then fields["P1 Right"]:set_value(1) elseif (n // 90) % 8 == 6 then fields["P1 Left"]:set_value(1) end
      if n % 10 < 3 then fields["P1 A"]:set_value(1) end
      if n % 150 < 4 then fields["P1 B"]:set_value(1) end
    end
    if n == 10 and SAVEON then dbg:command("bpset " .. SAVEON .. ",1,{printf \"SAVEON\";g}"); dbg:command("go") end
    if SAVEON and not saved_at then
      local cl = dbg.consolelog
      for i = nlog + 1, #cl do if cl[i]:match("^SAVEON") then saved_at = n end end
      nlog = #cl
      if saved_at then manager.machine:save(os.getenv("STNAME") or "pre"); print("saved at " .. n) end
    end
    if (not SAVEON) and n == SAVEAT then manager.machine:save(os.getenv("STNAME") or "pre") end
    if (saved_at and n == saved_at + 5) or ((not SAVEON) and n == SAVEAT + 5) or n >= LAST then manager.machine:exit() end
    return
  end
  if n == 2 then manager.machine:load(os.getenv("STNAME") or "pre") return end
  if n == 4 and not started then
    started = true
    for c in (os.getenv("FORCE") or ""):gmatch("[^|]+") do dbg:command(c) end
    for a in (os.getenv("WATCH") or ""):gmatch("%x+") do dbg:command("bpset " .. a .. ",1,{printf \"BP " .. a .. "\";g}") end
    dbg:command("go")
  end
  if n < 4 then return end
  if os.getenv("SNAPS") then for f in os.getenv("SNAPS"):gmatch("%d+") do if tonumber(f) == n then scr:snapshot(string.format("snap_%05d.png", n)) end end end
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
    if a and os.getenv("RESAVE") and tonumber(a, 16) == tonumber(os.getenv("RESAVE"):match("^(%x+)"), 16) and not resaved then resaved = true; manager.machine:save(os.getenv("RESAVE"):match(":(%w+)$")) end
  end
  if n >= LAST then
    local f = io.open(OUT .. "/seen.txt", "w")
    for a, fr in pairs(seen) do f:write(a, " ", fr, "\n") end
    f:close(); manager.machine:exit()
  end
end)
