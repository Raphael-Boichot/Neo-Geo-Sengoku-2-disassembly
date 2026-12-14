-- Sengoku 2 search bot (BOT=search): plays in segments from saved states and keeps the best try.
-- The game has no RNG (owner, 2026-12-13): the same inputs from the same state give the same game,
-- so the kept inputs, written to REPLAY_OUT (one hex key mask per frame from frame FIRST), replay
-- the whole run from power-on with BOT=replay (bits 0-7 P1 Right Left Up Down A B C D, 8 coin, 9 start).
--
-- Each segment (SEG frames, default 180): save a state, try TRIES input plans (default 6), score
-- each at its end, load the best end state and go on. The plans follow the owner's advice: calm,
-- walk right about 2 s, turn left and slash about once a second, sometimes a charged shot (A+B+C
-- held about 1 s then released), jump and slash, a persona change (D) now and then.
-- Score of a try (RAM, read in MAME on this ROM):
--   $1001F6 area counter, $102CBC player 1 X in the level, $1001B2 score (BCD long),
--   $102D2C P1 power level (inferred: a bonus so that tries that pick up orbs win),
--   $102CF3 / $102DF3 P1 / P2 health (6, minus 2 per hit),
--   $1001AF / $1001B1 P1 / P2 lives: a lost life costs more than any progress inside a segment.
-- Coin + START are pressed when no life is left (continue). Two players by default (P1ONLY=1: one):
-- player 2 has its own plans (SEED + 1000) and walks up and down too; coins and P2 START are
-- pressed regularly so that P2 joins and continues. A state areaNN_segNNNN is kept at every area,
-- and ckpt_segNNNN every CKPT_EVERY segments (20); START_STATE=name goes on from one of them.
local function field(name)
  for _, port in pairs(manager.machine.ioport.ports) do
    if port.fields[name] then return port.fields[name] end
  end
end
local NAMES = {"Right", "Left", "Up", "Down", "A", "B", "C", "D"}
local F = {}
local F2 = {}
for i, n in ipairs(NAMES) do F[i] = field("P1 " .. n); F2[i] = field("P2 " .. n) end
local coin, start, start2 = field("Coin 1"), field("1 Player Start"), field("2 Players Start")
local two = os.getenv("P1ONLY") == nil       -- two players by default (owner: unlocks more code)
local nocont = os.getenv("NOCONT") ~= nil    -- one credit per player, no continue; a lost life
local life_w = nocont and 300000 or 20000    -- then weighs more than a third of an area
local max_tries = tonumber(os.getenv("MAX_TRIES") or "40")
local base_lives, best_lives = 0, 0
-- NOCONT backtracking: a base state per segment for the last HIST segments (hist_N states)
HIST = tonumber(os.getenv("HIST") or "8")
local back_depth = tonumber(os.getenv("BACK_DEPTH") or "3")
local max_backs = tonumber(os.getenv("MAX_BACKS") or "4")
local backs, pending, hist_floor, base_name = {}, {}, 1, "hist_0"
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local scr = manager.machine.screens[":screen"]

-- Waiting scenes (owner: never shorten them, they run code too). The game's own code reads the
-- player input bytes ($1001D4-$1001DB P1, $1001DF-$1001E6 P2) only when it expects an input; the
-- input handler at $0016F0-$0017FF reads them every frame; $1001EA-$1001EF (status, P1|P2 merged)
-- count for both players. When no other code read a player's
-- bytes in the last frame, that player's keys are released.
local cpu = manager.machine.devices[":maincpu"]
local wants, wants_now = {false, false}, {false, false}
local function input_tap(pl)
  return function(off, data, mask)
    local pc = cpu.state["CURPC"].value
    if pc < 0x0016F0 or pc > 0x0017FF then
      if pl == 3 then wants_now[1], wants_now[2] = true, true else wants_now[pl] = true end
    end
  end
end
SEARCH_TAP1 = sp:install_read_tap(0x1001D4, 0x1001DB, "bot_p1", input_tap(1))   -- globals: a tap
SEARCH_TAP2 = sp:install_read_tap(0x1001DE, 0x1001E7, "bot_p2", input_tap(2))   -- object is kept
SEARCH_TAP3 = sp:install_read_tap(0x1001EA, 0x1001EF, "bot_both", input_tap(3))  -- status, P1|P2
local first = tonumber(os.getenv("FIRST") or "1500")
local seg = tonumber(os.getenv("SEG") or "180")
local tries = tonumber(os.getenv("TRIES") or "6")
local nseg = tonumber(os.getenv("SEGMENTS") or "300")
local seed = tonumber(os.getenv("SEED") or "1")
local log = io.open(os.getenv("BOTLOG") or "bot.log", "w")
local out = io.open(os.getenv("REPLAY_OUT") or "replay.txt", "w")

local st = seed
local function rnd()
  st = (st * 1103515245 + 12345) % 2147483648
  return st / 2147483648
end
local st2 = seed + 1000
local function rnd2()
  st2 = (st2 * 1103515245 + 12345) % 2147483648
  return st2 / 2147483648
end
local function ri(a, b) return a + math.floor(rnd() * (b - a + 1)) end

-- bit masks in NAMES order
local R, L, U, D, A, B, C, DD = 1, 2, 4, 8, 16, 32, 64, 128
IDLE = tonumber(os.getenv("IDLE") or "")   -- share of plans that start with an idle stand at an edge

-- player 2: its own sequence, walks up and down the field too (owner)
function plan2()
  local p = {}
  local function add(n, fn) for i = 0, n - 1 do if #p < seg then p[#p + 1] = fn(i) end end end
  while #p < seg do
    RNDX = rnd2
    if IDLE and RNDX() < IDLE then          -- IDLE=p (owner): go to the top or bottom edge, then stand still
      local v = (RNDX() < 0.5) and U or D        -- (idle stance; enemies pass in front of / behind the player)
      if RNDX() < 0.3 then add(1, function() return DD end); add(30, function() return 0 end) end
      add(90, function() return v end)
      add(300, function() return 0 end)
    end
    local r = rnd2()
    if r < 0.30 then
      local v = (rnd2() < 0.5) and U or D
      add(math.floor(40 + rnd2() * 60), function(i) return R | ((i % 40 < 15) and v or 0) | ((i % 50 < 4) and A or 0) end)
    elseif r < 0.50 then
      add(4, function() return L end)
      add(100, function(i) return ((i % 50 < 4) and A or 0) | ((i % 50 >= 20 and i % 50 < 30) and U or 0) end)
      add(3, function() return R end)
    elseif r < 0.65 then
      add(30, function(i) return R | ((i < 4) and B or 0) | ((i >= 8 and i < 12) and A or 0) end)
    elseif r < 0.75 then
      add(70, function(i) return (i < 60) and (A | B | C) or 0 end)
    elseif r < 0.85 then
      local v = (rnd2() < 0.5) and U or D
      add(30, function() return v end)
      add(50, function(i) return (i % 25 < 4) and A or 0 end)
    elseif r < 0.92 then
      add(40, function() return 0 end)
    else
      add(60, function(i) return (i >= 10 and i < 16) and DD or 0 end)
    end
  end
  return p
end

-- one plan = SEG key masks, built from calm chunks
function plan()
  local p = {}
  local function add(n, fn) for i = 0, n - 1 do if #p < seg then p[#p + 1] = fn(i) end end end
  while #p < seg do
    RNDX = rnd
    if IDLE and RNDX() < IDLE then          -- IDLE=p (owner): go to the top or bottom edge, then stand still
      local v = (RNDX() < 0.5) and U or D        -- (idle stance; enemies pass in front of / behind the player)
      if RNDX() < 0.3 then add(1, function() return DD end); add(30, function() return 0 end) end
      add(90, function() return v end)
      add(300, function() return 0 end)
    end
    local r = rnd()
    if r < 0.35 then                       -- walk right about 2 s, a slash now and then
      local n, sl = ri(60, 130), rnd() < 0.5
      add(n, function(i) return R | ((sl and i % 60 < 4) and A or 0) end)
    elseif r < 0.55 then                   -- turn left, slash about once a second, turn back
      local k = ri(2, 4)
      add(4, function() return L end)
      add(k * 50, function(i) return (i % 50 < 4) and A or 0 end)
      add(3, function() return R end)
    elseif r < 0.70 then                   -- face right and slash about once a second
      local k = ri(2, 4)
      add(k * 45, function(i) return (i % 45 < 4) and A or 0 end)
    elseif r < 0.72 then                   -- boss 1 (owner): go left, face right, mash A
      add(45, function() return L end)
      add(3, function() return R end)
      add(120, function(i) return (i % 4 < 2) and A or 0 end)
    elseif r < 0.75 then                   -- boss tactic (owner): back off left, turn, charged shots
      add(40, function() return L end)
      add(3, function() return R end)
      add(65, function(i) return (i < 60) and (A | B | C) or 0 end)
      add(65, function(i) return (i < 60) and (A | B | C) or 0 end)
    elseif r < 0.80 then                   -- charged shot: A+B+C held about 1 s, released
      add(ri(55, 75), function() return A | B | C end)
      add(10, function() return 0 end)
    elseif r < 0.90 then                   -- jump and slash, forward or back
      local dir = (rnd() < 0.7) and R or L
      add(30, function(i) return dir | ((i < 4) and B or 0) | ((i >= 8 and i < 12) and A or 0) end)
    elseif r < 0.92 then                   -- wait (finishing moves, scripted scenes)
      add(ri(20, 60), function() return 0 end)
    else                                   -- change persona: one calm D press, then wait (D cycles
      add(60, function(i) return (i >= 10 and i < 16) and DD or 0 end)   -- through the 3 forms + main)
    end
  end
  return p
end

-- REPLAY=file: play the kept plans of a search run (REPLAY_OUT of that run) through the same
-- state machine with one try per segment, so the frames match the kept path exactly
local replay = os.getenv("REPLAY") and io.open(os.getenv("REPLAY"), "r")
if replay then
  tries, max_tries, max_backs = 1, 1, 0
  for _ = 1, tonumber(os.getenv("REPLAY_SKIP") or "0") do   -- with START_STATE: segments before it
    local line = replay:read("l")
    while line and line:sub(1, 1) == "#" do line = replay:read("l") end
  end
  plan = function()
    local line = replay:read("l")
    while line and line:sub(1, 1) == "#" do line = replay:read("l") end
    if not line then manager.machine:exit(); return {} end
    local p = {}
    for i = 1, #line // 5 do p[i] = tonumber(line:sub(5 * i - 4, 5 * i), 16) end
    return p
  end
  plan2 = nil
end

local function bcd(v) local n, m = 0, 1; while v > 0 do n = n + (v % 16) * m; v = v // 16; m = m * 10 end; return n end
local function fitness()
  local area = sp:read_u16(0x1001F6)   -- a word (read_u8 gives its high byte, always 0)
  local x = sp:read_u16(0x102CBC)
  local score = bcd(sp:read_u32(0x1001B2))
  local lives = sp:read_u8(0x1001AF) + (two and sp:read_u8(0x1001B1) or 0)   -- P1 + P2 lives
  -- health: P1 $102CF3, P2 $102DF3 (6 when a life starts, 2 per hit; C: an idle run lost lives at 0)
  local hp = sp:read_u8(0x102CF3) + (two and sp:read_u8(0x102DF3) or 0)
  local power = sp:read_u8(0x102D2C)   -- P1 power level (I: 2-4 in area 1, rises in steps): orbs
  return area * 1000000 + x * 4 + score / 50 + lives * life_w + hp * life_w / 8 + power * 400, area, x, score, lives
end


-- AIRHIT=1 (owner): enemies hit while in the air have their own animations. When an object of the
-- task list (not a player) is above the ground (+$24 height > 8 px) within 160 px, P1 steers under it
-- (depth +$54, then X +$50), faces it, jumps (B) and slashes (A) every 6 frames.
local AIRHIT = os.getenv("AIRHIT")
local PLAYER_CODES = {[0x02] = true, [0x04] = true, [0x11] = true, [0x16] = true, [0x22] = true}
local function s16(v) if v >= 0x8000 then return v - 0x10000 end return v end
local air_busy = 0
local function airhit_keys(t)
  -- at most 120 frames of chase, then 120 frames left to the plan (no stall on a target out of reach)
  air_busy = (air_busy + 1) % 240
  if air_busy >= 120 then return nil end
  local px, py = s16(sp:read_u16(0x102C6C + 0x50)), s16(sp:read_u16(0x102C6C + 0x54))
  local a, best, bd = sp:read_u16(0x102E6C + 4), nil, 160
  for _ = 1, 120 do
    if a == 0 or a == 0x2E6C or a == 0xFFFF then break end
    local b = 0x100000 + a
    if b ~= 0x102C6C and b ~= 0x102D6C and sp:read_u32(b) ~= 0 then
      local h = s16(sp:read_u16(b + 0x24))
      local code = sp:read_u16(b + 0x72)
      if h > 8 and h < 200 and not PLAYER_CODES[code] and sp:read_u32(b + 0xD4) ~= 0 then
        local ex, ey = s16(sp:read_u16(b + 0x50)), s16(sp:read_u16(b + 0x54))
        local d = math.abs(ex - px) + math.abs(ey - py)
        -- body box +$D4 (AnimCmd_BoxD4): byte 2 = half width (I); the reach grows with it
        if d < bd then best, bd = {ex, ey, h, sp:read_u8(b + 0xD6)}, d end
      end
    end
    a = sp:read_u16(b + 4)
  end
  if not best then return nil end
  local dx, dy, m = best[1] - px, best[2] - py, 0
  local reach = 28 + best[4]
  if dy > 6 then m = m | D elseif dy < -6 then m = m | U end
  if math.abs(dx) > reach then m = m | ((dx > 0) and R or L)
  else
    if t % 24 < 2 then m = m | ((dx > 0) and R or L) end      -- face it
    if best[3] > 20 and t % 24 == 3 then m = m | B end         -- jump only for a high target
    if t % 6 < 2 then m = m | A end                            -- slash
  end
  return m
end

-- one mask per frame: bits 0-7 P1 keys, 8 coin, 9 P1 start, 10-17 P2 keys, 18 P2 start
local function set_keys(m)
  for i = 1, 8 do
    F[i]:set_value((m >> (i - 1)) & 1)
    if F2[i] then F2[i]:set_value((m >> (i + 9)) & 1) end
  end
  coin:set_value((m >> 8) & 1); start:set_value((m >> 9) & 1)
  if start2 then start2:set_value((m >> 18) & 1) end
end

-- state machine, counted in our own frames (frame_number jumps after a state load)
local mode, t, k, segno, cur, best, bestfit, wait = "boot", 0, 0, 0, nil, nil, nil, 0
local tick, last_area = 0, -1
START_STATE = os.getenv("START_STATE")      -- a state name in the state directory (no extension)
local ckpt = tonumber(os.getenv("CKPT_EVERY") or "20")
local snap_segs = tonumber(os.getenv("SNAP_SEGS") or "10")
local rest_frames, rest = tonumber(os.getenv("REST") or "1200"), 0
local masked = 0
emu.register_frame_done(function()
  tick = tick + 1
  wants[1], wants[2] = wants_now[1], wants_now[2]
  wants_now[1], wants_now[2] = false, false
  if wait > 0 then wait = wait - 1; return end
  if mode == "boot" then
    local f = scr:frame_number()
    if START_STATE and f >= 60 then            -- START_STATE: go on from a state of an earlier run
      manager.machine:load(START_STATE); wait = 1; mode = "save"
      out:write("# from state " .. START_STATE .. "\n"); out:flush()
      return
    end
    -- coin and start until the player is in (lives > 0), as the other bots do
    coin:set_value((f % 150 >= 10 and f % 150 < 14) and 1 or 0)
    start:set_value((f > 900 and f % 60 < 3) and 1 or 0)
    if start2 then start2:set_value((two and f > 900 and f % 60 >= 30 and f % 60 < 33) and 1 or 0) end
    if f >= first + (two and 300 or 0) and sp:read_u8(0x1001AF) > 0 then
      coin:set_value(0); start:set_value(0); if start2 then start2:set_value(0) end
      out:write(string.format("# start frame %d\n", f)); out:flush()
      mode = "save"
    end
    return
  end
  if mode == "save" then
    base_name = string.format("hist_%d", (segno + 1) % HIST)   -- base of segment segno + 1
    set_keys(0); manager.machine:save(base_name); wait = 1
    k, best, bestfit = 0, nil, nil
    base_lives = select(5, fitness()); best_lives = -1
    mode = "load_base"
    return
  end
  if mode == "save_again" then            -- after a backtrack: the loaded state is the base
    k, best, bestfit = 0, nil, nil
    base_lives = select(5, fitness()); best_lives = -1
    mode = "load_base"; return
  end
  if mode == "load_base" then             -- every try, the first one too, starts from a load:
    manager.machine:load(base_name); wait = 1; mode = "try_start"   -- the replay then matches
    return
  end
  if mode == "try_start" then
    k = k + 1; cur = plan(); t = 0; mode = "try"; try_area = sp:read_u16(0x1001F6)
    if two and plan2 then local q = plan2(); for i = 1, seg do cur[i] = cur[i] | (q[i] << 10) end end
  end
  if mode == "try" then
    t = t + 1
    local lives = sp:read_u8(0x1001AF)
    if nocont then lives = 1 end           -- NOCONT: never continue (one-credit ending)
    if lives == 0 and t % 60 >= 10 and t % 60 < 14 then cur[t] = cur[t] | 256 end   -- coin
    if lives == 0 and t % 60 >= 30 and t % 60 < 33 then cur[t] = cur[t] | 512 end   -- start
    if two and not nocont and t % 60 >= 10 and t % 60 < 14 and t % 180 < 60 then cur[t] = cur[t] | 256 end   -- coins for P2
    if two and not nocont and t % 60 >= 40 and t % 60 < 43 then cur[t] = cur[t] | (1 << 18) end         -- P2 (re)joins
    if AIRHIT and wants[1] then local m = airhit_keys(t); if m then cur[t] = (cur[t] & ~0xFF) | m; AIRHITS = (AIRHITS or 0) + 1 end end
    if not wants[1] then cur[t] = cur[t] & ~0xFF; masked = masked + 1 end              -- waiting scene
    if not wants[2] then cur[t] = cur[t] & ~(0xFF << 10) end
    -- the area changed inside this try: no key until the segment ends (then REST), so the scenes
    -- between areas are not skipped (any button skips the cutscene at $0098C2, C in MAME)
    if sp:read_u16(0x1001F6) ~= try_area then cur[t] = 0 end
    set_keys(cur[t])
    if t >= seg then
      local fit = fitness()
      if not bestfit or fit > bestfit then
        bestfit, best = fit, cur
        best_lives = select(5, fitness())
        manager.machine:save("seg_best")   -- (the keys of this frame are zeroed just below)
      end
      set_keys(0)                          -- no key of a discarded try leaks into the kept path
      mode = "after_try"                   -- MAME keeps one pending save/load: load next frame
    end
    return
  end
  if mode == "after_try" then
    -- NOCONT: while every try so far lost a life, keep trying (up to MAX_TRIES, default 40)
    if k < tries or (nocont and best_lives < base_lives and k < max_tries) then
      manager.machine:load(base_name); wait = 1; mode = "try_start"
    elseif nocont and best_lives < base_lives and segno - back_depth >= hist_floor
        and (backs[segno + 1] or 0) < max_backs then
      -- NOCONT: no plan kept every life: go back BACK_DEPTH segments and search them again
      backs[segno + 1] = (backs[segno + 1] or 0) + 1
      local m = segno + 1 - back_depth
      for i = #pending, 1, -1 do if pending[i][1] >= m then table.remove(pending, i) end end
      segno = m - 1
      log:write(string.format("back to seg %d (try %d at seg %d)\n", m, backs[m + back_depth], m + back_depth)); log:flush()
      base_name = string.format("hist_%d", m % HIST)
      manager.machine:load(base_name); wait = 1; mode = "save_again"
    else
      manager.machine:load("seg_best"); wait = 1; mode = "commit"
    end
    return
  end
  if mode == "commit" then
    segno = segno + 1
    local hex = {}
    for i = 1, seg do hex[i] = string.format("%05x", best[i]) end
    pending[#pending + 1] = {segno, table.concat(hex)}
    while #pending > (nocont and back_depth or 0) do
      out:write(pending[1][2], "\n"); out:flush(); table.remove(pending, 1)
    end
    hist_floor = math.max(hist_floor, segno - HIST + 2)
    local _, area, x, score, lives = fitness()
    local dead = sp:read_u8(0x1001AF) == 0 or (two and sp:read_u8(0x1001B1) == 0)
    if nocont and dead then                   -- NOCONT: a player's game over ends the run
      for _, pl in ipairs(pending) do out:write(pl[2], "\n") end
      log:write(string.format("game over at seg %d area %d x %d\n", segno, area, x))
      out:close(); log:close(); manager.machine:exit(); return
    end
    local raw = {}
    for a = 0x1001A8, 0x1001CF do raw[#raw + 1] = string.format("%02x", sp:read_u8(a)) end
    log:write(string.format("seg %d area %d x %d score %d lives %d masked %d airhit %d ram1001A8 %s\n", segno, area, x, score, lives, masked, AIRHITS or 0, table.concat(raw))); log:flush()
    if area ~= last_area then                -- a state for every area reached (owner)
      set_keys(0); manager.machine:save(string.format("area%02d_seg%04d", area, segno))
      scr:snapshot(string.format("%s_area%02d.png", os.getenv("TAG") or "search", area))
      last_area = area; wait = 2
      if segno > 1 then rest = rest_frames end   -- owner: let the screens between areas play
    end
    if segno % snap_segs == 0 then scr:snapshot(string.format("%s_seg%04d.png", os.getenv("TAG") or "search", segno)) end
    if segno >= nseg then
      for _, pl in ipairs(pending) do out:write(pl[2], "\n") end
      out:close(); log:close(); manager.machine:exit(); return
    end
    if segno % ckpt == 0 and wait == 0 then   -- checkpoints to go on from (START_STATE)
      set_keys(0); manager.machine:save(string.format("ckpt_seg%04d", segno)); wait = 2
    end
    mode = (rest > 0) and "rest" or "save"
  end
  if mode == "rest" then                    -- REST frames (1200) with no key at all
    set_keys(0); rest = rest - 1
    if rest <= 0 then mode = "save" end
  end
end)
