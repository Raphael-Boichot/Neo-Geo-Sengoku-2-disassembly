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
