-- AES level select codes on MAME's AES driver with the Universe BIOS 4.0 (owner request, 2026-12-15; 1.3 also works).
-- Run: mame aes -bios unibios40 -cart sengoku2 -autoboot_script tools/mame_aes_uni.lua
-- No flag is forced: the AES driver is an AES, and its pads have Select buttons (ports :ctrlN:joy).
-- Steps: Universe BIOS first-run setup (A, then C = Europe, then B = console-AES if asked), title,
-- P2 Start then P1 Start (both players in), level select ($100090 = $030604), the four code steps of
-- docs/undocumented.md, cursor to line MENU (default 4 = VS MODE), A. Snapshots guide_*.png for docs/undocumented.md.
-- Env: MENU (0-4), STEPS (0-4), AFTER or LAST (frames after the choice, default 900), LEVELSEL (hex).
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local scr = manager.machine.screens[":screen"]
local P = manager.machine.ioport.ports
local function k(p, n)
  local port = (n == "Start" or n == "Select") and "START_SELECT" or "JOY"
  return P[":ctrl" .. p .. ":joy:" .. port].fields["P" .. p .. " " .. n]
end
local MENU = tonumber(os.getenv("MENU") or "4")
local STEPS = tonumber(os.getenv("STEPS") or "4")
local LAST = tonumber(os.getenv("AFTER") or os.getenv("LAST") or "900")
local LEVELSEL = tonumber(os.getenv("LEVELSEL") or "030604", 16)   -- DifficultyMenu_Run: elsewhere in a moved build
local all = {}
for p = 1, 2 do for _, n in ipairs({"Up", "Down", "Left", "Right", "A", "B", "C", "D", "Start", "Select"}) do all[#all + 1] = k(p, n) end end
local function hold(list) for _, x in ipairs(all) do x:set_value(0) end; for _, x in ipairs(list) do x:set_value(1) end end
local script, pos, left, t0, AF, n, p2in = nil, 1, 0, nil, nil, 0, false
local function build()
  local s = {}
  local slow = tonumber(os.getenv("SLOW") or "1")   -- SLOW=n: every step n times longer
  local function add(c, l, snap) s[#s + 1] = {c * slow, l, snap} end
  add(30, {}, "guide_6_level_select")
  if STEPS >= 1 then
    add(10, {k(1, "Start"), k(2, "Select"), k(2, "Up")})
    add(4, {k(1, "Start"), k(2, "Select"), k(2, "Up"), k(1, "Down")})
    add(12, {k(1, "Start"), k(2, "Select"), k(2, "Up")})
  end
  if STEPS >= 2 then add(6, {}); add(4, {k(2, "Up")}); add(30, {}, "guide_7_step2_vs_line") end
  if STEPS >= 3 then add(10, {k(1, "Start"), k(2, "Start")}); add(4, {k(1, "Start"), k(2, "Start"), k(1, "Up"), k(1, "Left")}); add(12, {k(1, "Start"), k(2, "Start")}) end
  if STEPS >= 4 then add(10, {k(1, "Select"), k(2, "Select")}); add(4, {k(1, "Select"), k(2, "Select"), k(2, "Down"), k(2, "Right")}); add(12, {k(1, "Select"), k(2, "Select")}); add(30, {}, "guide_8_step4_vs_lines") end
  for _ = 1, MENU do add(4, {k(1, "Down")}); add(16, {}) end
  add(10, {}, "guide_9_cursor"); add(4, {k(1, "A")}); add(20, {})
  return s
end
emu.register_frame_done(function()
  n = n + 1
  if not t0 then
    local l = {}
    if n >= 300 and n < 306 then l = {k(1, "A")} end
    if n >= 420 and n < 426 then l = {k(1, "C")} end
    if n >= 560 and n < 566 then l = {k(1, "B")} end
    if n > 900 and n % 120 < 4 then l = {k(2, "Start")}; p2in = true end   -- P2 first, then P1
    if p2in and n % 120 >= 60 and n % 120 < 64 then l = {k(1, "Start")} end
    hold(l)
    if n == 298 or n == 418 or n == 558 or (os.getenv("BOOTSNAP") and n < 900 and n % 30 == 0) then scr:snapshot(string.format("guide_boot_%04d.png", n)) end
    if n > 600 and n % 300 == 0 then scr:snapshot(string.format("guide_wait_%05d.png", n)) end
    if sp:read_u32(0x100090) == LEVELSEL then t0 = n; script = build(); left = script[1][1]; hold(script[1][2]); print("level select at " .. n) end
    if n > 12000 then print("no level select"); manager.machine:exit() end
    return
  end
  if pos <= #script then
    left = left - 1
    if left <= 0 then
      if script[pos][3] then scr:snapshot(script[pos][3] .. ".png") end
      pos = pos + 1
      if pos <= #script then left = script[pos][1]; hold(script[pos][2]) else hold({}); AF = n
        print(string.format("chose line %d: $10E1D2=%04X $100090=%08X", MENU, sp:read_u16(0x10E1D2), sp:read_u32(0x100090))) end
    end
    return
  end
  if (n - AF) % 120 == 60 then scr:snapshot(string.format("guide_10_after_%04d.png", n - AF)) end
  if n - AF > LAST then manager.machine:exit() end
end)
