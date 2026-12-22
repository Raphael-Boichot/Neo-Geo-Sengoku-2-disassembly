# Memory card (AES)

See also [MVS and AES paths](mvs_aes.md).

C, MAME with the AES flag forced.

- Game over: `$008832` waits until neither player is playing or on the continue screen, then the frame
  routine `$008748` checks the card (`$00609A`: REG_STATUS_B bits 4-5 clear, `$10DD76` = 1) and the
  area counter `$1001F6` (1-3: from the second area on). Then the SAVE screen `$0314BA` (YES / NO,
  cursor on NO, 9-second count; YES when the count ends with the cursor moved) and `$0060FC` writes
  through the system ROM call CARD (function 3, `BIOS_CRDF`).
- With a blank card the system ROM first shows MEMORY CARD NOT FORMATTED (A = YES); the card then holds
  "SENGOKU2 SAVE DATA" (NGH $0040). After the save the system ROM shows YOUR CARD IS STILL INSERTED.
- New game with that card: the LOAD screen (`$03124E`, `$0061C8` reads the directory) after the level
  select; YES resumes in the saved area (seen: the 1938 time warp, then the city of area 2, `$1001F6` = 1).
- Losing in the first area (`$1001F6` = 0) gives no SAVE screen (seen).
- Runs: a forced-AES bot run with the lives cheat until frame 35,000 (`POKES=1001AF=3 POKES_UNTIL=35000`)
  reaches the city; `tools/mame_state_run.lua` then answers the prompts from a state
  (`TAPS="200:P1 Left,800:P1 A"`).
