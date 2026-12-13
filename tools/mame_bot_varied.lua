-- Sengoku 2 play bot with varied moves (owner's advice, 2026-12-13): go right overall, sometimes face
-- left and slash, jump and slash, hold A+B+C a while then release (energy shot / special power),
-- D changes persona. Moves are drawn from a seeded generator (SEED, default 1) so a run replays.
-- Long idle moves (300-700 frames) let the "killing" animation trigger when the player is too slow
-- (owner). Coin + START for continues (NOCONT=1: one credit at the start, no continue). P2=1: player 2 joins and plays its
-- own moves (a second generator, SEED + 1000).
-- Saves a MAME state and a snapshot every 1,200 frames (TAG_frame.png), runs to LAST (default 30000).
local function field(name)
  for _, port in pairs(manager.machine.ioport.ports) do
    if port.fields[name] then return port.fields[name] end
  end
end
local P = {}
for _, n in ipairs({"Right", "Left", "Up", "Down", "A", "B", "C", "D"}) do
  P[n] = field("P1 " .. n)
  P["2" .. n] = field("P2 " .. n)
end
local coin, start, start2 = field("Coin 1"), field("1 Player Start"), field("2 Players Start")
local last = tonumber(os.getenv("LAST") or "30000")
local first = tonumber(os.getenv("FIRST") or "1500")
local seed = tonumber(os.getenv("SEED") or "1")
local function make_rng(sd)                -- 31-bit LCG, deterministic per seed
  local st = sd
  return function()
    st = (st * 1103515245 + 12345) % 2147483648
    return st / 2147483648
  end
end
local moves = {
  {"walk",        40, 120, function(i) return {Right = 1} end},
  {"walk_slash",  40, 120, function(i) return {Right = (i % 20 < 12) and 1 or 0, A = (i % 4 < 2) and 1 or 0} end},
  {"back_slash",  20,  50, function(i) return {Left = (i < 3) and 1 or 0, A = (i % 4 < 2) and 1 or 0} end},
  {"jump_slash",  20,  40, function(i) return {Right = 1, B = (i < 4) and 1 or 0, A = (i >= 8 and i % 4 < 2) and 1 or 0} end},
  {"charge",      70, 140, function(i, n) local h = (i < n - 10) and 1 or 0; return {A = h, B = h, C = h} end},
  {"morph",       10,  20, function(i) return {D = (i < 3) and 1 or 0} end},
  {"up_down",     30,  60, function(i) return {Right = 1, Up = (i % 30 < 15) and 1 or 0, Down = (i % 30 >= 15) and 1 or 0, A = (i % 6 < 3) and 1 or 0} end},
  {"crouch_slash",20,  40, function(i) return {Down = 1, A = (i % 4 < 2) and 1 or 0} end},
  {"wait",        20,  60, function(i) return {} end},
  {"idle_long",  300, 700, function(i) return {} end},
}
local weights = {30, 25, 10, 10, 6, 4, 6, 4, 5, 1}
local wsum = 0
for _, w in ipairs(weights) do wsum = wsum + w end
local function make_player(prefix, sd)
  local pl = {prefix = prefix, rnd = make_rng(sd), left = 0, len = 0, idx = 0, cur = nil, counts = {}}
  function pl.step()
    if pl.left <= 0 then
      local r, k = pl.rnd() * wsum, 1
      while r > weights[k] do r = r - weights[k]; k = k + 1 end
      pl.cur = moves[k]
      pl.len = math.floor(pl.cur[2] + pl.rnd() * (pl.cur[3] - pl.cur[2]))
      pl.left, pl.idx = pl.len, 0
      pl.counts[pl.cur[1]] = (pl.counts[pl.cur[1]] or 0) + 1
    end
    local keys = pl.cur[4](pl.idx, pl.len)
    for _, n in ipairs({"Right", "Left", "Up", "Down", "A", "B", "C", "D"}) do
      local fl = P[pl.prefix .. n]
      if fl then fl:set_value(keys[n] or 0) end
    end
    pl.idx, pl.left = pl.idx + 1, pl.left - 1
  end
  return pl
end
local players = {make_player("", seed)}
if os.getenv("P2") then players[2] = make_player("2", seed + 1000) end
local counts = players[1].counts
local log = io.open(os.getenv("BOTLOG") or "bot.log", "w")
local keylog = os.getenv("KEYLOG") and io.open(os.getenv("KEYLOG"), "w")   -- the move of P1 each frame
emu.register_frame_done(function()
  local scr = manager.machine.screens[":screen"]
  local f = scr:frame_number()
  if BOT_HOLD then return end              -- set by mame_aes_menu.lua until its menu choice is made
  if f > first then
    for _, pl in ipairs(players) do pl.step() end
    if keylog then keylog:write(string.format("%d %s\n", f, players[1].cur[1])) end
    local cont = os.getenv("NOCONT") == nil or f < first + 300   -- NOCONT: one credit at the start only
    coin:set_value((cont and f % 300 >= 10 and f % 300 < 14) and 1 or 0)
    start:set_value((cont and f % 60 < 3) and 1 or 0)
    if start2 then start2:set_value((os.getenv("P2") and cont and f % 60 >= 30 and f % 60 < 33) and 1 or 0) end
  end
  local every = tonumber(os.getenv("SNAP_EVERY") or "1200")
  if f % every == 0 and f >= every then
    manager.machine:save(string.format("s%05d", f))
    scr:snapshot(string.format("%s_%05d.png", os.getenv("TAG") or "bot", f))
    local s = {}
    for k, v in pairs(counts) do s[#s + 1] = k .. "=" .. v end
    log:write(string.format("frame %d moves %s\n", f, table.concat(s, " "))); log:flush()
  end
  if f >= last then log:close(); manager.machine:exit() end
end)
