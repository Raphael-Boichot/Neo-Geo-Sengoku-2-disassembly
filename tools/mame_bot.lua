-- Simple bot for any game for mame_run.lua / mame_trace.lua (BOT=1), seeded and reproducible.
-- Environment: SEED (default 1), P2=1 (second player too), COIN_AT (700), START_AT (900): check both on a snapshot first.
-- Coins and Start again every 600 frames (continues). Moves: 40-frame plans among walk in each direction,
-- one button (A, B or C), two buttons together, or nothing.
local seed = tonumber(os.getenv("SEED") or "1")
local two = os.getenv("P2") == "1"
local coin_at, start_at = tonumber(os.getenv("COIN_AT") or "700"), tonumber(os.getenv("START_AT") or "900")
local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return (seed // 65536) % n end
local fields = {}
for _, port in pairs(manager.machine.ioport.ports) do
  for name, f in pairs(port.fields) do fields[name] = f end
end
local function set(name, v) if fields[name] then fields[name]:set_value(v and 1 or 0) end end
local dirs, buttons = {"Right", "Right", "Left", "Up", "Down"}, {"A", "B", "C"}
local plan = {{}, {}}
BOT_SUB = emu.register_frame_done(function()
  local f = manager.machine.screens[":screen"]:frame_number()
  if f < coin_at then return end
  local c = (f - coin_at) % 600
  set("Coin 1", c < 5 or (c >= 20 and c < 25))
  set("Coin 2", two and c >= 40 and c < 45)
  local s = (f - start_at) % 600
  set("1 Player Start", f >= start_at and s < 5)
  set("2 Players Start", two and f >= start_at and s >= 40 and s < 45)
  if f < start_at + 60 then return end
  for p = 1, two and 2 or 1 do
    local pre = "P" .. p .. " "
    if f % 40 == 0 then plan[p] = {dir = dirs[rnd(#dirs + 1) + 1], b = buttons[rnd(4) + 1], b2 = rnd(4) == 0 and buttons[rnd(3) + 1]} end
    for _, d in ipairs({"Right", "Left", "Up", "Down"}) do set(pre .. d, plan[p].dir == d) end
    for _, b in ipairs(buttons) do set(pre .. b, (plan[p].b == b or plan[p].b2 == b) and f % 16 < 6) end
  end
end)
