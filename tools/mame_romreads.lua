-- ROMREADS=<file>: every P ROM word the 68000 reads as data during the run, with the program counter of
-- the first reader: "address,pc,reads,size" (hex, hex, decimal, b if every read was a byte, else w), written when MAME stops. Used to type data
-- by its reader (tools/data_types.py). From the Sengoku 2 disassembly.
-- Opcode fetches do not go through the tap in MAME's 68000 core... unless they do: data_types.py drops the
-- reads of traced instruction bytes anyway. PC is MAME's CURPC state at the time of the access (the
-- instruction doing the read, or a few bytes after it).
-- BASE: script that plays (default tools/mame_battle.lua, with its settings).
local path = os.getenv("ROMREADS")
if ROMREADS_TAP_ONLY then             -- set by a script that plays by itself and loads this one
  if not path then return end
else
  assert(path, "ROMREADS=<file> is needed")
  dofile(os.getenv("BASE") or "tools/mame_battle.lua")
end
local cpu = manager.machine.devices[":maincpu"]
local space = cpu.spaces["program"]
local pcst = cpu.state["CURPC"]   -- the instruction being executed
local first, count, word = {}, {}, {}
local function on_read(offset, data, mask)
  local a = offset & 0xFFFFE
  if mask == 0xFFFF then word[a] = true end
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
  for _, a in ipairs(keys) do f:write(string.format("%06X,%06X,%d,%s\n", a, first[a], count[a], word[a] and "w" or "b")) end
  f:close()
  print(string.format("romreads: %d words", #keys))
end)
