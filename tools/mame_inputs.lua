-- Shared inputs for mame_run.lua and mame_trace.lua (loaded with dofile). Environment:
--   KEYS="420:P1 Down,600-700:P1 A"   F: one-frame tap, F-G: held from F to G; any input name, several per frame.
--        "P1 Select" and "P2 Select" (not MAME inputs on MVS) clear bit 1 / 3 of REG_STATUS_B through a read tap
--   MEMCARD_WP=1   the same tap sets bit 6 of REG_STATUS_B: the memory card reads as write-protected
--   DIPS="2:Setting Mode=0,900:Free Play=0"   sets a DIP switch field (values as MAME lists them) at frame F
--   MEMCARD=<file> MEMCARD_AT=<frame>   creates (or loads) a memory card image at that frame (default 0);
--                                       MEMCARD_FROM=<file> first copies that image (a formatted card) to MEMCARD;
--                                       MEMCARD_OUT=<frame> removes it again;
--                                       MEMCARD2=<file> MEMCARD2_AT=<frame> then inserts a second card
--   CARD1M=<file>   emulates a 1 Mbit (64K x 16-bit) RAM card at $800000-$81FFFF with memory taps, kept in
--                   <file> (created blank if missing, saved when MAME stops). MAME itself only has the 2 KB
--                   8-bit card (high byte $FF, mirrored every $1000), so a MEMCARD must also be inserted for
--                   the card-present bits of REG_STATUS_B.
--   CARD1M_AT=<frame> install the emulated card at that frame only (default 0)
--   CARD1M_SPARSE=1 the same card without address line A1: $800000 and $800002 are the same word (the card
--                   type $80 of CardDetect, a 16-bit card answering on every other word)
--   BRAMLOG=<file>  logs every read and write of the backup RAM ($D00000-$D0FFFF) with memory taps: one line
--                   per byte address, access kind and 68000 pc ("D0002A,w,C128B0,count"), written when MAME stops
--   FORCE_AES=<frame>  from that frame on, writes 0 to BIOS_MVS_FLAG ($10FD82) every frame, so the game takes
--                   its AES (home) paths on the MVS driver: a forced run (no AES system ROM in the set)
-- Returns a function to call once per frame with the frame number.
local function field(name)
  for _, port in pairs(manager.machine.ioport.ports) do
    if port.fields[name] then return port.fields[name] end
  end
end
local keys = {}
for a, b, n in string.gmatch(os.getenv("KEYS") or "", "(%d+)%-?(%d*):([^,]+)") do
  keys[#keys + 1] = {tonumber(a), tonumber(b) or tonumber(a), n}
end
local dips = {}
for f, n, v in string.gmatch(os.getenv("DIPS") or "", "(%d+):([^=,]+)=(%d+)") do
  dips[#dips + 1] = {tonumber(f), n, tonumber(v)}
end
local card, card_at, card_out = os.getenv("MEMCARD"), tonumber(os.getenv("MEMCARD_AT") or "0"),
  tonumber(os.getenv("MEMCARD_OUT") or "-1")
local function card_image()
  for tag, im in pairs(manager.machine.images) do
    if tag:find("memcard") then return im end
  end
end
local c1m_path, c1m, c1m_taps = os.getenv("CARD1M"), nil, {}
local c1m_shift = os.getenv("CARD1M_SPARSE") == "1" and 2 or 1   -- word index = offset >> 1, or >> 2 without A1
local c1m_at = tonumber(os.getenv("CARD1M_AT") or "0")
if c1m_path then
  c1m = {}
  local h = io.open(c1m_path, "rb")
  local data = h and h:read("a") or ""
  if h then h:close() end
  for i = 0, 0xFFFF do
    local hi, lo = data:byte(2 * i + 1), data:byte(2 * i + 2)
    c1m[i] = hi and (hi << 8 | lo) or 0xFFFF
  end
  C1M_STOP = emu.add_machine_stop_notifier(function()   -- keep the subscription: garbage collection drops it
    local parts = {}
    for i = 0, 0xFFFF do parts[#parts + 1] = string.char(c1m[i] >> 8, c1m[i] & 0xFF) end
    local o = io.open(c1m_path, "wb"); o:write(table.concat(parts)); o:close()
  end)
end
local function c1m_install()   -- taps are dropped when MAME rebuilds the memory map: install them again each frame
  local sp = manager.machine.devices[":maincpu"].spaces["program"]
  for _, t in ipairs(c1m_taps) do t:remove() end
  c1m_taps = {
    sp:install_read_tap(0x800000, 0x81FFFF, "card1m_r", function(offset, data, mask)
      return c1m[(offset - 0x800000) >> c1m_shift] & mask | data & ~mask & 0xFFFF end),
    sp:install_write_tap(0x800000, 0x81FFFF, "card1m_w", function(offset, data, mask)
      local i = (offset - 0x800000) >> c1m_shift
      c1m[i] = c1m[i] & ~mask & 0xFFFF | data & mask end),
  }
end
local bram_path, bram_log, bram_taps = os.getenv("BRAMLOG"), {}, {}
local function bram_note(kind, offset, mask)
  local st = manager.machine.devices[":maincpu"].state
  local pc = (st["CURPC"] or st["PC"]).value
  for b = 0, 1 do
    if mask & (b == 0 and 0xFF00 or 0x00FF) ~= 0 then
      local k = string.format("%06X,%s,%06X", (offset & ~1) + b, kind, pc)
      bram_log[k] = (bram_log[k] or 0) + 1
    end
  end
end
local function bram_install()  -- dropped when MAME rebuilds the memory map: installed again each frame
  local sp = manager.machine.devices[":maincpu"].spaces["program"]
  for _, t in ipairs(bram_taps) do t:remove() end
  bram_taps = {
    sp:install_read_tap(0xD00000, 0xD0FFFF, "bram_r", function(offset, data, mask) bram_note("r", offset, mask) end),
    sp:install_write_tap(0xD00000, 0xD0FFFF, "bram_w", function(offset, data, mask) bram_note("w", offset, mask) end),
  }
end
if bram_path then
  bram_install()
  BRAM_STOP = emu.add_machine_stop_notifier(function()
    local keys = {}
    for k in pairs(bram_log) do keys[#keys + 1] = k end
    table.sort(keys)
    local o = io.open(bram_path, "w")
    for _, k in ipairs(keys) do o:write(k, ",", bram_log[k], "\n") end
    o:close()
  end)
end
local card_wp = os.getenv("MEMCARD_WP") == "1"   -- REG_STATUS_B bit 6 set: card write-protected
local sel_taps, sel_bits = {}, 0
local function sel_install()
  local sp = manager.machine.devices[":maincpu"].spaces["program"]
  for _, t in ipairs(sel_taps) do t:remove() end
  sel_taps = { sp:install_read_tap(0x380000, 0x380001, "select_r", function(offset, data, mask)
    local v = data & ~(sel_bits << 8) & 0xFFFF       -- REG_STATUS_B is the high byte; SELECT is active low
    if card_wp then v = v | 0x4000 end
    return v end) }
end
local has_select = (os.getenv("KEYS") or ""):find("Select") ~= nil or card_wp
local force_aes = tonumber(os.getenv("FORCE_AES") or "-1")
-- RAMDUMP=<file> RAMDUMP_EVERY=<n>: appends the work RAM $100000-$10FFFF (64 KB) every n frames (default 30)
local ramdump, ramdump_every = os.getenv("RAMDUMP"), tonumber(os.getenv("RAMDUMP_EVERY") or "30")
local ramdump_f = ramdump and io.open(ramdump, "wb")
-- POKES="addr=value,addr=value" (hex, bytes) written every frame from POKES_AT (default 0) until
-- POKES_UNTIL (default: the end): forced runs (e.g. POKES=1001AF=3, P1 lives);
-- "addr=value@from-until" gives this poke its own frames;
-- "addr|value" sets these bits and keeps the others (a flag byte that the game uses)
local pokes, pokes_at = {}, tonumber(os.getenv("POKES_AT") or "0")
local pokes_until = tonumber(os.getenv("POKES_UNTIL") or "1e12")
for a, how, v, from, to in string.gmatch(os.getenv("POKES") or "", "(%x+)([=|])(%x+)@?(%d*)%-?(%d*)") do
  pokes[#pokes + 1] = {tonumber(a, 16), tonumber(v, 16), how == "|", tonumber(from) or pokes_at, tonumber(to) or pokes_until}
end
local main_space = manager.machine.devices[":maincpu"].spaces["program"]
return function(f)
  if force_aes >= 0 and f >= force_aes then main_space:write_u8(0x10FD82, 0) end
  for _, p in ipairs(pokes) do
    if f >= p[4] and f < p[5] then main_space:write_u8(p[1], p[3] and main_space:read_u8(p[1]) | p[2] or p[2]) end
  end
  if ramdump_f and f % ramdump_every == 0 then
    ramdump_f:write(main_space:read_range(0x100000, 0x10FFFF, 8)); ramdump_f:flush()
  end
  if c1m and f >= c1m_at then c1m_install() end
  if bram_path then bram_install() end
  if has_select then
    sel_bits = 0
    for _, k in ipairs(keys) do
      if f >= k[1] and f <= k[2] then
        if k[3] == "P1 Select" then sel_bits = sel_bits | 2 elseif k[3] == "P2 Select" then sel_bits = sel_bits | 8 end
      end
    end
    sel_install()
  end
  for _, k in ipairs(keys) do
    local fl = field(k[3])
    if fl then
      if f >= k[1] and f <= k[2] then fl:set_value(1) elseif f == k[2] + 1 then fl:set_value(0) end
    end
  end
  for _, d in ipairs(dips) do
    if f == d[1] then local fl = field(d[2]); if fl then fl.user_value = d[3] end end
  end
  if card and f == card_at then
    local from = os.getenv("MEMCARD_FROM")
    if from then
      local i, o = io.open(from, "rb"), io.open(card, "wb")
      o:write(i:read("a")); i:close(); o:close()
    end
    local img = card_image()
    if img then
      local h = io.open(card, "rb")
      if h then h:close(); img:load(card) else img:create(card) end
    end
  end
  if card and f == card_out then local img = card_image(); if img then img:unload() end end
  local card2, card2_at = os.getenv("MEMCARD2"), tonumber(os.getenv("MEMCARD2_AT") or "-1")
  if card2 and f == card2_at then
    local img = card_image()
    if img then
      local h = io.open(card2, "rb")
      if h then h:close(); img:load(card2) else img:create(card2) end
    end
  end
end
