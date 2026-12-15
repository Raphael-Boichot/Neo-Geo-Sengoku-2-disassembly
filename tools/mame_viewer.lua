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
-- with VIEW_CODE=hex: n sub-actions of that code instead, codeCC_subSS.png; VIEW_SNAPS=k (default 1) takes k
-- snapshots VIEW_GAP frames apart (default 20) of each sub-action, codeCC_subSS_i.png, each step VIEW_STEP frames (default 40)
-- VIEW_ALL=1: every ACT CODE (0 .. count-1 from the table at dat_080004) and every sub-action of it
-- (count = first word of the code's table), each held VIEW_HOLD frames (default 150) so the whole
-- animation plays; sets TILE_LABEL = "code:sub" for the tile log (mame_tiles.lua). FORCED run (I).
-- VIEW_BG=1: in the viewer, P2 A steps the background picture (BgLayer_LoadPicture, d0 = picture);
-- each picture is held VIEW_HOLD frames (default 60) and labelled "BG:nn" in the tile log; stops when
-- the picture number wraps to the first one again. FORCED run (I).
if os.getenv("VIEW_BG") then
  local hold = tonumber(os.getenv("VIEW_HOLD") or "60")
  local cpu = manager.machine.devices[":maincpu"]
  local pic, first, seen, tnext = nil, nil, 0, nil
  BG_TAP = sp:install_read_tap(0x0045B4, 0x0045B5, "viewbg", function(off, data, mask)
    pic = cpu.state["D0"].value & 0xFF   -- only the opcode fetch reads this word
    return data
  end)
  emu.register_frame_done(function()
    local f = scr:frame_number()
    C1:set_value(0); A2:set_value(0)
    if not t0 then
      C1:set_value((f > 450 and f % 16 < 3) and 1 or 0)
      if sp:read_u32(0x100090) == 0x033764 then t0 = f + 30; C1:set_value(0) end
      return
    end
    if f < t0 then return end
    if pic then TILE_LABEL = string.format("BG:%02X", pic) end
    TILE_FLUSH()
    -- keep the viewer's character off screen, so its animation is not credited to the pictures
    local a = sp:read_u16(0x102E6C + 4)
    for _ = 1, 200 do
      if a == 0 or a == 0x2E6C or a == 0xFFFF then break end
      if sp:read_u32(0x100000 + a) == 0x0337E0 then sp:write_u16(0x100000 + a + 0x50, 0x0800); break end
      a = sp:read_u16(0x100000 + a + 4)
    end
    if not tnext then tnext = f + hold end
    if f >= tnext and f < tnext + 3 then A2:set_value(1) end
    if f >= tnext + 20 then
      tnext = nil; seen = seen + 1
      if not first then first = pic
      elseif pic == first or seen > 400 then print("viewer bg done", seen); manager.machine:exit() end
    end
  end)
  return
end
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
  -- VIEW_LIST="CC:SS,...,BG:nn,...": only these steps, with 3 snapshots each (view_CC_SS_k.png);
  -- BG:nn entries are shown afterwards with P2 A (view_BG_nn.png)
  local snaps, bgs = false, {}
  if os.getenv("VIEW_LIST") then
    local keep = {}
    for it in string.gmatch(os.getenv("VIEW_LIST"), "[^,]+") do
      local a, b = it:match("(%w+):(%x+)")
      if a == "BG" then bgs[#bgs + 1] = tonumber(b, 16) else keep[tonumber(a, 16) * 256 + tonumber(b, 16)] = true end
    end
    local st2 = {}
    for _, x in ipairs(steps) do if keep[x[1] * 256 + x[2]] then st2[#st2 + 1] = x end end
    steps = st2; snaps = true
  end
  local bgi, bgpic, bgt = 1, nil, nil
  local cpu = manager.machine.devices[":maincpu"]
  if #bgs > 0 then
    BG_TAP2 = sp:install_read_tap(0x0045B4, 0x0045B5, "viewlist", function(off, data, mask)
      bgpic = cpu.state["D0"].value & 0xFF   -- only the opcode fetch reads this word
      return data
    end)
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
    TILE_LABEL = string.format("%02X:%02X", cc, cs); TILE_FLUSH()
    if i > #steps then
      if bgi <= #bgs then
        A2:set_value(0)
        sp:write_u16(ob + 0x50, 0x0800)                   -- character off screen for the pictures
        if bgpic == bgs[bgi] then
          bgt = bgt or f + 40
          if f == bgt then scr:snapshot(string.format("view_BG_%02X.png", bgs[bgi])); bgi = bgi + 1; bgt = nil end
        elseif f % 24 < 3 then A2:set_value(1) end
        return
      end
      print("viewer all done"); manager.machine:exit(); return
    end
    local want = steps[i]
    stall = (stall or 0) + 1
    if cc * 256 + cs ~= (lastcs or -1) then stall = 0; lastcs = cc * 256 + cs end   -- still moving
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
      if snaps then
        local k = hold - (tnext - f)
        if os.getenv("VIEW_VRAM") and k == 60 then
          -- sprite VRAM (SCB1-SCB4, words $0000-$85FF) and palette RAM, read back through the VRAM
          -- address / data registers, so the whole sprite set of the action can be drawn outside
          -- MAME, off-screen parts included (tools/render_sprites.py)
          local vf = io.open(string.format("view_%02X_%02X.vram", cc, cs), "wb")
          for a = 0, 0x85FF do
            sp:write_u16(0x3C0000, a); local w = sp:read_u16(0x3C0002)
            vf:write(string.char(w >> 8, w & 0xFF))
          end
          for a = 0x400000, 0x401FFE, 2 do local w = sp:read_u16(a); vf:write(string.char(w >> 8, w & 0xFF)) end
          vf:close()
        end
        if k >= 2 and k % (tonumber(os.getenv("VIEW_SNAP_EVERY") or "2")) == 0 then   -- every frame pair: distinct frames kept later
          scr:snapshot(string.format("view_%02X_%02X_%d.png", cc, cs, k))
        end
      end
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
    local snaps, gap = tonumber(os.getenv("VIEW_SNAPS") or "1"), tonumber(os.getenv("VIEW_GAP") or "20")
    local step = tonumber(os.getenv("VIEW_STEP") or "40")
    local a, r = k // step, k % step
    local code = tonumber(os.getenv("VIEW_CODE") or "", 16)   -- VIEW_CODE=hex: step to that code, then its sub-actions
    if code then
      if a <= code then
        A1:set_value((r < 2 and a > 0) and 1 or 0)
        if a == code and snaps == 1 and r == 30 then scr:snapshot(string.format("code%02X_sub00.png", code)) end
      else
        B1:set_value((r < 2) and 1 or 0)
        if snaps == 1 and r == 30 then scr:snapshot(string.format("code%02X_sub%02X.png", code, a - code)) end
        if snaps > 1 and r >= 30 and (r - 30) % gap == 0 and (r - 30) // gap < snaps then
          scr:snapshot(string.format("code%02X_sub%02X_%d.png", code, a - code, (r - 30) // gap))
        end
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
