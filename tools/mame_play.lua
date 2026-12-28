-- MAME autoboot script for fast runs without the debugger trace: inputs (mame_inputs.lua), a bot
-- (BOT=1: mame_bot_sengoku2.lua, BOT=varied: mame_bot_varied.lua) and the sprite tile log
-- (TILELOG, mame_tiles.lua). Ends at LAST (default 600).
local here = (debug.getinfo(1, "S").source:match("^@(.*[/\\])") or "")
local inputs = dofile(here .. "mame_inputs.lua")
dofile(here .. "mame_tiles.lua")
_G.ROMREADS_TAP_ONLY = true   -- _G: MAME gives this script its own globals, which the files it loads do not see
dofile(here .. "mame_romreads.lua")   -- ROMREADS: data reads of the P ROM with their reader
dofile(here .. "mame_bglog.lua")      -- BGLOG: background picture loads
dofile(here .. "mame_actwatch.lua")   -- ACTWATCH: writes of a character code to +$72
dofile(here .. "mame_wwatch.lua")     -- WWATCH: writes to given RAM addresses with their pc
if os.getenv("BOT") == "search" then dofile(here .. "mame_bot_search.lua")   -- segment search from states
elseif os.getenv("BOT") == "varied" then dofile(here .. "mame_bot_varied.lua")
elseif os.getenv("BOT") == "viewer" then dofile(here .. "mame_viewer.lua")   -- forced: hidden object viewer
elseif os.getenv("BOT") == "aesmenu" then                -- AES level select codes, then the varied bot
  dofile(here .. "mame_aes_menu.lua")
  if os.getenv("AESBOT") then dofile(here .. "mame_bot_varied.lua") end
elseif os.getenv("BOT") then dofile(here .. "mame_bot_sengoku2.lua") end
dofile(here .. "mame_hold.lua")          -- HOLD_CODE: release the inputs once a given enemy is there
local last = tonumber(os.getenv("LAST") or "600")
-- FRAMELOG=file: every change of the frame routine pointer $100090 (frame, old, new, area), with a snapshot
local framelog = os.getenv("FRAMELOG") and io.open(os.getenv("FRAMELOG"), "w")
local fr_prev = nil
emu.register_frame_done(function()
  local f = manager.machine.screens[":screen"]:frame_number()
  inputs(f)
  local se = tonumber(os.getenv("SNAPS_EVERY") or "0")   -- snapshots without a bot (attract runs)
  if se > 0 and f % se == 0 then
    manager.machine.screens[":screen"]:snapshot(string.format("%s_%06d.png", os.getenv("TAG") or "play", f))
  end
  if framelog then
    local sp = manager.machine.devices[":maincpu"].spaces["program"]
    local v = sp:read_u32(0x100090)
    if v ~= fr_prev then
      framelog:write(string.format("%d %06X %06X %d\n", f, fr_prev or 0, v, sp:read_u16(0x1001F6))); framelog:flush()
      manager.machine.screens[":screen"]:snapshot(string.format("fr_%06d_%06X.png", f, v))
      fr_prev = v
    end
  end
  if f >= last then manager.machine:exit() end
end)
