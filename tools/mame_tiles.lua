-- Sprite tiles sent to the video RAM during a MAME run (dofile'd by mame_trace.lua or mame_play.lua).
-- TILELOG=<file>: one line per tile number written to the sprite tile maps (SCB1, VRAM $0000-$6FFF),
-- "tile,palette,frames[,label]" (label = global TILE_LABEL at the end of the frame the tile was first seen in, set by a driver such as the viewer through TILE_FLUSH()) (hex tile, hex palette of its first use, number of frames it was written in), written when MAME stops.
-- Write taps on REG_VRAMADDR / REG_VRAMRW / REG_VRAMMOD ($3C0000/2/4) keep a copy of SCB1; the tile is
-- the even word (bits 0-15) plus bits 4-7 of the odd word (bits 16-19); with auto-animation (odd word
-- bit 3 / bit 2) the 8 / 4 tiles of the group are counted. A tile written there was sent to the display
-- list; it may still have been off screen (NeoGeoDev wiki, Sprites: SCB1).
local path = os.getenv("TILELOG")
if not path then return end
local space = manager.machine.devices[":maincpu"].spaces["program"]
local vaddr, vmod = 0, 1
local scb1 = {}
local seen = {}
local dirty = {}
-- Tile numbers as the hardware sees them (MAME's region :cslot1:sprites). TILES_IN_ROM, TILES_HOLE_LO and
-- TILES_HOLE_HI are set from game.json by tools/mame.py; the defaults are those of King of the Monsters 2 and Sengoku 2. A number in the empty part, or above, is not logged.
local ntiles = tonumber(os.getenv("TILES_IN_ROM") or "49152")
local hole_lo, hole_hi = tonumber(os.getenv("TILES_HOLE_LO") or "24576"), tonumber(os.getenv("TILES_HOLE_HI") or "32767")
local outside = 0
-- the video chip ignores the number bits above the C ROMs: the number wraps at the next power of two
local tmask = 1
while tmask < ntiles do tmask = tmask * 2 end
tmask = tmask - 1
-- TILEWATCH=lo-hi (hex): log the frames that write a tile of that range, with a snapshot (at most 40 frames)
local wlo, whi = (os.getenv("TILEWATCH") or ""):match("^(%x+)-(%x+)$")
wlo, whi = wlo and tonumber(wlo, 16), whi and tonumber(whi, 16)
local wlast, wcount, wlog = -1, 0, wlo and io.open(os.getenv("TILEWATCH_LOG") or "tilewatch.txt", "w")
local function watch(tile)
  local f = manager.machine.screens[":screen"]:frame_number()
  if f ~= wlast and wcount < 40 then
    wlast = f; wcount = wcount + 1
    wlog:write(string.format("%d %05X\n", f, tile)); wlog:flush()
    manager.machine.screens[":screen"]:snapshot(string.format("watch_%06d_%05X.png", f, tile))
  end
end
-- Labels: the tiles first seen in a frame belong to the state the driver reads at the END of that frame
-- (a viewer step changes the action and its new tiles are written in the same frame, before the
-- driver's frame_done callback runs): the driver sets TILE_LABEL and then calls TILE_FLUSH().
PENDING = {}
function TILE_FLUSH()
  for _, s in ipairs(PENDING) do s[3] = TILE_LABEL end
  PENDING = {}
end
local function note(even_word, odd_word)
  local tile = (even_word | ((odd_word & 0xF0) << 12)) & tmask
  local pal = (odd_word >> 8) & 0xFF
  local n = 1
  if odd_word & 0x8 ~= 0 then tile = tile & ~7; n = 8 elseif odd_word & 0x4 ~= 0 then tile = tile & ~3; n = 4 end
  if tile >= ntiles or (tile + n - 1 >= hole_lo and tile <= hole_hi) then outside = outside + 1; OUTS = OUTS or {}; OUTS[tile] = (OUTS[tile] or 0) + 1; return end
  if wlo and tile + n - 1 >= wlo and tile <= whi then watch(tile) end
  for k = 0, n - 1 do
    local s = seen[tile + k]
    if s then s[2] = s[2] + 1 else s = {pal, 1, nil}; seen[tile + k] = s; PENDING[#PENDING + 1] = s end
  end
end
local function on_write(offset, data, mask)
  local reg = offset & 7
  if reg == 0 then vaddr = data
  elseif reg == 4 then vmod = data
  elseif reg == 2 then
    WRITES = WRITES + 1
    if vaddr < 0x7000 then
      scb1[vaddr] = data
      dirty[vaddr & ~1] = true             -- noted once at the end of the frame, with both words
    end
    vaddr = (vaddr & 0x8000) | ((vaddr + vmod) & 0x7FFF)
  end
  return data
end
local from = tonumber(os.getenv("TILE_FROM") or "300")   -- the BIOS video RAM test writes patterns before
TILE_TAP = nil
local function install()
  if TILE_TAP then TILE_TAP:remove() end
  TILE_TAP = space:install_write_tap(0x3C0000, 0x3C0007, "tilelog", on_write)
end
install()
-- TILE_PERIODIC=1: also reinstall the tap from emu.register_periodic (checks for taps dropped mid-frame)
if os.getenv("TILE_PERIODIC") then TILE_PER = emu.register_periodic(function() install() end) end
WRITES = 0
emu.register_frame_done(function()
  if manager.machine.screens[":screen"]:frame_number() < from then dirty = {} end
  for a in pairs(dirty) do
    if scb1[a] and scb1[a + 1] then note(scb1[a], scb1[a + 1]) end
  end
  dirty = {}
  install()
end)   -- taps are dropped when the memory map is rebuilt
TILE_STOP = emu.add_machine_stop_notifier(function()  -- keep the object: garbage collection drops it
  TILE_FLUSH()
  local keys = {}
  for t in pairs(seen) do keys[#keys + 1] = t end
  table.sort(keys)
  local f = io.open(path, "w")
  for _, t in ipairs(keys) do f:write(string.format("%05X,%02X,%d%s\n", t, seen[t][1], seen[t][2], seen[t][3] and ("," .. seen[t][3]) or "")) end
  f:close()
  print(string.format("tilelog: %d tiles, %d writes outside the C ROMs, %d VRAMRW writes", #keys, outside, WRITES))
  if os.getenv("TILEDEBUG") then for t, c in pairs(OUTS or {}) do if c > 500 then print(string.format("out %05X %d", t, c)) end end end
end)
