-- Universe BIOS 4.0 Patch Memory driven from a saved state, with a snapshot after each step
-- (docs/undocumented.md). Run on the neogeo driver with -bios unibios40 and -state_directory holding
-- STATE.sta. Env: STATE (name), ADDR (6 hex digits, default 10E1D1), VAL (2 hex digits, default 03),
-- LAST (frames after the patch, default 9000), EVERY (snapshot period, default 300), SNAPALL (snapshot every step).
-- Then KEYS (format of mame_inputs.lua, frames counted from the end of the patch) plays inputs, SNAPS="20:name,..." takes
-- pictures at those frames instead of every EVERY frames, and READ="10E236,..." prints these words with each picture.
local here = debug.getinfo(1, "S").source:match("@(.*/)") or "tools/"
local inputs = os.getenv("KEYS") and dofile(here .. "mame_inputs.lua")
local SNAPS
for f, n in string.gmatch(os.getenv("SNAPS") or "", "(%d+):([^,]+)") do SNAPS = SNAPS or {}; SNAPS[tonumber(f)] = n end
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local scr = manager.machine.screens[":screen"]
local function field(name)
  for _, port in pairs(manager.machine.ioport.ports) do if port.fields[name] then return port.fields[name] end end
end
local K = {Start = "1 Player Start", A = "P1 A", B = "P1 B", C = "P1 C",
           Up = "P1 Up", Down = "P1 Down", Left = "P1 Left", Right = "P1 Right"}
local F = {}
for k, v in pairs(K) do F[k] = field(v) end
local addr = os.getenv("ADDR") or "10E1D1"
local val = os.getenv("VAL") or "03"
local LAST = tonumber(os.getenv("LAST") or "9000")
local EVERY = tonumber(os.getenv("EVERY") or "300")
-- step list: {keys, snapshot name}; each step is 4 frames pressed, 26 released
local S = {}
local function add(k, snap) S[#S + 1] = {k, snap} end
add({"Start", "A", "B", "C"}, "1_in_game_menu")
add({"Down"}); add({"Down"}, "2_patch_memory_selected"); add({"A"}); add({}, "3_patch_memory_screen")
-- WR: two digits; the cursor starts on the high digit (A adds 1), Right moves to the low one (seen in MAME)
local hi, lo = tonumber(val:sub(1, 1), 16), tonumber(val:sub(2, 2), 16)
for _ = 1, hi do add({"A"}) end
add({"Right"}); for _ = 1, lo do add({"A"}) end
add({}, "4_wr_" .. val)
add({"Right"})
for i = 1, 6 do
  local d = tonumber(addr:sub(i, i), 16)
  for _ = 1, d do add({"A"}) end
  if i < 6 then add({"Right"}) end
end
add({}, "5_memory_" .. addr)
add({"Right"}); add({"Right"}); add({}, "6_patched")
add({"C"}); add({"C"}); add({}, "7_back_in_game")
local n, t0, pos = 0, 60, 1
emu.register_frame_done(function()
  n = n + 1
  if n == 2 then manager.machine:load(os.getenv("STATE") or "area04_seg0569") end
  for _, f in pairs(F) do f:set_value(0) end
  if n < t0 then return end
  local i, ph = (n - t0) // 30 + 1, (n - t0) % 30
  if i <= #S then
    if ph < 4 then for _, k in ipairs(S[i][1]) do F[k]:set_value(1) end end
    if ph == 20 and S[i][2] then scr:snapshot("step_" .. S[i][2] .. ".png") end
    if ph == 20 and os.getenv("SNAPALL") then scr:snapshot(string.format("dbg_%02d.png", i)) end
    return
  end
  local m = n - t0 - #S * 30
  if inputs then inputs(m) end
  if SNAPS then
    if SNAPS[m] then
      scr:snapshot("after_" .. SNAPS[m] .. ".png")
      local t = {}
      for a in string.gmatch(os.getenv("READ") or "", "%x+") do t[#t + 1] = string.format("%s=%04X", a, sp:read_u16(tonumber(a, 16))) end
      print(SNAPS[m], table.concat(t, " "))
    end
  elseif m % EVERY == 0 then scr:snapshot(string.format("after_%05d.png", m)) end
  if m > LAST then manager.machine:exit() end
end)
