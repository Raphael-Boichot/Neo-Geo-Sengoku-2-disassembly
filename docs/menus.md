# Menus and screens that can be reached

What a player or an operator reaches in at least one mode, home (AES) or arcade (MVS). The order of the screens, with their
routines and lengths, is in [screens.md](screens.md). Tags: C = code read and seen in MAME, I = read in the code only.

| Screen | Mode | How to reach it | Code | Tag |
|---|---|---|---|---|
| Intro, title, ranking, two demo stages | both | wait | `Intro_Show`, `Demo_Start` | C |
| LEVEL SELECT: EASY, NORMAL, HARD, MVS | AES | Start on the title | `DifficultyMenu_Run` (`$030604`) | C |
| VS MODE and VS lines | AES | a [button code](codes.md) on the level select | `VsCommand_Step3`, `VsCommand_Done` | C |
| Load a saved game: YES, NO | AES | start with a card that holds a save ([memory card](memory_card.md)) | `CardLoad_Choose` (`$0312DE`) | C |
| How to play | both | after the start; any button skips it, a soft DIP turns it off | `HowToPlay_Run` (`$03124E`) | C |
| Choice of the form | both | D during play | `FormMenu_Run` (`$006422`) | C |
| Pause | AES | Select during play | `$0012F4`, `Pause_Text` | I |
| CONTINUE count | both | lose the last life; three continues for each player on AES | `Player_ContinueCount` (`$0070F0`) | I |
| Initials for the ranking | both | a high score at the last life | `Player_HiScoreAfterDeath` (`$007188`) | C |
| Save the game: YES, NO | AES | game over from area 2 on, with a card in | `CardSave_Choose` (`$0314E2`) | C |
| [Endings](endings.md) | both | beat the last boss | `Ending_Init` | C |

## Level select

The chosen line sets `bDifficulty` (`$1001A3`), which is 0 for level 1 of the arcade setting, from four bytes at `$04A33C`:

| Line | EASY | NORMAL | HARD | MVS |
|---|---|---|---|---|
| Arcade level | 1 | 3 | 7 | 4 |

NORMAL is the line first chosen. MVS is therefore between NORMAL and HARD, as the [manual](game_terms.md) says, and equal to the
arcade cartridge's default level.

## Soft DIP settings (MVS, in the system ROM's menu)

The game's own texts, from the header tables at `$000800` (Japan), `$0009AC` (USA) and `$000B58` (Europe); the variables are in
[ram.csv](../symbols/ram.csv).

| Setting | Choices | Read from |
|---|---|---|
| HERO | lives for each credit | `bSoftDipHero` (`$10FD88`) |
| DIFFICULTY | LEVEL 1 to 8 | `bSoftDipDifficulty` (`$10FD8A`) |
| BONUS | NO BONUS, SECOND BONUS, EVERY BONUS | `bSoftDipBonus` (`$10FD8B`) |
| BONUS RATE | 50000/100000, 60000/130000, 120000/190000 | `bSoftDipBonusRate` (`$10FD8C`) |
| DEMO SOUND | with, without | `bSoftDipDemoSound` (`$10FD8D`) |
| CREDIT | shown or not | `bSoftDipCredit` (`$10FD8E`) |
| HOW TO PLAY | with, without | `bSoftDipHowToPlay` (`$10FD8F`) |
| CONTINUE | without, with | `bSoftDipContinue` (`$10FD91`) |
