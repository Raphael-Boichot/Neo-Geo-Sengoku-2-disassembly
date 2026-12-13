-- MAME autoboot script for coverage: starts the debugger trace (needs -debug),
-- then sets inputs and quits like mame_run.lua.
-- Environment: TRACEFILE=<file or fifo>, LAST, MODE=dip, DEBUG_CMDS; KEYS, DIPS, MEMCARD as in mame_inputs.lua
local dbg = manager.machine.debugger
if dbg then
  dbg:command("trace " .. os.getenv("TRACEFILE") .. ",maincpu,noloop")
  -- DEBUG_CMDS: extra debugger commands separated by "||", e.g. a breakpoint that changes registers
  for c in ((os.getenv("DEBUG_CMDS") or "") .. "||"):gmatch("(.-)||") do if c ~= "" then dbg:command(c) end end
  dbg:command("go")
  print("trace started")
else
  print("no debugger")
end
local last = tonumber(os.getenv("LAST") or "600")
local dsw = manager.machine.ioport.ports[":DSW"] and manager.machine.ioport.ports[":DSW"].fields["Setting Mode"]
local function field(name)
  for _, port in pairs(manager.machine.ioport.ports) do
    if port.fields[name] then return port.fields[name] end
  end
end
local here = (debug.getinfo(1, "S").source:match("^@(.*[/\\])") or "")
local inputs = dofile(here .. "mame_inputs.lua")
-- BOT=1: also play with tools/mame_bot_sengoku2.lua (walk right, attack, continues; states every 1,200 frames)
dofile(here .. "mame_tiles.lua")
if os.getenv("BOT") == "search" then dofile(here .. "mame_bot_search.lua")   -- REPLAY= a kept run
elseif os.getenv("BOT") == "varied" then dofile(here .. "mame_bot_varied.lua")
elseif os.getenv("BOT") == "viewer" then dofile(here .. "mame_viewer.lua")   -- forced: hidden object viewer
elseif os.getenv("BOT") == "aesmenu" then                -- AES level select codes, then the varied bot
  dofile(here .. "mame_aes_menu.lua")
  if os.getenv("AESBOT") then dofile(here .. "mame_bot_varied.lua") end
elseif os.getenv("BOT") then dofile(here .. "mame_bot_sengoku2.lua") end
emu.register_frame_done(function()
  local f = manager.machine.screens[":screen"]:frame_number()
  if os.getenv("MODE") == "dip" and f < 2 then dsw.user_value = 0 end
  inputs(f)
  if f >= last then manager.machine:exit() end
end)
