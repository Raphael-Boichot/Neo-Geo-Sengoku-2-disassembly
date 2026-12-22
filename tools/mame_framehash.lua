-- Frame hashes: one line "frame hash" every EVERY frames, to compare the moved build (make relocate) with the original.
-- env: HASHLOG = output file; LAST = last frame; EVERY = step (default 20);
--      PLAY = path of tools/mame_force.lua to play while hashing (with its own SAVE=1 UPS=n P2=1 SAVEAT=... variables)
local out = io.open(os.getenv("HASHLOG"), "w")
local last = tonumber(os.getenv("LAST") or "20000")
local every = tonumber(os.getenv("EVERY") or "20")
local n = 0
FRAMEHASH_SUB = emu.add_machine_frame_notifier(function()
  n = n + 1
  if n % every == 0 then
    local px = manager.machine.screens[":screen"]:pixels()
    local h = 5381
    for i = 1, #px - 3, 4 do h = (h * 33 + string.unpack("<I4", px, i)) & 0xFFFFFFFF end
    out:write(string.format("%d %08X\n", n, h))
  end
  if n >= last then out:close(); manager.machine:exit() end
end)
if os.getenv("PLAY") then dofile(os.getenv("PLAY")) end
