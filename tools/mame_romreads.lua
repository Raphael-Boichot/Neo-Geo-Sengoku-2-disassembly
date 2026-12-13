-- ROMREADS=<file>: every P ROM word the 68000 reads as data during the run, with the program counter of
-- the first reader: "address,pc,reads" (hex, hex, decimal), written when MAME stops. Used to type data
-- by its reader (palette loader, sprite map builder, text printer...) for the ROM map (tools/rom_map.py).
-- Opcode fetches do not go through the tap in MAME's 68000 core... unless they do: rom_map.py drops the
-- reads of traced instruction bytes anyway. PC is MAME's CURPC state at the time of the access (the
-- instruction doing the read, or a few bytes after it).
local path = os.getenv("ROMREADS")
if not path then return end
local cpu = manager.machine.devices[":maincpu"]
local space = cpu.spaces["program"]
local pcst = cpu.state["CURPC"]   -- the instruction being executed
local first, count = {}, {}
local function on_read(offset, data, mask)
  local a = offset & 0xFFFFE
  local c = count[a]
  if c then count[a] = c + 1 else count[a] = 1; first[a] = pcst.value end
  return data
end
ROM_TAP = nil
local function install()
  if ROM_TAP then ROM_TAP:remove() end
  ROM_TAP = space:install_read_tap(0x000000, 0x0FFFFF, "romreads", on_read)
end
install()
emu.register_frame_done(function() install() end)
ROMREADS_STOP = emu.add_machine_stop_notifier(function()
  local f = io.open(path, "w")
  local keys = {}
  for a in pairs(count) do keys[#keys + 1] = a end
  table.sort(keys)
  for _, a in ipairs(keys) do f:write(string.format("%06X,%06X,%d\n", a, first[a], count[a])) end
  f:close()
  print(string.format("romreads: %d words", #keys))
end)
