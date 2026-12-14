-- Hidden object viewer (loc_0336B0), reached from the title screen with C when bit 4 of $100001 is set.
-- Nothing in the game sets that bit (its writers only clear it): this run is FORCED (tag I), for the
-- sprite tile coverage. Text on screen: CH CODE / ACT CODE / ACT SUB / CENTER X,Y / RANGE X,Y.
-- Controls read in the code ($033764, $0337E0): P2 A/B step the picture number ($0045B4), P1 A steps
-- ACT CODE (offset $72), P1 B steps ACT SUB (offset $74), P1 Select reverses, P2 stick scrolls.
-- Env: VIEW_ACTS (default 160), VIEW_SUBS (default 24), VIEW_CH (default 256): taps per loop.
-- Loaded by mame_play.lua / mame_trace.lua with BOT=viewer; POKES=100001=10 must be set as well.
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local scr = manager.machine.screens[":screen"]
local P = manager.machine.ioport.ports
local function joy(p, b) return P[":edge:joy:JOY" .. p].fields["P" .. p .. " " .. b] end
local C1, A1, B1, A2 = joy(1, "C"), joy(1, "A"), joy(1, "B"), joy(2, "A")
local acts = tonumber(os.getenv("VIEW_ACTS") or "160")
local subs = tonumber(os.getenv("VIEW_SUBS") or "24")
local chs = tonumber(os.getenv("VIEW_CH") or "256")
local TAG = os.getenv("TAG") or "viewer"
local t0
local plan = {}
-- VIEW_GALLERY=n: one snapshot per ACT CODE 0..n-1 (sub-action 0), gallery_ACT.png, then stop;
-- with VIEW_CODE=hex: n sub-actions of that code instead, codeCC_subSS.png
-- VIEW_ALL=1: every ACT CODE (0 .. count-1 from the table at dat_080004) and every sub-action of it
-- (count = first word of the code's table), each held VIEW_HOLD frames (default 150) so the whole
-- animation plays; sets TILE_LABEL = "code:sub" for the tile log (mame_tiles.lua). FORCED run (I).
if os.getenv("VIEW_ALL") then
  local hold = tonumber(os.getenv("VIEW_HOLD") or "150")
  local tbl = sp:read_u32(0x080004)
  local ncodes = sp:read_u16(tbl)
  local steps = {}
  for c = 0, ncodes - 1 do
    local ct = sp:read_u32(tbl + 2 + 4 * c)
    local ns = (ct >= 0x080000 and ct < 0x100000) and sp:read_u16(ct) or 0
    if ns > 64 then ns = 64 end
    for s2 = 0, ns - 1 do steps[#steps + 1] = {c, s2} end
  end
  print(string.format("viewer all: %d codes, %d sub-actions", ncodes, #steps))
  local i, cc, cs, tnext = 1, 0, 0, nil
  local press, pf = nil, 0
  emu.register_frame_done(function()
    local f = scr:frame_number()
    for _, x in ipairs({A1, B1, C1}) do x:set_value(0) end
    if not t0 then
      C1:set_value((f > 450 and f % 16 < 3) and 1 or 0)
      if sp:read_u32(0x100090) == 0x033764 then t0 = f + 30; C1:set_value(0) end
      return
    end
    if f < t0 then return end
    -- the viewer object: the block whose routine is loc_0337E0
    local a, ob = sp:read_u16(0x102E6C + 4), nil
    for _ = 1, 200 do
      if a == 0 or a == 0x2E6C or a == 0xFFFF then break end
      if sp:read_u32(0x100000 + a) == 0x0337E0 then ob = 0x100000 + a; break end
      a = sp:read_u16(0x100000 + a + 4)
    end
    if not ob then return end
    cc, cs = sp:read_u16(ob + 0x72), sp:read_u16(ob + 0x74)
    TILE_LABEL = string.format("%02X:%02X", cc, cs)
    if i > #steps then print("viewer all done"); manager.machine:exit(); return end
    local want = steps[i]
    stall = (stall or 0) + 1
    if stall > 400 then                                  -- the viewer does not reach it: skip, logged
      local pf = io.open((os.getenv("TILELOG") or "tiles.txt") .. ".skipped", "a")
      pf:write(string.format("%02X:%02X\n", want[1], want[2])); pf:close()
      i = i + 1; stall = 0; tnext = nil; return
    end
    if cc ~= want[1] then
      if f % 16 < 3 then A1:set_value(1) end             -- A: next code (sub resets to 0)
      tnext = nil
    elseif cs ~= want[2] then
      if f % 16 < 3 then B1:set_value(1) end             -- B: next sub-action
      tnext = nil
    else
      if not tnext then tnext = f + hold end
      if f >= tnext then
        i = i + 1; tnext = nil; stall = 0
        if i % 50 == 0 then local pf = io.open((os.getenv("TILELOG") or "tiles.txt") .. ".progress", "w"); pf:write(i .. " " .. f .. "\n"); pf:close() end
      end
    end
  end)
  return
end
local gallery = tonumber(os.getenv("VIEW_GALLERY") or "0")
if gallery > 0 then
  emu.register_frame_done(function()
    local f = scr:frame_number()
    if not t0 then
      C1:set_value((f > 450 and f % 16 < 3) and 1 or 0)
      if sp:read_u32(0x100090) == 0x033764 then t0 = f + 30; C1:set_value(0) end
      return
    end
    local k = f - t0
    if k < 0 then return end
    local a, r = k // 40, k % 40
    local code = tonumber(os.getenv("VIEW_CODE") or "", 16)   -- VIEW_CODE=hex: step to that code, then its sub-actions
    if code then
      if a <= code then
        A1:set_value((r < 2 and a > 0) and 1 or 0)
      else
        B1:set_value((r < 2) and 1 or 0)
        if r == 30 then scr:snapshot(string.format("code%02X_sub%02X.png", code, a - code)) end
      end
      if a - code >= gallery then manager.machine:exit() end
      return
    end
    A1:set_value((r < 2 and a > 0) and 1 or 0)
    if r == 30 then scr:snapshot(string.format("gallery_%02X.png", a)) end
    if a >= gallery then manager.machine:exit() end
  end)
  return
end
for i = 1, chs do plan[#plan + 1] = A2 end
for a = 1, acts do
  for s = 1, subs do plan[#plan + 1] = B1 end
  plan[#plan + 1] = A1
end
VIEWER_DONE = false
emu.register_frame_done(function()
  local f = scr:frame_number()
  if not t0 then
    C1:set_value((f > 450 and f % 16 < 3) and 1 or 0)
    if sp:read_u32(0x100090) == 0x033764 then t0 = f + 30; C1:set_value(0); print("viewer at frame " .. f) end
    return
  end
  local k = f - t0
  if k < 0 then return end
  local i = k // 6 + 1
  for _, x in ipairs({A1, B1, A2}) do x:set_value(0) end
  if i <= #plan then
    if k % 6 < 2 then plan[i]:set_value(1) end
    if k % 600 == 0 then scr:snapshot(string.format("%s_%06d.png", TAG, k)) end
  elseif not VIEWER_DONE then
    VIEWER_DONE = true; print("viewer plan done at frame " .. f)
  end
end)
