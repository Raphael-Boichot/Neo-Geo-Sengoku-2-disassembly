# Engrish: spelling mistakes in the game's own text

Every text string of the P ROM (`.ascii` in `src/p1.s`) was read word by word on 2026-12-15 (spell
checker on the English, then by eye). Addresses are P ROM addresses (the CPU view). The game's
font has no accents and no `Ñ`, so `CAMBIO`, `DECISION` or `TRAVES` without an accent are not counted
as mistakes. Where each text is shown: the screen named is inferred from the strings around it (I),
except where marked C (seen in MAME).

## English: misspellings

| Address | In the ROM | Correct | Where |
|---|---|---|---|
| `$04C1E7` | `FOWARD ATTACK` | FORWARD ATTACK | how-to-play screen, move list (I) |
| `$04C58D` | `AVOLD` | AVOID | how-to-play screen, move list (I) |
| `$04CB13` | `SNK HOME ENTERTAIMENT,INC` | SNK HOME ENTERTAINMENT, INC. | copyright line (I) |
| `$0029B5` | `THIS TASK IS ALREADY KILL!` | THIS TASK IS ALREADY KILLED! | task error message of the debug code, never shown in play (I) |

## English: grammar (Engrish proper)

| Address | In the ROM | Meaning |
|---|---|---|
| `$04AD38` | `A TIME OF SENGOKU, IT'S THE WEAK BECOMING THE VICTIMS OF THE STRONG.` | In the Sengoku era, the weak fell victim to the strong. (intro story, I) |
| `$0550E2` | `COUNT YOUR BLESSINGS THAT I BEAT YOU !` | You should be honoured that I beat you! |
| `$0029EB` | `TASK OVER !!` | task list full (debug message) |

## Spanish: misspellings

| Address | In the ROM | Correct |
|---|---|---|
| `$04BE1F` | `VENIDO A TRAVEZ DEL PASADO` | A TRAVES (a través) |
| `$054F84` | `ACCOMPANAD A ESTOS HOMBRES` | ACOMPANAD (acompañad) |
| `$05515F` | `DEBES SENTIRTE MUY HONROSO` | HONRADO (honroso means "honourable") |
| `$05533B` | `TU TE IRAS COMMIGO AL INFIERNO` | CONMIGO |
| `$055789` | `YOSHITSUNE ESTA PARA ENCAR ARTE!` | ENCARARTE |
| `$055973` | `DRAGON DE ELAGUA` | EL AGUA |
| `$055AD2` | `ECHAR ABAGO NUESTRO PLAN` | ABAJO |
| `$055CDA` | `NO PERMITIRE QUE ME DEROTES` | DERROTES |
| `$055D13` | `SIN HABER CONSEGUIPO TOPO` | CONSEGUIDO TODO |

`NO ES POSIBLE` (`$04C6F9`, the horse riding help) is correct Spanish, not a mistake.
