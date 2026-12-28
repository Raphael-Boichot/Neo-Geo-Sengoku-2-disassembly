# Names used by the game and its manual

The official names come from SNK's Japanese user's manual of the AES cartridge (NGH-040, 1993), told here in our own words; the
romanised readings are ours. The manual gives names, not addresses: matching them with our names is I, unless the game shows the name
itself. Where the manual and the code differ, the code is right.

## Title and story

| Manual | Reading and meaning | In this repository |
|---|---|---|
| 戦国伝承2 | Sengoku Denshō 2, "legends of the warring states" | Sengoku 2; the Japanese header says SENGOKU DENSHO 2 |
| 闇の君主 | yami no kunshu, the lord of darkness | Dark Monarch (`Monarch_*`, code `$2F`) |
| 巫女姫, 姫君 | miko-hime, himegimi: the shrine maiden princess who sees the future | the princess of the intro and the ending |
| 光の戦士 | hikari no senshi, warriors of light | the two players |
| 戦国時代 | the warring states era | stage 1 of the manual |
| 大戦時代 | the era of the world war | stage 2 |
| 現代 | the present day | stage 3; the manual keeps silent about a fourth one |

## Players and forms

| Manual | Reading | In this repository |
|---|---|---|
| クロード・ヤマモト | Claude Yamamoto | player 1, code `$02` |
| ジャック・ストーン | Jack Stone | player 2, code `$04` |
| 忍者 マイク・ウォルシュ | the ninja Mike Walsh | `Mike_*`, form 1 |
| 天狗 鴉天狗神 | the tengu, Karasu Tengu-shin (Crow Tengu God) | `Tengu_*`, form 2 |
| 忍犬 霧丸 | the ninja dog Kirimaru | `Kirimaru_*`, form 3 |

## Enemies

| Manual | Reading and meaning | In this repository |
|---|---|---|
| 傀儡武者 | kugutsu musha, puppet warrior | Puppet Warrior, codes `$08`, `$0A`, `$12`, `$21` |
| くのいち | kunoichi | `Kunoichi_*`, codes `$10`, `$23` |
| 忍妖僧 | nin-yōsō, a ninja in a monk's dress with a weighted chain | Ninka Monk (`Monk_*`, code `$07`) |
| 妖闘鬼小次郎 | yōtōki Kojirō | Kojiro (`Kojiro_*`, code `$0C`), area 1 boss |

The manual names no other enemy; Yoshitsune is named by the game's own texts.

## Attacks and orbs

What each one does in the code is in [special_moves.md](special_moves.md).

| Buttons | Hero | Ninja | Tengu | Kirimaru |
|---|---|---|---|---|
| A | 上段斬り high slash | punch | 上段振り high swing | 前足パンチ front-paw punch |
| B | 水平斬り level slash | kick | 突き thrust | kick |
| C, then A | jumping slash | 手刀斬り hand chop | jumping high swing | 回転アタック spin |
| C, then B | jumping slash | jump kick | 連続打ち rapid blows | 四本脚キック four-leg kick |
| B+C | - | 回転キック spin kick | 棍棒キック staff kick | ロケットアタック rocket attack |
| A+B+C held | 気砲 energy shot | 影使い shadow user | 棍棒投げ staff throw | 小犬 puppy |
| blue orb | wider attack | 手裏剣 throwing stars | 小天狗烈風 little tengu gale | 超音波 ultrasound |
| red orb (our "purple") | wider attack | 気砲炸裂 bursting energy shot | 神風 divine wind | 爆裂拳 exploding fist |
| yellow orb | 雷 lightning | 雷 | 雷 | 雷 |

## Controls and settings

| Manual | In the code |
|---|---|
| A+B: guard (防御), which also sends attacks back | the same; see `GoldenDemonOrb_Reflected` |
| D, then left or right, then any button: change of form; each form has its own time, which comes back slowly | the same: [time limits](special_moves.md#time-limits) |
| on horseback (騎馬戦): left and right move, A strikes forward, B backward, A+B guards; no jump, no change | the same |
| Select: pause | AES only ([mvs_aes.md](mvs_aes.md)) |
| level select EASY, NORMAL, HARD, MVS, the last one between NORMAL and HARD | the same: [levels 1, 3, 7 and 4](menus.md#level-select) |
| three continues for each player | the same, AES only |
| memory card: save at the game over, load after the level select | the same, from area 2 on ([memory_card.md](memory_card.md)) |
