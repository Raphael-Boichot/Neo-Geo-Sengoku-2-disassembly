-- AES level select and its hidden entries, on the MVS driver with the AES flag forced.
-- MAME's MVS driver has no select buttons: they are injected with a read tap on REG_STATUS_B ($380000,
-- active low: bit 1 = P1 select, bit 3 = P2 select), as an AES pad would set them.
-- From frame 400, BIOS_MVS_FLAG ($10FD82) is written 0 every frame (the game copies it to $10019F).
-- Sequence read in the task at $0306EE (needs both players in): 
--   1. hold P1 start + P2 select (status nibble 9), P2 holds Up, P1 presses Down
--   2. P2 presses Up                                           -> $10E1D2 = 1 (fifth menu line)
--   3. hold P1 start + P2 start (nibble 5), P1 presses Up+Left together
--   4. hold P1 select + P2 select (nibble A), P2 presses Down+Right together -> $10E1D2 = 2
-- With AESBOT=1 the varied bot (mame_bot_varied.lua, loaded by the caller) plays from 30 frames after the choice.
-- Env: MENU=<0..4> line to choose (cursor moved with P1 Up/Down), STEPS=<0..4> how many steps to play,
--      MENU_LAST=<frames after the choice>, TAG (snapshot prefix).
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local scr = manager.machine.screens[":screen"]
local P = manager.machine.ioport.ports
local function fld(port, name) return P[port].fields[name] end
local coin = fld(":AUDIO_COIN", "Coin 1")
local st = {fld(":edge:joy:START", "1 Player Start"), fld(":edge:joy:START", "2 Players Start")}
local function joy(p, b) return fld(":edge:joy:JOY" .. p, "P" .. p .. " " .. b) end
local sel = {false, false}
local TAG = os.getenv("TAG") or "menu"
local MENU = tonumber(os.getenv("MENU") or "4")
local STEPS = tonumber(os.getenv("STEPS") or "4")
local LAST = tonumber(os.getenv("MENU_LAST") or "1800")
READ_TAP = nil
BOT_HOLD = true
local function tap()
  if READ_TAP then READ_TAP:remove() end
  READ_TAP = sp:install_read_tap(0x380000, 0x380001, "aessel", function(offset, data, mask)
    if sel[1] then data = data & ~0x0200 end
    if sel[2] then data = data & ~0x0800 end
    return data
  end)
end
tap()
local held = {}
local function hold(list) for _, f in ipairs(held) do f:set_value(0) end; held = {}
  sel = {false, false}
  for _, x in ipairs(list) do
    if x == "sel1" then sel[1] = true elseif x == "sel2" then sel[2] = true
    else x:set_value(1); held[#held + 1] = x end
  end
end
-- script: list of {frames, inputs}; built when the level select appears
local script, pos, left, t0, chosen = nil, 1, 0, nil, nil
local function build()
  local s = {}
  local function add(n, l) s[#s + 1] = {n, l} end
  add(20, {}); add(4, {st[1]}); add(30, {})                         -- P1 joins: both players in
  if STEPS >= 1 then
    add(10, {st[1], "sel2", joy(2, "Up")})
    add(4, {st[1], "sel2", joy(2, "Up"), joy(1, "Down")})
    add(12, {st[1], "sel2", joy(2, "Up")})
  end
  if STEPS >= 2 then add(6, {}); add(4, {joy(2, "Up")}); add(12, {}) end
  if STEPS >= 3 then
    add(10, {st[1], st[2]}); add(4, {st[1], st[2], joy(1, "Up"), joy(1, "Left")}); add(12, {st[1], st[2]})
  end
  if STEPS >= 4 then
    add(10, {"sel1", "sel2"}); add(4, {"sel1", "sel2", joy(2, "Down"), joy(2, "Right")}); add(12, {"sel1", "sel2"})
  end
  add(20, {})
  return s
end
emu.register_frame_done(function()
  local f = scr:frame_number()
  tap()
  if f >= 400 and not os.getenv("NOFORCE") then sp:write_u8(0x10FD82, 0) end   -- NOFORCE=1: a real AES-mode system ROM
  if not t0 then
    coin:set_value(((f >= 500 and f < 504) or (f >= 530 and f < 534)) and 1 or 0)
    st[1]:set_value((f >= 700 and f < 704) and 1 or 0)
    st[2]:set_value((f >= 760 and f < 764) and 1 or 0)
    if sp:read_u32(0x100090) == 0x030604 then t0 = f; script = build(); left = script[1][1]; hold(script[1][2]) end
    return
  end
  if script and pos <= #script then
    left = left - 1
    if left <= 0 then
      pos = pos + 1
      if pos <= #script then left = script[pos][1]; hold(script[pos][2]) else hold({})
        print(string.format("%d after steps: $10E1D2=%04X MOD1=%02X MOD2=%02X", f, sp:read_u16(0x10E1D2), sp:read_u8(0x10FDB6), sp:read_u8(0x10FDB7)))
        scr:snapshot(string.format("%s_steps.png", TAG))
      end
    end
    return
  end
  -- move the cursor (offset $10 of the menu task is not known here: press Up/Down and read the screen)
  if not chosen then
    chosen = f
    MOVES = {}
    local cur = tonumber(os.getenv("CUR0") or "0")   -- the cursor is on EASY after the steps (seen on screen)
    local d = MENU - cur
    for i = 1, math.abs(d) do MOVES[#MOVES + 1] = d > 0 and "Down" or "Up" end
    MI, MF = 1, f
  end
  local k = f - MF
  if MI <= #MOVES then
    joy(1, MOVES[MI]):set_value((k % 20 < 4) and 1 or 0)
    if k % 20 == 19 then MI = MI + 1 end
    if MI > #MOVES and k % 20 == 19 then scr:snapshot(string.format("%s_cursor.png", TAG)); AF = f end
    return
  end
  AF = AF or f
  joy(1, "A"):set_value((f - AF > 10 and f - AF < 14) and 1 or 0)
  if (f - AF) % 60 == 30 then scr:snapshot(string.format("%s_%05d.png", TAG, f - AF)) end
  if f - AF == 20 then print(string.format("%d chose: $100090=%08X", f, sp:read_u32(0x100090))) end
  if f - AF == 30 then BOT_HOLD = nil end
  if f - AF > LAST and not os.getenv("AESBOT") then manager.machine:exit() end
end)
