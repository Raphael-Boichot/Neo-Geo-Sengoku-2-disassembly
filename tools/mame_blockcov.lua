-- Fast coverage: one breakpoint per traced instruction, switched off at its first hit, so that a run goes on at about full speed
-- instead of the 5 frames per second of a full trace. Needs -debug -debugger none.
-- Ported from the King of the Monsters 2 disassembly. Routines entered from EnemySpawnTable run with a type byte above the
-- address in PC: list these addresses with the byte as well (402A1D8 next to 02A1D8), as a plain breakpoint does not match them.
-- Environment: COVLIST (file with one hex address per line: the instructions of src/, and any other even address
-- to watch for code missed by the trace), COVOUT (addresses that ran, written every 1800 frames and at the end),
-- BASE (script to run, default tools/mame_force.lua).
local dbg, cpu = manager.machine.debugger, manager.machine.devices[":maincpu"]
local ids = {}
for l in io.lines(os.getenv("COVLIST")) do
  local a = tonumber(l, 16)
  local n = cpu.debug:bpset(a, "1", "")
  ids[n] = a
end
-- the action needs the number of its own breakpoint, known only once it is set: Lua reads the hits instead
local ran, count = {}, 0
local function save()
  local t = {}
  for a in pairs(ran) do t[#t + 1] = a end
  table.sort(t)
  local f = assert(io.open(os.getenv("COVOUT"), "w"))
  for _, a in ipairs(t) do f:write(string.format("%06X\n", a)) end
  f:close()
end
local byaddr = {}
for n, a in pairs(ids) do byaddr[a] = n end
local pc = cpu.state["CURPC"]
COV_PERIODIC = emu.register_periodic(function()
  if dbg.execution_state == "stop" then
    local a = pc.value & 0xFFFFFFFF
    if byaddr[a] then cpu.debug:bpclear(byaddr[a]); byaddr[a] = nil; ran[a & 0xFFFFFF] = true; count = count + 1 end
    dbg.execution_state = "run"
  end
end)
COV_STOP = emu.add_machine_stop_notifier(save)
print(#ids, "breakpoints")
dofile(os.getenv("BASE") or "tools/mame_force.lua")
local frames = 0
COV_FRAME = emu.register_frame_done(function() frames = frames + 1; if frames % 1800 == 0 then save() end end)
dbg.execution_state = "run"
