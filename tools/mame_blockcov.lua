-- Fast coverage: one breakpoint per traced instruction, switched off at its first hit, so that a run goes on at about full speed
-- instead of the 5 frames per second of a full trace. Needs -debug -debugger none.
-- Environment: COVLIST (file with one hex address per line: the instructions of src/p1.s, and any other even address
-- to watch for code missed by the trace), COVOUT (addresses that ran, written every 1800 frames and at the end),
-- BASE (script to run, default tools/mame_run.lua).
-- A game may call a routine with a type byte above its address (Sengoku 2: $402A1D8 for $02A1D8). A plain breakpoint does not match such a
-- PC: list the address with the byte as well. COVOUT holds the plain address.
-- MAME can load an autoboot script twice at the start: the second copy would set every breakpoint again and overwrite the results with an empty file
if COV_LOADED then return end
COV_LOADED = true
local dbg, cpu = manager.machine.debugger, manager.machine.devices[":maincpu"]
local ids, count_bp = {}, 0
for l in io.lines(os.getenv("COVLIST")) do
  local a = tonumber(l, 16)
  local n = cpu.debug:bpset(a, "1", "")
  ids[n] = a
  count_bp = count_bp + 1
end
-- the action needs the number of its own breakpoint, known only once it is set: Lua reads the hits instead
local ran, count = {}, 0
local function save()
  if count == 0 then return end      -- after a reset of the machine (a crash and the watchdog) MAME starts this script again: keep what ran before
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
    if not byaddr[a] then a = a & 0xFFFFFF end
    if byaddr[a] then cpu.debug:bpclear(byaddr[a]); byaddr[a] = nil; ran[a & 0xFFFFFF] = true; count = count + 1 end
    dbg.execution_state = "run"
  end
end)
COV_STOP = emu.add_machine_stop_notifier(save)
print(count_bp, "breakpoints")
dofile(os.getenv("BASE") or "tools/mame_run.lua")
local frames = 0
COV_FRAME = emu.register_frame_done(function() frames = frames + 1; if frames % 1800 == 0 then save() end end)
dbg.execution_state = "run"
