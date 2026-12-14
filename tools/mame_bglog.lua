-- BGLOG=file: one line per background picture load (BgLayer_LoadPicture, $0045B4):
-- "frame area picture layer" (area = $1001F6, picture = d0, layer = a1). The word at $0045B4 is read
-- only by the opcode fetch, so the tap sees each call.
if not os.getenv("BGLOG") and not os.getenv("OBJLOG") and not os.getenv("OBJDUMP") and not os.getenv("PALDUMP")
  and not os.getenv("EXECLOG") then return end
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local scr = manager.machine.screens[":screen"]
if os.getenv("BGLOG") then
local f = io.open(os.getenv("BGLOG"), "w")
BGLOG_TAP = sp:install_read_tap(0x0045B4, 0x0045B5, "bglog", function(off, data, mask)
  f:write(string.format("%d %d %02X %06X\n", scr:frame_number(), sp:read_u16(0x1001F6),
    cpu.state["D0"].value & 0xFF, cpu.state["A1"].value & 0xFFFFFF)); f:flush()
  return data
end)
end
-- EXECLOG=file with EXECAT=addr,addr,... (hex, even): "frame area addr d0" each time one of those
-- instructions is fetched (opcode read tap; an address must not be read as data elsewhere).
if os.getenv("EXECLOG") then
  local ef = io.open(os.getenv("EXECLOG"), "w")
  EXEC_TAPS = {}
  for a in string.gmatch(os.getenv("EXECAT") or "", "(%x+)") do
    local ad = tonumber(a, 16)
    EXEC_TAPS[#EXEC_TAPS + 1] = sp:install_read_tap(ad, ad + 1, "exec" .. a, function(off, data, mask)
      ef:write(string.format("%d %d %06X %08X\n", scr:frame_number(), sp:read_u16(0x1001F6), ad,
        cpu.state["D0"].value)); ef:flush()
      return data
    end)
  end
end
-- OBJLOG=file: every 60 frames, "frame area code:sub ..." for every object in the task list
if os.getenv("OBJLOG") then
  local of = io.open(os.getenv("OBJLOG"), "w")
  OBJLOG_CB = emu.register_frame_done(function()
    local fr = scr:frame_number()
    if fr % 60 ~= 0 then return end
    local a, seen, out = sp:read_u16(0x102E6C + 4), {}, {}
    for _ = 1, 200 do
      if a == 0 or a == 0x2E6C or a == 0xFFFF then break end
      local k = string.format("%02X:%02X", sp:read_u16(0x100000 + a + 0x72) & 0xFF, sp:read_u16(0x100000 + a + 0x74) & 0xFF)
      if not seen[k] then seen[k] = true; out[#out + 1] = k end
      a = sp:read_u16(0x100000 + a + 4)
    end
    of:write(fr .. " " .. sp:read_u16(0x1001F6) .. " " .. table.concat(out, " ") .. "\n"); of:flush()
  end)
end
-- OBJDUMP=hex code, OBJDUMP_LOG=file: every 10 frames, "frame block hex(256 bytes)" of each object
-- with that character code (to find its fields, e.g. its health)
if os.getenv("OBJDUMP") then
  local want = tonumber(os.getenv("OBJDUMP"), 16)
  local df = io.open(os.getenv("OBJDUMP_LOG") or "objdump.txt", "w")
  OBJDUMP_CB = emu.register_frame_done(function()
    local fr = scr:frame_number()
    if fr % 10 ~= 0 then return end
    local a = sp:read_u16(0x102E6C + 4)
    for _ = 1, 200 do
      if a == 0 or a == 0x2E6C or a == 0xFFFF then break end
      if sp:read_u16(0x100000 + a + 0x72) == want then
        local t = {}
        for i = 0, 255 do t[#t + 1] = string.format("%02X", sp:read_u8(0x100000 + a + i)) end
        df:write(string.format("%d %06X %s\n", fr, 0x100000 + a, table.concat(t))); df:flush()
      end
      a = sp:read_u16(0x100000 + a + 4)
    end
  end)
end
-- PALDUMP=file, PALDUMP_AT=frame: write the 8 KB of palette RAM ($400000-$401FFF, 256 palettes of
-- 16 colours, big-endian words) once at that frame (to colour pictures drawn outside MAME)
if os.getenv("PALDUMP") then
  local at = tonumber(os.getenv("PALDUMP_AT") or "3000")
  PALDUMP_CB = emu.register_frame_done(function()
    if scr:frame_number() ~= at then return end
    local pf = io.open(os.getenv("PALDUMP"), "wb")
    for a = 0x400000, 0x401FFE, 2 do local w = sp:read_u16(a); pf:write(string.char(w >> 8, w & 0xFF)) end
    pf:close(); print("paldump at " .. at)
  end)
end
