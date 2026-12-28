; Sengoku 2 / Sengoku Denshou 2, sound program (040-m1.m1), Z80. Written by tools/gen_m1.py: do not edit, change m1/names.csv.
; "not referenced": code that nothing in the program reaches.
	org 0
; Reset [C] start of the program
Reset:
	di	; 0000
	jp Driver_Init	; 0001
	defb 000h,000h,000h,000h	; 0004
; Rst08_Wait [C] short wait after a chip address write
Rst08_Wait:
	jp loc_17A4	; 0008
	defb 000h,000h,000h,000h,000h	; 000B
; Rst10_Wait [C] wait after a chip data write
Rst10_Wait:
	jp loc_17A5	; 0010
	defb 000h,0e5h,01bh,000h,000h	; 0013
	jp Ym_WriteA	; 0018
	defb 0c9h,000h,000h,000h,000h	; 001B
	jp Ym_WriteB	; 0020
	defb 000h,000h,000h,000h,000h	; 0023
	jp SystemCommand	; 0028
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 002B
; Irq_Entry [C] YM2610 timer interrupt: runs the music
Irq_Entry:
	di	; 0038
	jp loc_2033	; 0039
	defb 000h,000h	; 003C
; DriverVersion [C] text: Ver 3.0 by MAKOTO.04/03/10 to SK
DriverVersion:
	defb 056h,065h,072h,020h,033h,02eh,030h,020h,062h,079h,020h,04dh,041h,04bh,04fh,054h	; 003E
	defb 04fh,02eh,030h,034h,02fh,030h,033h,02fh,031h,030h,020h,074h,06fh,020h,053h,04bh	; 004E
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 005E
; Nmi_Command [C] a byte from the 68000: $01, $03 and $10 act at once, $00 is ignored, the others go to the queue at $FE4A
Nmi_Command:
	push af	; 0066
	push bc	; 0067
	push de	; 0068
	push hl	; 0069
	in a,(000h)	; 006A
	ld b,a	; 006C
	cp 001h	; 006D
	jp z,loc_0C8E	; 006F
	cp 003h	; 0072
	jp z,loc_0C9C	; 0074
	cp 010h	; 0077
	jp z,loc_0CAA	; 0079
	or a	; 007C
	jp z,loc_0096	; 007D
	ld a,(0feb1h)	; 0080
	and 03fh	; 0083
	ld e,a	; 0085
	ld d,000h	; 0086
	ld hl,0fe4ah	; 0088
	add hl,de	; 008B
	ld (hl),b	; 008C
	ld hl,0feb1h	; 008D
	inc (hl)	; 0090
	ld a,b	; 0091
	out (00ch),a	; 0092
	out (000h),a	; 0094
loc_0096:
	pop hl	; 0096
	pop de	; 0097
	pop bc	; 0098
	pop af	; 0099
	retn	; 009A
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 009C
; Protection_Pointers [C] two addresses for the check at $1EEDC, which reads them at $00CC instead
Protection_Pointers:
	defb 088h,001h,095h,001h	; 00AC
; Driver_Init [C] clears the RAM, silences the chip, sets the timers, tests the ROM windows
Driver_Init:
	ld sp,0fffch	; 00B0
	im 1	; 00B3
	xor a	; 00B5
	ld (0feb5h),a	; 00B6
	ld (0f800h),a	; 00B9
	ld hl,0f800h	; 00BC
	ld de,0f801h	; 00BF
	ld bc,006b2h	; 00C2
	ldir	; 00C5
	dec a	; 00C7
	ld (0fe30h),a	; 00C8
	ld (0fe34h),a	; 00CB
	ld (0fe35h),a	; 00CE
	ld a,003h	; 00D1
	ld (0fe29h),a	; 00D3
	ld (0feb6h),a	; 00D6
	call Fm_AllOff	; 00D9
	call loc_0AF7	; 00DC
	call Ssg_AllOff	; 00DF
	ld de,02730h	; 00E2
	call Ym_WriteA	; 00E5
	ld de,01001h	; 00E8
	call Ym_WriteA	; 00EB
	ld de,01c00h	; 00EE
	call Ym_WriteA	; 00F1
	ld a,024h	; 00F4
	in a,(008h)	; 00F6
	ld a,009h	; 00F8
	in a,(00ah)	; 00FA
	ld hl,0f345h	; 00FC
	ld de,0c345h	; 00FF
	ld b,010h	; 0102
loc_0104:
	ld a,(de)	; 0104
	cpi	; 0105
	jr nz,loc_010A	; 0107
	inc de	; 0109
loc_010A:
	djnz loc_0104	; 010A
	ld a,l	; 010C
	xor e	; 010D
	ld (0feb3h),a	; 010E
	ld a,003h	; 0111
	call loc_2A8F	; 0113
	ld a,00ah	; 0116
	ld (0fe22h),a	; 0118
	call Protection_Jump	; 011B
	call Bank_SetDefault	; 011E
	call loc_177A	; 0121
	out (008h),a	; 0124
; Main_Loop [C] takes the next byte of the queue, then answers the 68000
Main_Loop:
	ei	; 0126
	ld a,(0feb1h)	; 0127
	ld b,a	; 012A
	ld a,(0feb0h)	; 012B
	cp b	; 012E
	jr z,Main_Loop	; 012F
	ld hl,0feb0h	; 0131
	inc (hl)	; 0134
	and 03fh	; 0135
	ld e,a	; 0137
	ld d,000h	; 0138
	ld hl,0fe4ah	; 013A
	add hl,de	; 013D
	ld a,(hl)	; 013E
	ld (hl),d	; 013F
	ld (0fe3dh),a	; 0140
	ld (0feb4h),a	; 0143
	call Command_Dispatch	; 0146
	ei	; 0149
	ld hl,0feb4h	; 014A
	ld a,(0feb7h)	; 014D
	or a	; 0150
	jr nz,loc_015F	; 0151
	ld a,(0feb5h)	; 0153
	or a	; 0156
	jr z,loc_015C	; 0157
	ld a,(0feb3h)	; 0159
loc_015C:
	add a,(hl)	; 015C
	jr loc_0169	; 015D
loc_015F:
	ld a,(0feb3h)	; 015F
	or a	; 0162
	ld a,(hl)	; 0163
	jr nz,loc_0169	; 0164
	ld a,(0feb7h)	; 0166
loc_0169:
	ld (0feb8h),a	; 0169
	ld (0fec0h),a	; 016C
	ld (0fed0h),a	; 016F
	ld (0fee0h),a	; 0172
	ld (0fef0h),a	; 0175
	call Reply_Count	; 0178
	ld a,(0fed0h)	; 017B
	out (00ch),a	; 017E
	jp Main_Loop	; 0180
; Protection_Jump [C] if the two ROM windows showed the same bytes, jumps into the ROM at $1EEDC through the window at $E000
Protection_Jump:
	ld a,(0feb3h)	; 0183
	or a	; 0186
	ret nz	; 0187
	dec c	; 0188
	ld a,01eh	; 0189
	in a,(009h)	; 018B
	ld hl,00edch	; 018D
	ld de,0e000h	; 0190
	add hl,de	; 0193
	jp (hl)	; 0194
; Protection_Unreached [C] would keep the result of the check at $FEB3; the check jumps to $3532 instead (docs/music.md)
Protection_Unreached:
	sbc hl,de	; 0195 not referenced
	ld a,l	; 0197 not referenced
	or h	; 0198 not referenced
	ld (0feb3h),a	; 0199 not referenced
	ret	; 019C not referenced
; Bank_SetDefault [C] the four ROM windows in their first position
Bank_SetDefault:
	ld a,01eh	; 019D
	in a,(008h)	; 019F
	ld a,00eh	; 01A1
	in a,(009h)	; 01A3
	ld a,006h	; 01A5
	in a,(00ah)	; 01A7
	ld a,002h	; 01A9
	in a,(00bh)	; 01AB
	ret	; 01AD
; Command_Dispatch [C] reads the kind of the code in CommandKinds
Command_Dispatch:
	ld e,a	; 01AE
	ld d,000h	; 01AF
	ld hl,ReplyTable	; 01B1
	add hl,de	; 01B4
	ld a,(hl)	; 01B5
	ld (0feb7h),a	; 01B6
	ld hl,CommandKinds	; 01B9
	add hl,de	; 01BC
	ld a,(hl)	; 01BD
	ld (0fe3fh),a	; 01BE
	or a	; 01C1
	ret z	; 01C2
	dec a	; 01C3
	jp z,SystemCommand	; 01C4
	dec a	; 01C7
	jp z,loc_01DF	; 01C8
	dec a	; 01CB
	jp z,PlayEffectSingle	; 01CC
	dec a	; 01CF
	jp z,PlayVoiceB	; 01D0
	dec a	; 01D3
	jp z,PlaySsgEffect	; 01D4
loc_01D7:
	xor a	; 01D7
	ld (0fe3fh),a	; 01D8
	ld (0fe3dh),a	; 01DB
	ret	; 01DE
loc_01DF:
	xor a	; 01DF
	ld (0fe27h),a	; 01E0
	jp PlayMusic	; 01E3
; Reply_Count [C] 16-bit count of the answers, by steps of 2, at $FEB6 and $FEB5
Reply_Count:
	ld hl,0feb6h	; 01E6
	ld a,(hl)	; 01E9
	add a,002h	; 01EA
	ld (hl),a	; 01EC
	dec hl	; 01ED
	ld a,000h	; 01EE
	adc a,000h	; 01F0
	ld (hl),a	; 01F2
	ret	; 01F3
; Queue_WaitByte [C] answers the first byte, then waits for the second byte of a two-byte code
Queue_WaitByte:
	ld hl,0feb4h	; 01F4
	ld a,(0feb7h)	; 01F7
	or a	; 01FA
	jr nz,loc_0209	; 01FB
	ld a,(0feb5h)	; 01FD
	or a	; 0200
	jr z,loc_0206	; 0201
	ld a,(0feb3h)	; 0203
loc_0206:
	add a,(hl)	; 0206
	jr loc_0213	; 0207
loc_0209:
	ld a,(0feb3h)	; 0209
	or a	; 020C
	ld a,(hl)	; 020D
	jr nz,loc_0213	; 020E
	ld a,(0feb7h)	; 0210
loc_0213:
	ld (0feb8h),a	; 0213
	ld (0fec0h),a	; 0216
	ld (0fed0h),a	; 0219
	ld (0fee0h),a	; 021C
	ld (0fef0h),a	; 021F
	call Reply_Count	; 0222
	ld a,(0feb8h)	; 0225
	out (00ch),a	; 0228
loc_022A:
	ld a,(0feb1h)	; 022A
	ld b,a	; 022D
	ld a,(0feb0h)	; 022E
	cp b	; 0231
	jr z,loc_022A	; 0232
	ld hl,0feb0h	; 0234
	inc (hl)	; 0237
	and 03fh	; 0238
	ld d,000h	; 023A
	ld e,a	; 023C
	ld hl,0fe4ah	; 023D
	add hl,de	; 0240
	ld a,(hl)	; 0241
	ld (hl),d	; 0242
	ld (0fe3dh),a	; 0243
	ld (0feb4h),a	; 0246
	ld e,a	; 0249
	ld d,000h	; 024A
	ld hl,ReplyTable	; 024C
	add hl,de	; 024F
	ld a,(hl)	; 0250
	ld (0feb7h),a	; 0251
	ld hl,0feb4h	; 0254
	ld a,(0feb7h)	; 0257
	or a	; 025A
	jr nz,loc_0269	; 025B
	ld a,(0feb5h)	; 025D
	or a	; 0260
	jr z,loc_0266	; 0261
	ld a,(0feb3h)	; 0263
loc_0266:
	add a,(hl)	; 0266
	jr loc_0273	; 0267
loc_0269:
	ld a,(0feb3h)	; 0269
	or a	; 026C
	ld a,(hl)	; 026D
	jr nz,loc_0273	; 026E
	ld a,(0feb7h)	; 0270
loc_0273:
	ld (0feb8h),a	; 0273
	ld (0fec0h),a	; 0276
	ld (0fed0h),a	; 0279
	ld (0fee0h),a	; 027C
	ld (0fef0h),a	; 027F
	call Reply_Count	; 0282
	ld a,(0fed0h)	; 0285
	out (00ch),a	; 0288
	ld a,e	; 028A
	ret	; 028B
; PlayEffectSingle [C] codes $C0 to $F9: ADPCM-A effect
PlayEffectSingle:
	di	; 028C
	ld a,(0fe3dh)	; 028D
	ld (0fe3eh),a	; 0290
	call loc_0410	; 0293
; PlayEffectBank18 [C] A = number in EffectBank18
PlayEffectBank18:
	ld e,a	; 0296
	ex af,af'	; 0297
	ld a,e	; 0298
	ex af,af'	; 0299
	push bc	; 029A
	ld a,(OverrideCode)	; 029B
	ld b,a	; 029E
	ld a,(0fe3eh)	; 029F
	cp b	; 02A2
	pop bc	; 02A3
	jr z,loc_02AB	; 02A4
	ld a,(0fe35h)	; 02A6
	or a	; 02A9
	ret nz	; 02AA
loc_02AB:
	ld a,e	; 02AB
	cp 0f0h	; 02AC
	jp nc,PlayEffectSequence	; 02AE
	call EffectBank18_Get	; 02B1
	xor a	; 02B4
	ld (0feb2h),a	; 02B5
	call EffectChannel_Find	; 02B8
	ret c	; 02BB
	jp loc_02DB	; 02BC
; PlayEffectBank1A [C] A = number in EffectBank1A
PlayEffectBank1A:
	ld e,a	; 02BF
	ex af,af'	; 02C0
	ld a,e	; 02C1
	ex af,af'	; 02C2
	push bc	; 02C3
	ld a,(OverrideCode)	; 02C4
	ld b,a	; 02C7
	ld a,(0fe3eh)	; 02C8
	cp b	; 02CB
	pop bc	; 02CC
	jr z,loc_02D4	; 02CD
	ld a,(0fe35h)	; 02CF
	or a	; 02D2
	ret nz	; 02D3
loc_02D4:
	call EffectBank1A_Get	; 02D4
	call EffectChannel_Find	; 02D7
	ret c	; 02DA
loc_02DB:
	sub 008h	; 02DB
	ld c,a	; 02DD
	ld b,008h	; 02DE
	add a,b	; 02E0
	ld d,a	; 02E1
	ld e,(ix+10)	; 02E2
	call Ym_WriteB	; 02E5
	ld a,c	; 02E8
loc_02E9:
	ld hl,ChannelBits	; 02E9
	ld e,a	; 02EC
	ld d,000h	; 02ED
	add hl,de	; 02EF
	ld e,(hl)	; 02F0
	ld b,e	; 02F1
	ex af,af'	; 02F2
	ld a,080h	; 02F3
	or e	; 02F5
	ld d,000h	; 02F6
	ld e,a	; 02F8
	call Ym_WriteB	; 02F9
	ex af,af'	; 02FC
	ld d,01ch	; 02FD
	ld e,b	; 02FF
	call Ym_WriteA	; 0300
	ld de,01c00h	; 0303
	call Ym_WriteA	; 0306
	ld c,a	; 0309
	call loc_0400	; 030A
	ld a,(ix+5)	; 030D
	ld (hl),a	; 0310
	or a	; 0311
	jr z,loc_033C	; 0312
	ld a,c	; 0314
	push bc	; 0315
	inc hl	; 0316
	ld e,(ix+6)	; 0317
	ld (hl),e	; 031A
	inc hl	; 031B
	ld e,(ix+7)	; 031C
	ld (hl),e	; 031F
	inc hl	; 0320
	ld c,(ix+8)	; 0321
	ld (hl),c	; 0324
	inc hl	; 0325
	ld b,(ix+9)	; 0326
	ld (hl),b	; 0329
	inc hl	; 032A
	ld e,(ix+3)	; 032B
	ld (hl),e	; 032E
	inc hl	; 032F
	ld e,(ix+4)	; 0330
	ld (hl),e	; 0333
	ld l,(ix+1)	; 0334
	ld h,(ix+2)	; 0337
	jr loc_034A	; 033A
loc_033C:
	ld a,c	; 033C
	push bc	; 033D
	ld l,(ix+1)	; 033E
	ld h,(ix+2)	; 0341
	ld c,(ix+3)	; 0344
	ld b,(ix+4)	; 0347
loc_034A:
	call AdpcmA_SetAddresses	; 034A
	ld a,(0fe2ch)	; 034D
	or a	; 0350
	jr nz,loc_0359	; 0351
	ld de,0013fh	; 0353
	call Ym_WriteB	; 0356
loc_0359:
	pop bc	; 0359
	ld d,000h	; 035A
	ld e,b	; 035C
	call Ym_WriteB	; 035D
	ret	; 0360
; AdpcmA_SetAddresses [C] start and end registers of one channel
AdpcmA_SetAddresses:
	ld e,010h	; 0361
	add a,e	; 0363
	ld d,a	; 0364
	ld e,l	; 0365
	call Ym_WriteB	; 0366
	add a,008h	; 0369
	ld d,a	; 036B
	ld e,h	; 036C
	call Ym_WriteB	; 036D
	add a,008h	; 0370
	ld d,a	; 0372
	ld e,c	; 0373
	call Ym_WriteB	; 0374
	add a,008h	; 0377
	ld d,a	; 0379
	ld e,b	; 037A
	call Ym_WriteB	; 037B
	ret	; 037E
	di	; 037F not referenced
	sub 008h	; 0380 not referenced
	ld b,a	; 0382 not referenced
loc_0383:
	di	; 0383
	ld a,b	; 0384
	ld hl,ChannelBits	; 0385
	ld e,b	; 0388
	ld d,000h	; 0389
	add hl,de	; 038B
	ld c,(hl)	; 038C
	ld d,01ch	; 038D
	ld e,c	; 038F
	call Ym_WriteA	; 0390
	ld de,01c00h	; 0393
	call Ym_WriteA	; 0396
	push bc	; 0399
	call loc_0400	; 039A
	xor a	; 039D
	or (hl)	; 039E
	jr z,loc_03D4	; 039F
	ld a,0ffh	; 03A1
	cp (hl)	; 03A3
	jr z,loc_03A9	; 03A4
	dec (hl)	; 03A6
	jr z,loc_03BE	; 03A7
loc_03A9:
	ld a,b	; 03A9
	inc hl	; 03AA
	ld e,(hl)	; 03AB
	inc hl	; 03AC
	ld d,(hl)	; 03AD
	inc hl	; 03AE
	ld c,(hl)	; 03AF
	inc hl	; 03B0
	ld b,(hl)	; 03B1
loc_03B2:
	ex de,hl	; 03B2
	call AdpcmA_SetAddresses	; 03B3
	pop bc	; 03B6
	ld d,000h	; 03B7
	ld e,c	; 03B9
	call Ym_WriteB	; 03BA
	ret	; 03BD
loc_03BE:
	ld a,b	; 03BE
	inc hl	; 03BF
	inc hl	; 03C0
	inc hl	; 03C1
	ld e,(hl)	; 03C2
	inc hl	; 03C3
	ld d,(hl)	; 03C4
	inc hl	; 03C5
	ld c,(hl)	; 03C6
	inc hl	; 03C7
	ld b,(hl)	; 03C8
	inc de	; 03C9
	ld l,e	; 03CA
	ld h,d	; 03CB
	or a	; 03CC
	sbc hl,bc	; 03CD
	jr z,loc_03B2	; 03CF
	jp m,loc_03B2	; 03D1
loc_03D4:
	pop bc	; 03D4
	call loc_03D9	; 03D5
	ret	; 03D8
loc_03D9:
	ld a,b	; 03D9
	call EffectSlot_Get	; 03DA
	ret c	; 03DD
	ld (ix+0),000h	; 03DE
	ld (ix+2),000h	; 03E2
	ret	; 03E6
; EffectSlot_Get [C] IX = state of effect channel A
EffectSlot_Get:
	push de	; 03E7
	sub 003h	; 03E8
	jr c,loc_03FE	; 03EA
	ld l,a	; 03EC
	ld h,000h	; 03ED
	ld e,a	; 03EF
	ld d,h	; 03F0
	add hl,hl	; 03F1
	add hl,hl	; 03F2
	add hl,hl	; 03F3
	add hl,de	; 03F4
	add hl,de	; 03F5
	ld de,0fbech	; 03F6
	add hl,de	; 03F9
	push hl	; 03FA
	pop ix	; 03FB
	or a	; 03FD
loc_03FE:
	pop de	; 03FE
	ret	; 03FF
loc_0400:
	push bc	; 0400
	ld b,a	; 0401
	add a,a	; 0402
	add a,a	; 0403
	add a,b	; 0404
	add a,b	; 0405
	add a,b	; 0406
	ld e,a	; 0407
	ld d,000h	; 0408
	ld hl,0fc0ah	; 040A
	add hl,de	; 040D
	pop bc	; 040E
	ret	; 040F
loc_0410:
	sub 0c0h	; 0410
	ld e,a	; 0412
	ld d,000h	; 0413
	ld hl,EffectNumbers	; 0415
	add hl,de	; 0418
	ld a,(hl)	; 0419
	ret	; 041A
; EffectBank18_Get [C] E = number: IX = record of EffectBank18
EffectBank18_Get:
	push de	; 041B
	ld l,e	; 041C
	ld h,000h	; 041D
	ld d,h	; 041F
	add hl,hl	; 0420
	add hl,hl	; 0421
	add hl,hl	; 0422
	add hl,de	; 0423
	add hl,de	; 0424
	add hl,de	; 0425
	ld de,EffectBank18	; 0426
	add hl,de	; 0429
	push hl	; 042A
	pop ix	; 042B
	pop de	; 042D
	ret	; 042E
; EffectBank1A_Get [C] E = number: IX = record of EffectBank1A
EffectBank1A_Get:
	push de	; 042F
	ld l,e	; 0430
	ld h,000h	; 0431
	ld d,h	; 0433
	add hl,hl	; 0434
	add hl,hl	; 0435
	add hl,hl	; 0436
	add hl,de	; 0437
	add hl,de	; 0438
	add hl,de	; 0439
	ld de,EffectBank1A	; 043A
	add hl,de	; 043D
	push hl	; 043E
	pop ix	; 043F
	pop de	; 0441
	ret	; 0442
; EffectChannel_Find [C] free channel among 4 to 6, else one with a lower priority; carry = none
EffectChannel_Find:
	push iy	; 0443
	ld iy,0fbech	; 0445
	ld de,0000ah	; 0449
	ld bc,0030bh	; 044C
loc_044F:
	ld a,(iy+0)	; 044F
	or a	; 0452
	jr nz,loc_045B	; 0453
	ld a,(iy+7)	; 0455
	or a	; 0458
	jr z,loc_048C	; 0459
loc_045B:
	add iy,de	; 045B
	inc c	; 045D
	djnz loc_044F	; 045E
	ld iy,0fbech	; 0460
	ld bc,0030bh	; 0464
loc_0467:
	ld a,(iy+0)	; 0467
	or a	; 046A
	jr z,loc_0475	; 046B
	ld a,(iy+2)	; 046D
	cp (ix+0)	; 0470
	jr c,loc_0483	; 0473
loc_0475:
	ld a,(iy+7)	; 0475
	or a	; 0478
	jr z,loc_048C	; 0479
	ld a,(iy+8)	; 047B
	cp (ix+0)	; 047E
	jr nc,loc_048C	; 0481
loc_0483:
	add iy,de	; 0483
	inc c	; 0485
	djnz loc_0467	; 0486
	pop iy	; 0488
	scf	; 048A
	ret	; 048B
loc_048C:
	ld (iy+7),000h	; 048C
	ld (iy+8),000h	; 0490
	ld a,(0feb2h)	; 0494
	ld (iy+9),a	; 0497
	ld (iy+0),0ffh	; 049A
	ld a,(ix+0)	; 049E
	ld (iy+2),a	; 04A1
	ex af,af'	; 04A4
	ld (iy+1),a	; 04A5
	ex af,af'	; 04A8
	ld a,c	; 04A9
	pop iy	; 04AA
	or a	; 04AC
	ret	; 04AD
; PlayEffectSequence [C] codes whose number is $F0 or more: small sequence instead of one sample
PlayEffectSequence:
	sub 0f0h	; 04AE
	ld e,a	; 04B0
	ld d,000h	; 04B1
	ld hl,EffectSequenceTable	; 04B3
	add hl,de	; 04B6
	add hl,de	; 04B7
	ld e,(hl)	; 04B8
	inc hl	; 04B9
	ld h,(hl)	; 04BA
	ld l,e	; 04BB
	push hl	; 04BC
	pop ix	; 04BD
	ld a,(0fe35h)	; 04BF
	or a	; 04C2
	ret nz	; 04C3
	call loc_052E	; 04C4
	ret c	; 04C7
	cp 00bh	; 04C8
	jr z,loc_04D4	; 04CA
	cp 00ch	; 04CC
	jr z,loc_04E6	; 04CE
	cp 00dh	; 04D0
	jr z,loc_04F8	; 04D2
loc_04D4:
	ld iy,0fdech	; 04D4
	ld hl,0f947h	; 04D8
	ld (hl),000h	; 04DB
	ld hl,0fa77h	; 04DD
	ld (hl),000h	; 04E0
	ld a,00bh	; 04E2
	jr loc_0508	; 04E4
loc_04E6:
	ld iy,0fdfch	; 04E6
	ld hl,0f937h	; 04EA
	ld (hl),000h	; 04ED
	ld hl,0fa67h	; 04EF
	ld (hl),000h	; 04F2
	ld a,00ch	; 04F4
	jr loc_0508	; 04F6
loc_04F8:
	ld iy,0fe0ch	; 04F8
	ld hl,0f917h	; 04FC
	ld (hl),000h	; 04FF
	ld hl,0fa47h	; 0501
	ld (hl),000h	; 0504
	ld a,00dh	; 0506
loc_0508:
	ld b,007h	; 0508
	call loc_2A6B	; 050A
	ld (iy+0),000h	; 050D
	ld a,(ix+3)	; 0511
	or 0c0h	; 0514
	ld (iy+1),a	; 0516
	ld l,(ix+1)	; 0519
	ld h,(ix+2)	; 051C
	ld (iy+9),l	; 051F
	ld (iy+10),h	; 0522
	ld (iy+11),l	; 0525
	ld (iy+12),h	; 0528
	ret	; 052B
	pop af	; 052C not referenced
	ret	; 052D not referenced
loc_052E:
	push iy	; 052E
	ld iy,0fbech	; 0530
	ld de,0000ah	; 0534
	ld bc,0030bh	; 0537
loc_053A:
	ld a,(iy+0)	; 053A
	or a	; 053D
	jr nz,loc_0546	; 053E
	ld a,(iy+7)	; 0540
	or a	; 0543
	jr z,loc_0577	; 0544
loc_0546:
	add iy,de	; 0546
	inc c	; 0548
	djnz loc_053A	; 0549
	ld iy,0fbech	; 054B
	ld bc,0030bh	; 054F
loc_0552:
	ld a,(iy+0)	; 0552
	or a	; 0555
	jr z,loc_0560	; 0556
	ld a,(iy+2)	; 0558
	cp (ix+0)	; 055B
	jr c,loc_056E	; 055E
loc_0560:
	ld a,(iy+7)	; 0560
	or a	; 0563
	jr z,loc_0577	; 0564
	ld a,(iy+8)	; 0566
	cp (ix+0)	; 0569
	jr nc,loc_0577	; 056C
loc_056E:
	add iy,de	; 056E
	inc c	; 0570
	djnz loc_0552	; 0571
	pop iy	; 0573
	scf	; 0575
	ret	; 0576
loc_0577:
	ld (iy+7),0ffh	; 0577
	ld a,(ix+0)	; 057B
	ld (iy+8),a	; 057E
	ld (iy+0),000h	; 0581
	push af	; 0585
	ld a,(0fe3dh)	; 0586
	ld (iy+1),a	; 0589
	pop af	; 058C
	ld (iy+2),000h	; 058D
	ld a,c	; 0591
	pop iy	; 0592
	or a	; 0594
	ret	; 0595
; PlayVoiceB [C] codes $87 to $98: ADPCM-B sample
PlayVoiceB:
	di	; 0596
	ld a,(0fe3dh)	; 0597
	ld (0fe3eh),a	; 059A
	call loc_0895	; 059D
loc_05A0:
	cp 0f0h	; 05A0
	jp nc,loc_090A	; 05A2
	call VoiceBank19_Get	; 05A5
	ld iy,0fcd3h	; 05A8
	ld (iy+9),000h	; 05AC
	jr loc_05BD	; 05B0
loc_05B2:
	call loc_087E	; 05B2
	ld iy,0fcd3h	; 05B5
	ld (iy+9),001h	; 05B9
loc_05BD:
	ld e,a	; 05BD
	push bc	; 05BE
	xor a	; 05BF
	ld (0fe44h),a	; 05C0
	ld a,(OverrideCode)	; 05C3
	ld b,a	; 05C6
	ld a,(0fe3eh)	; 05C7
	cp b	; 05CA
	pop bc	; 05CB
	jr z,loc_05D5	; 05CC
	ld a,(0fe35h)	; 05CE
	or a	; 05D1
	ret nz	; 05D2
	jr loc_05DA	; 05D3
loc_05D5:
	ld a,003h	; 05D5
	ld (0fe44h),a	; 05D7
loc_05DA:
	ld a,(iy+0)	; 05DA
	or a	; 05DD
	jr z,loc_05E7	; 05DE
	ld a,(iy+2)	; 05E0
	cp (ix+0)	; 05E3
	ret c	; 05E6
loc_05E7:
	ld a,(0fc38h)	; 05E7
	or a	; 05EA
	jr z,loc_05F4	; 05EB
	ld a,(0fc39h)	; 05ED
	cp (ix+0)	; 05F0
	ret c	; 05F3
loc_05F4:
	xor a	; 05F4
	ld (0fc38h),a	; 05F5
	ld a,e	; 05F8
	ld (iy+1),a	; 05F9
	ld a,0ffh	; 05FC
	ld (0fe33h),a	; 05FE
	xor a	; 0601
	ld (0fc41h),a	; 0602
	ld (iy+0),0ffh	; 0605
	ld a,(ix+0)	; 0609
	ld (iy+2),a	; 060C
	ld iy,0fc83h	; 060F
	ld d,011h	; 0613
	ld a,(ix+14)	; 0615
	and 030h	; 0618
	rlca	; 061A
	rlca	; 061B
	ld e,a	; 061C
	ld (iy+1),e	; 061D
	call Ym_WriteA	; 0620
	ld d,01bh	; 0623
	ld e,(ix+12)	; 0625
	ld (iy+11),e	; 0628
	call Ym_WriteA	; 062B
	ld b,e	; 062E
	call loc_08AB	; 062F
	call loc_1DF8	; 0632
	call loc_1F8B	; 0635
	ld l,(ix+10)	; 0638
	ld h,(ix+11)	; 063B
	push af	; 063E
	ld de,01001h	; 063F
	call Ym_WriteA	; 0642
	pop af	; 0645
	ld de,01c80h	; 0646
	call Ym_WriteA	; 0649
	ld de,01c00h	; 064C
	ld (iy+12),e	; 064F
	call Ym_WriteA	; 0652
	ld de,01000h	; 0655
	ld (iy+0),e	; 0658
	call Ym_WriteA	; 065B
	ld d,019h	; 065E
	ld e,l	; 0660
	ld (iy+9),e	; 0661
	call Ym_WriteA	; 0664
	ld d,01ah	; 0667
	ld e,h	; 0669
	ld (iy+10),e	; 066A
	call Ym_WriteA	; 066D
	ld (0fa8ah),hl	; 0670
	ld d,012h	; 0673
	ld l,(ix+1)	; 0675
	ld (iy+2),l	; 0678
	ld e,l	; 067B
	call Ym_WriteA	; 067C
	ld d,013h	; 067F
	ld h,(ix+2)	; 0681
	ld (iy+3),h	; 0684
	ld e,h	; 0687
	call Ym_WriteA	; 0688
	ld d,014h	; 068B
	ld c,(ix+3)	; 068D
	ld (iy+4),c	; 0690
	ld e,c	; 0693
	call Ym_WriteA	; 0694
	ld d,015h	; 0697
	ld b,(ix+4)	; 0699
	ld (iy+5),b	; 069C
	ld e,b	; 069F
	call Ym_WriteA	; 06A0
	ld (0fc46h),bc	; 06A3
	ld a,(ix+5)	; 06A7
	or a	; 06AA
	jr z,loc_06C7	; 06AB
	ld (0fc41h),a	; 06AD
	ld e,(ix+6)	; 06B0
	ld d,(ix+7)	; 06B3
	ld (0fc42h),de	; 06B6
	ld c,(ix+8)	; 06BA
	ld b,(ix+9)	; 06BD
	ld (0fc44h),bc	; 06C0
	call loc_083E	; 06C4
loc_06C7:
	ld de,01080h	; 06C7
	ld (iy+0),e	; 06CA
	call Ym_WriteA	; 06CD
	ret	; 06D0
loc_06D1:
	ld de,01100h	; 06D1
	call Ym_WriteA	; 06D4
	ld de,01400h	; 06D7
	call Ym_WriteA	; 06DA
	ld de,01500h	; 06DD
	call Ym_WriteA	; 06E0
	push af	; 06E3
	ld de,01001h	; 06E4
	call Ym_WriteA	; 06E7
	pop af	; 06EA
	ld de,01c80h	; 06EB
	call Ym_WriteA	; 06EE
	ld de,01c00h	; 06F1
	ld (iy+12),e	; 06F4
	call Ym_WriteA	; 06F7
	ld de,01000h	; 06FA
	ld (iy+0),e	; 06FD
	call Ym_WriteA	; 0700
	ld d,019h	; 0703
	ld e,l	; 0705
	ld (iy+9),e	; 0706
	call Ym_WriteA	; 0709
	ld d,01ah	; 070C
	ld e,h	; 070E
	ld (iy+10),e	; 070F
	call Ym_WriteA	; 0712
	ld (0fa8ah),hl	; 0715
	ld d,012h	; 0718
	ld l,(ix+1)	; 071A
	ld (iy+2),l	; 071D
	ld e,l	; 0720
	call Ym_WriteA	; 0721
	ld d,013h	; 0724
	ld h,(ix+2)	; 0726
	ld (iy+3),h	; 0729
	ld e,h	; 072C
	call Ym_WriteA	; 072D
	ld d,014h	; 0730
	ld c,(ix+3)	; 0732
	ld (iy+4),c	; 0735
	ld e,c	; 0738
	call Ym_WriteA	; 0739
	ld d,015h	; 073C
	ld b,(ix+4)	; 073E
	ld (iy+5),b	; 0741
	ld e,b	; 0744
	call Ym_WriteA	; 0745
	ld (0fc46h),bc	; 0748
	ld a,(ix+5)	; 074C
	or a	; 074F
	jr z,loc_076C	; 0750
	ld (0fc41h),a	; 0752
	ld e,(ix+6)	; 0755
	ld d,(ix+7)	; 0758
	ld (0fc42h),de	; 075B
	ld c,(ix+8)	; 075F
	ld b,(ix+9)	; 0762
	ld (0fc44h),bc	; 0765
	call loc_083E	; 0769
loc_076C:
	ld a,(0fc3bh)	; 076C
	or a	; 076F
	jr z,loc_077A	; 0770
	ld a,(0fa89h)	; 0772
	or a	; 0775
	jr nz,loc_0788	; 0776
	jr loc_0780	; 0778
loc_077A:
	ld a,(0fa88h)	; 077A
	or a	; 077D
	jr nz,loc_0788	; 077E
loc_0780:
	ld d,01bh	; 0780
	ld e,(iy+11)	; 0782
	call Ym_WriteA	; 0785
loc_0788:
	ld de,01080h	; 0788
	ld (iy+0),e	; 078B
	call Ym_WriteA	; 078E
	ret	; 0791
loc_0792:
	ld (0fa8ah),hl	; 0792
	ld a,(0fc3bh)	; 0795
	or a	; 0798
	jr z,loc_07A3	; 0799
	ld a,(0fa89h)	; 079B
	or a	; 079E
	jr nz,loc_07B1	; 079F
	jr loc_07A9	; 07A1
loc_07A3:
	ld a,(0fa88h)	; 07A3
	or a	; 07A6
	jr nz,loc_07B1	; 07A7
loc_07A9:
	ld d,01bh	; 07A9
	ld e,(iy+11)	; 07AB
	call Ym_WriteA	; 07AE
loc_07B1:
	ld d,019h	; 07B1
	ld e,l	; 07B3
	ld (iy+9),e	; 07B4
	call Ym_WriteA	; 07B7
	ld d,01ah	; 07BA
	ld e,h	; 07BC
	ld (iy+10),e	; 07BD
	call Ym_WriteA	; 07C0
	ret	; 07C3
; AdpcmB_End [C] end of an ADPCM-B sample: repeat or stop
AdpcmB_End:
	di	; 07C4
	push iy	; 07C5
	ld a,(0fc41h)	; 07C7
	or a	; 07CA
	jr z,loc_07FD	; 07CB
	cp 0ffh	; 07CD
	jr z,loc_07D8	; 07CF
	dec a	; 07D1
	ld (0fc41h),a	; 07D2
	or a	; 07D5
	jr z,loc_082B	; 07D6
loc_07D8:
	ld hl,(0fc42h)	; 07D8
	ld bc,(0fc44h)	; 07DB
loc_07DF:
	ld de,01000h	; 07DF
	call Ym_WriteA	; 07E2
	ld de,01c80h	; 07E5
	call Ym_WriteA	; 07E8
	ld de,01c00h	; 07EB
	call Ym_WriteA	; 07EE
	call loc_083E	; 07F1
	ld de,01080h	; 07F4
	call Ym_WriteA	; 07F7
	pop iy	; 07FA
	ret	; 07FC
loc_07FD:
	ld de,01000h	; 07FD
	call Ym_WriteA	; 0800
	ld iy,0fcd3h	; 0803
	ld (iy+0),000h	; 0807
	ld a,(0fc38h)	; 080B
	or a	; 080E
	jr nz,loc_081C	; 080F
	ld a,(0fe33h)	; 0811
	or a	; 0814
	call nz,loc_081F	; 0815
	xor a	; 0818
	ld (0fe33h),a	; 0819
loc_081C:
	pop iy	; 081C
	ret	; 081E
loc_081F:
	ld hl,0faa4h	; 081F
	ld de,0fa8ah	; 0822
	ld bc,0001ah	; 0825
	ldir	; 0828
	ret	; 082A
loc_082B:
	ld hl,(0fc44h)	; 082B
	inc hl	; 082E
	ld d,h	; 082F
	ld e,l	; 0830
	ld bc,(0fc46h)	; 0831
	or a	; 0835
	sbc hl,bc	; 0836
	jr z,loc_07FD	; 0838
	ld h,d	; 083A
	ld l,e	; 083B
	jr loc_07DF	; 083C
loc_083E:
	ld iy,0fc83h	; 083E
	ld d,012h	; 0842
	ld e,l	; 0844
	ld (iy+2),e	; 0845
	call Ym_WriteA	; 0848
	ld d,013h	; 084B
	ld e,h	; 084D
	ld (iy+3),e	; 084E
	call Ym_WriteA	; 0851
	ld d,014h	; 0854
	ld e,c	; 0856
	ld (iy+4),e	; 0857
	call Ym_WriteA	; 085A
	ld d,015h	; 085D
	ld e,b	; 085F
	ld (iy+5),e	; 0860
	call Ym_WriteA	; 0863
	ret	; 0866
; VoiceBank19_Get [C] A = number: IX = record of VoiceBank19
VoiceBank19_Get:
	ld l,a	; 0867
	ld h,000h	; 0868
	ld c,l	; 086A
	ld b,000h	; 086B
	add hl,hl	; 086D
	add hl,hl	; 086E
	add hl,hl	; 086F
	push hl	; 0870
	add hl,hl	; 0871
	pop de	; 0872
	add hl,de	; 0873
	add hl,bc	; 0874
	add hl,bc	; 0875
	ld de,VoiceBank19	; 0876
	add hl,de	; 0879
	push hl	; 087A
	pop ix	; 087B
	ret	; 087D
loc_087E:
	ld l,a	; 087E
	ld h,000h	; 087F
	ld c,l	; 0881
	ld b,000h	; 0882
	add hl,hl	; 0884
	add hl,hl	; 0885
	add hl,hl	; 0886
	push hl	; 0887
	add hl,hl	; 0888
	pop de	; 0889
	add hl,de	; 088A
	add hl,bc	; 088B
	add hl,bc	; 088C
	ld de,dat_56EC	; 088D
	add hl,de	; 0890
	push hl	; 0891
	pop ix	; 0892
	ret	; 0894
loc_0895:
	sub 080h	; 0895
	ld e,a	; 0897
	ld d,000h	; 0898
	ld hl,VoiceNumbers	; 089A
	add hl,de	; 089D
	ld a,(hl)	; 089E
	ret	; 089F
	sub 040h	; 08A0 not referenced
	ld e,a	; 08A2 not referenced
	ld d,000h	; 08A3 not referenced
	ld hl,dat_56FE	; 08A5 not referenced
	add hl,de	; 08A8 not referenced
	ld a,(hl)	; 08A9 not referenced
	ret	; 08AA not referenced
loc_08AB:
	push bc	; 08AB
	ld hl,0fa8ah	; 08AC
	ld de,0faa4h	; 08AF
	ld bc,0001ah	; 08B2
	ldir	; 08B5
	pop bc	; 08B7
loc_08B8:
	ld a,(ix+13)	; 08B8
	ld (0fa90h),a	; 08BB
	ld a,(ix+14)	; 08BE
	and 00fh	; 08C1
	ld (0fa8fh),a	; 08C3
	ld e,(ix+15)	; 08C6
	ld d,(ix+16)	; 08C9
	ld (0fa92h),de	; 08CC
	ld e,(ix+17)	; 08D0
	ld d,(ix+18)	; 08D3
	ld (0fa94h),de	; 08D6
	ld e,(ix+19)	; 08DA
	ld d,(ix+20)	; 08DD
	ld (0fa96h),de	; 08E0
	ld de,00000h	; 08E4
	ld (0fa8ch),de	; 08E7
	ld a,(ix+21)	; 08EB
	ld (0fa9ch),a	; 08EE
	ld a,(ix+22)	; 08F1
	ld (0faa1h),a	; 08F4
	ld a,(ix+23)	; 08F7
	ld (0fa9dh),a	; 08FA
	ld a,(ix+24)	; 08FD
	ld (0fa9eh),a	; 0900
	ld a,(ix+25)	; 0903
	ld (0fa9fh),a	; 0906
	ret	; 0909
loc_090A:
	sub 0f0h	; 090A
	ld e,a	; 090C
	ld d,000h	; 090D
	ld hl,dat_56EC	; 090F
	add hl,de	; 0912
	add hl,de	; 0913
	ld e,(hl)	; 0914
	inc hl	; 0915
	ld h,(hl)	; 0916
	ld l,e	; 0917
	push hl	; 0918
	pop ix	; 0919
	push bc	; 091B
	ld a,(OverrideCode)	; 091C
	ld b,a	; 091F
	ld a,(0fe3eh)	; 0920
	cp b	; 0923
	pop bc	; 0924
	jr z,loc_092C	; 0925
	ld a,(0fe35h)	; 0927
	or a	; 092A
	ret nz	; 092B
loc_092C:
	ld iy,0fcd3h	; 092C
	ld a,(iy+0)	; 0930
	ld b,(ix+0)	; 0933
	or a	; 0936
	jr z,loc_093E	; 0937
	ld a,(iy+2)	; 0939
	cp b	; 093C
	ret c	; 093D
loc_093E:
	ld a,(0fc38h)	; 093E
	or a	; 0941
	jr z,loc_0949	; 0942
	ld a,(0fc39h)	; 0944
	cp b	; 0947
	ret c	; 0948
loc_0949:
	ld (iy+0),000h	; 0949
	ld a,b	; 094D
	ld (0fc39h),a	; 094E
	ld a,0ffh	; 0951
	ld (0fc38h),a	; 0953
	ld (0fe33h),a	; 0956
	ld hl,0f927h	; 0959
	ld (hl),000h	; 095C
	ld hl,0fa57h	; 095E
	ld (hl),000h	; 0961
	ld iy,0fddch	; 0963
	ld a,00eh	; 0967
	ld b,007h	; 0969
	call loc_2A6B	; 096B
	ld (iy+0),000h	; 096E
	ld a,(ix+4)	; 0972
	or 0c0h	; 0975
	ld (iy+1),a	; 0977
	ld l,(ix+1)	; 097A
	ld h,(ix+2)	; 097D
	ld (iy+9),l	; 0980
	ld (iy+10),h	; 0983
	ld (iy+11),l	; 0986
	ld (iy+12),h	; 0989
	ld iy,0fac6h	; 098C
	ld b,(ix+3)	; 0990
	ld (iy+7),b	; 0993
	ret	; 0996
	ld a,(0fc39h)	; 0997 not referenced
	cp b	; 099A not referenced
	ret	; 099B not referenced
; PlaySsgEffect [C] codes $60 to $68 and $7F
PlaySsgEffect:
	di	; 099C
	ld a,(0fe3dh)	; 099D
	ld (0fe3eh),a	; 09A0
loc_09A3:
	call loc_0AB1	; 09A3
	sub 060h	; 09A6
	ld e,a	; 09A8
	ld d,000h	; 09A9
	ld hl,SsgEffectTable	; 09AB
	add hl,de	; 09AE
	add hl,de	; 09AF
	ld e,(hl)	; 09B0
	inc hl	; 09B1
	ld h,(hl)	; 09B2
	ld l,e	; 09B3
	push hl	; 09B4
	pop ix	; 09B5
	ld iy,0fd9ch	; 09B7
	push bc	; 09BB
	ld a,(OverrideCode)	; 09BC
	ld b,a	; 09BF
	ld a,(0fe3eh)	; 09C0
	cp b	; 09C3
	pop bc	; 09C4
	jr z,loc_09CE	; 09C5
	ld a,(0fe35h)	; 09C7
	or a	; 09CA
	ret nz	; 09CB
	jr loc_09D3	; 09CC
loc_09CE:
	ld a,004h	; 09CE
	ld (0fe44h),a	; 09D0
loc_09D3:
	ld b,(ix+0)	; 09D3
	ld a,(0fe1ch)	; 09D6
	or a	; 09D9
	jr z,loc_09E1	; 09DA
	ld a,(0fe1dh)	; 09DC
	cp b	; 09DF
	ret c	; 09E0
loc_09E1:
	ld a,b	; 09E1
	ld (0fe1dh),a	; 09E2
	ld a,0ffh	; 09E5
	ld (0fe1ch),a	; 09E7
	call Ssg_AllOff	; 09EA
	ld de,00010h	; 09ED
	ld hl,0f827h	; 09F0
	ld (hl),000h	; 09F3
	ld hl,0f877h	; 09F5
	ld (hl),000h	; 09F8
	add hl,de	; 09FA
	ld (hl),000h	; 09FB
	add hl,de	; 09FD
	ld (hl),000h	; 09FE
	ld hl,0f957h	; 0A00
	ld (hl),000h	; 0A03
	ld hl,0f9a7h	; 0A05
	ld (hl),000h	; 0A08
	add hl,de	; 0A0A
	ld (hl),000h	; 0A0B
	add hl,de	; 0A0D
	ld (hl),000h	; 0A0E
	ld a,005h	; 0A10
	ld b,007h	; 0A12
	call loc_2A6B	; 0A14
	ld (iy+0),000h	; 0A17
	ld a,(ix+9)	; 0A1B
	ld (iy+1),a	; 0A1E
	ld l,(ix+1)	; 0A21
	ld h,(ix+2)	; 0A24
	ld (iy+9),l	; 0A27
	ld (iy+10),h	; 0A2A
	ld (iy+11),l	; 0A2D
	ld (iy+12),h	; 0A30
	ld de,00010h	; 0A33
	add iy,de	; 0A36
	ld a,006h	; 0A38
	ld b,007h	; 0A3A
	call loc_2A6B	; 0A3C
	ld (iy+0),000h	; 0A3F
	ld a,(ix+10)	; 0A43
	ld (iy+1),a	; 0A46
	ld l,(ix+3)	; 0A49
	ld h,(ix+4)	; 0A4C
	ld (iy+9),l	; 0A4F
	ld (iy+10),h	; 0A52
	ld (iy+11),l	; 0A55
	ld (iy+12),h	; 0A58
	ld de,00010h	; 0A5B
	add iy,de	; 0A5E
	ld a,007h	; 0A60
	ld b,007h	; 0A62
	call loc_2A6B	; 0A64
	ld (iy+0),000h	; 0A67
	ld a,(ix+11)	; 0A6B
	ld (iy+1),a	; 0A6E
	ld l,(ix+5)	; 0A71
	ld h,(ix+6)	; 0A74
	ld (iy+9),l	; 0A77
	ld (iy+10),h	; 0A7A
	ld (iy+11),l	; 0A7D
	ld (iy+12),h	; 0A80
	ld iy,0fdcch	; 0A83
	ld a,000h	; 0A87
	ld b,007h	; 0A89
	call loc_2A6B	; 0A8B
	ld (iy+0),000h	; 0A8E
	ld a,(ix+12)	; 0A92
	ld (iy+1),a	; 0A95
	ld l,(ix+7)	; 0A98
	ld h,(ix+8)	; 0A9B
	ld (iy+9),l	; 0A9E
	ld (iy+10),h	; 0AA1
	ld (iy+11),l	; 0AA4
	ld (iy+12),h	; 0AA7
	ld a,(ix+13)	; 0AAA
	ld (0fe1eh),a	; 0AAD
	ret	; 0AB0
loc_0AB1:
	push af	; 0AB1
	push hl	; 0AB2
	ld hl,0f806h	; 0AB3
	ld (hl),000h	; 0AB6
	ld hl,0f811h	; 0AB8
	ld (hl),000h	; 0ABB
	ld hl,0f81ch	; 0ABD
	ld (hl),000h	; 0AC0
	pop hl	; 0AC2
	pop af	; 0AC3
	ret	; 0AC4
; Fm_AllOff [C] stops the four FM channels (key off)
Fm_AllOff:
	ld de,02801h	; 0AC5
	call Ym_WriteA	; 0AC8
	ld de,02802h	; 0ACB
	call Ym_WriteA	; 0ACE
	ld de,02805h	; 0AD1
	call Ym_WriteA	; 0AD4
	ld de,02806h	; 0AD7
	call Ym_WriteA	; 0ADA
	ret	; 0ADD
; Ssg_AllOff [C] volume 0 on the three SSG channels
Ssg_AllOff:
	ld a,(0fe44h)	; 0ADE
	cp 004h	; 0AE1
	ret z	; 0AE3
	ld de,00800h	; 0AE4
	call Ym_WriteA	; 0AE7
	ld de,00900h	; 0AEA
	call Ym_WriteA	; 0AED
	ld de,00a00h	; 0AF0
	call Ym_WriteA	; 0AF3
	ret	; 0AF6
loc_0AF7:
	push ix	; 0AF7
	ld d,000h	; 0AF9
	exx	; 0AFB
	ld d,01ch	; 0AFC
	exx	; 0AFE
	ld e,087h	; 0AFF
	call Ym_WriteB	; 0B01
	exx	; 0B04
	ld e,007h	; 0B05
	call Ym_WriteA	; 0B07
	exx	; 0B0A
	ld a,(0fe46h)	; 0B0B
	or a	; 0B0E
	jr nz,loc_0B1D	; 0B0F
	ld e,088h	; 0B11
	call Ym_WriteB	; 0B13
	exx	; 0B16
	ld e,008h	; 0B17
	call Ym_WriteA	; 0B19
	exx	; 0B1C
loc_0B1D:
	ld a,(0fe47h)	; 0B1D
	or a	; 0B20
	jr nz,loc_0B2F	; 0B21
	ld e,090h	; 0B23
	call Ym_WriteB	; 0B25
	exx	; 0B28
	ld e,010h	; 0B29
	call Ym_WriteA	; 0B2B
	exx	; 0B2E
loc_0B2F:
	ld a,(0fe48h)	; 0B2F
	or a	; 0B32
	jr nz,loc_0B41	; 0B33
	ld e,0a0h	; 0B35
	call Ym_WriteB	; 0B37
	exx	; 0B3A
	ld e,020h	; 0B3B
	call Ym_WriteA	; 0B3D
	exx	; 0B40
loc_0B41:
	ld a,(0fe44h)	; 0B41
	cp 003h	; 0B44
	jr z,loc_0B5A	; 0B46
	ld de,01001h	; 0B48
	call Ym_WriteA	; 0B4B
	ld de,01000h	; 0B4E
	call Ym_WriteA	; 0B51
	ld de,01c80h	; 0B54
	call Ym_WriteA	; 0B57
loc_0B5A:
	ld de,01c00h	; 0B5A
	call Ym_WriteA	; 0B5D
	ld de,0013fh	; 0B60
	call Ym_WriteB	; 0B63
	pop ix	; 0B66
	ret	; 0B68
loc_0B69:
	ld a,(0fe33h)	; 0B69
	or a	; 0B6C
	jr nz,loc_0B77	; 0B6D
	ld a,(0fc38h)	; 0B6F
	or a	; 0B72
	jr nz,loc_0B77	; 0B73
	jr loc_0BA4	; 0B75
loc_0B77:
	ld a,(0fe44h)	; 0B77
	cp 003h	; 0B7A
	jr z,loc_0BA4	; 0B7C
	ld de,01001h	; 0B7E
	call Ym_WriteA	; 0B81
	ld de,01000h	; 0B84
	call Ym_WriteA	; 0B87
	ld de,01c80h	; 0B8A
	call Ym_WriteA	; 0B8D
	ld de,01c00h	; 0B90
	call Ym_WriteA	; 0B93
	xor a	; 0B96
	ld (0fc38h),a	; 0B97
	ld (0fe33h),a	; 0B9A
	push hl	; 0B9D
	ld hl,0fcd3h	; 0B9E
	ld (hl),000h	; 0BA1
	pop hl	; 0BA3
loc_0BA4:
	push ix	; 0BA4
	ld ix,0fbech	; 0BA6
	ld a,(0fe46h)	; 0BAA
	or a	; 0BAD
	jr nz,loc_0BD2	; 0BAE
	ld a,(ix+0)	; 0BB0
	or a	; 0BB3
	jr nz,loc_0BBE	; 0BB4
	ld a,(ix+7)	; 0BB6
	or a	; 0BB9
	jr nz,loc_0BBE	; 0BBA
	jr loc_0BD2	; 0BBC
loc_0BBE:
	ld (ix+0),000h	; 0BBE
	ld (ix+7),000h	; 0BC2
	ld e,088h	; 0BC6
	call Ym_WriteB	; 0BC8
	exx	; 0BCB
	ld e,008h	; 0BCC
	call Ym_WriteA	; 0BCE
	exx	; 0BD1
loc_0BD2:
	ld ix,0fbf6h	; 0BD2
	ld a,(0fe47h)	; 0BD6
	or a	; 0BD9
	jr nz,loc_0BFE	; 0BDA
	ld a,(ix+0)	; 0BDC
	or a	; 0BDF
	jr nz,loc_0BEA	; 0BE0
	ld a,(ix+7)	; 0BE2
	or a	; 0BE5
	jr nz,loc_0BEA	; 0BE6
	jr loc_0BFE	; 0BE8
loc_0BEA:
	ld (ix+0),000h	; 0BEA
	ld (ix+7),000h	; 0BEE
	ld e,090h	; 0BF2
	call Ym_WriteB	; 0BF4
	exx	; 0BF7
	ld e,010h	; 0BF8
	call Ym_WriteA	; 0BFA
	exx	; 0BFD
loc_0BFE:
	ld ix,0fc00h	; 0BFE
	ld a,(0fe48h)	; 0C02
	or a	; 0C05
	jr nz,loc_0C2A	; 0C06
	ld a,(ix+0)	; 0C08
	or a	; 0C0B
	jr nz,loc_0C16	; 0C0C
	ld a,(ix+7)	; 0C0E
	or a	; 0C11
	jr nz,loc_0C16	; 0C12
	jr loc_0C2A	; 0C14
loc_0C16:
	ld (ix+0),000h	; 0C16
	ld (ix+7),000h	; 0C1A
	ld e,0a0h	; 0C1E
	call Ym_WriteB	; 0C20
	exx	; 0C23
	ld e,020h	; 0C24
	call Ym_WriteA	; 0C26
	exx	; 0C29
loc_0C2A:
	pop ix	; 0C2A
	ret	; 0C2C
; SystemCommand [C] codes $00 to $1B: jumps through SystemCommandTable
SystemCommand:
	ld a,(0fe3dh)	; 0C2D
	ld e,a	; 0C30
	ld d,000h	; 0C31
	ld hl,00c3ah	; 0C33
	add hl,de	; 0C36
	add hl,de	; 0C37
	add hl,de	; 0C38
	jp (hl)	; 0C39
; SystemCommandTable [C] 28 jp instructions
SystemCommandTable:
	jp loc_0CB3	; 0C3A
	jp Cmd01_Shutdown	; 0C3D
	jp Cmd02_LogoTune	; 0C40
	jp Cmd03_Restart	; 0C43
	jp Cmd04_AllOff	; 0C46
	jp Cmd05_StopMusic	; 0C49
	jp Cmd06_StopEffects	; 0C4C
	jp Cmd07_AllowAll	; 0C4F
	jp Cmd08_AllowMusic	; 0C52
	jp Cmd09_AllowEffects	; 0C55
	jp Cmd0A_Fade	; 0C58
	jp Cmd0B_VibratoBOn	; 0C5B
	jp Cmd0C_VibratoBOff	; 0C5E
	jp Cmd0D_ClearEffectState	; 0C61
	jp Cmd0E_Tempo	; 0C64
	jp Cmd0F_SsgOff	; 0C67
	jp Cmd10_SelfTest	; 0C6A
	jp loc_0F17	; 0C6D
	jp loc_0F2E	; 0C70
	jp loc_0F39	; 0C73
	jp Cmd14_StopEffect18	; 0C76
	jp Cmd15_StopEffect1A	; 0C79
	jp loc_0DD8	; 0C7C
	jp loc_0DCB	; 0C7F
	jp Cmd18_Effect	; 0C82
	jp Cmd19_VoiceB	; 0C85
	jp Cmd1A_Effect	; 0C88
	jp Cmd1B_VoiceB	; 0C8B
loc_0C8E:
	xor a	; 0C8E
	out (00ch),a	; 0C8F
	out (000h),a	; 0C91
	ld sp,0fffch	; 0C93
	ld hl,00cbfh	; 0C96
	push hl	; 0C99
	retn	; 0C9A
loc_0C9C:
	xor a	; 0C9C
	out (00ch),a	; 0C9D
	out (000h),a	; 0C9F
	ld sp,0fffch	; 0CA1
	ld hl,00e67h	; 0CA4
	push hl	; 0CA7
	retn	; 0CA8
loc_0CAA:
	ld sp,0fffch	; 0CAA
	ld hl,00f90h	; 0CAD
	push hl	; 0CB0
	retn	; 0CB1
loc_0CB3:
	ret	; 0CB3
; Cmd02_LogoTune [C] plays tune $5F, the jingle of the NEO-GEO logo: the system ROM sends $02 for its logo screen (SP-S2, $C1802E)
Cmd02_LogoTune:
	di	; 0CB4
	xor a	; 0CB5
	ld (0fe27h),a	; 0CB6
	ld a,05fh	; 0CB9
	push af	; 0CBB
	jp loc_1061	; 0CBC
; Cmd01_Shutdown [C] silences the chip, then waits in RAM
Cmd01_Shutdown:
	di	; 0CBF
	call Bank_SetDefault	; 0CC0
	ld b,030h	; 0CC3
loc_0CC5:
	djnz loc_0CC5	; 0CC5
	xor a	; 0CC7
	ld (0fe33h),a	; 0CC8
	ld (0fe2dh),a	; 0CCB
	ld (0fe2ch),a	; 0CCE
	di	; 0CD1
	ld de,0b500h	; 0CD2
	call Ym_WriteA	; 0CD5
	call Ym_WriteB	; 0CD8
	ld de,0b600h	; 0CDB
	call Ym_WriteA	; 0CDE
	call Ym_WriteB	; 0CE1
	ld de,000bfh	; 0CE4
	call Ym_WriteB	; 0CE7
	ld de,01001h	; 0CEA
	call Ym_WriteA	; 0CED
	ld de,01cbfh	; 0CF0
	call Ym_WriteA	; 0CF3
	ld de,01c00h	; 0CF6
	call Ym_WriteA	; 0CF9
	ld b,00dh	; 0CFC
	ld de,dat_417F	; 0CFE
loc_0D01:
	call Ym_WriteA	; 0D01
	call Ym_WriteB	; 0D04
	ex de,hl	; 0D07
	ld de,00100h	; 0D08
	add hl,de	; 0D0B
	ex de,hl	; 0D0C
	djnz loc_0D01	; 0D0D
	ld de,02801h	; 0D0F
	call Ym_WriteA	; 0D12
	ld de,02802h	; 0D15
	call Ym_WriteA	; 0D18
	ld de,02805h	; 0D1B
	call Ym_WriteA	; 0D1E
	ld de,02806h	; 0D21
	call Ym_WriteA	; 0D24
	ld de,00800h	; 0D27
	call Ym_WriteA	; 0D2A
	ld de,00900h	; 0D2D
	call Ym_WriteA	; 0D30
	ld de,00a00h	; 0D33
	call Ym_WriteA	; 0D36
	ld hl,0fffdh	; 0D39
	ld (hl),0c3h	; 0D3C
	ld (0fffeh),hl	; 0D3E
	ld a,001h	; 0D41
	ld (0fe97h),a	; 0D43
	out (00ch),a	; 0D46
	jp 0fffdh	; 0D48
; Cmd18_Effect [C] next byte = number in EffectBank18
Cmd18_Effect:
	call Queue_WaitByte	; 0D4B
	cp 010h	; 0D4E
	jp c,loc_01D7	; 0D50
	ld hl,EffectBank18Allowed	; 0D53
	call loc_0D86	; 0D56
	ret z	; 0D59
	ld a,018h	; 0D5A
	ld (0fe3eh),a	; 0D5C
	ld a,(0fe3dh)	; 0D5F
	di	; 0D62
	jp PlayEffectBank18	; 0D63
; Cmd1A_Effect [C] next byte = number in EffectBank1A
Cmd1A_Effect:
	call Queue_WaitByte	; 0D66
	cp 010h	; 0D69
	jp c,loc_01D7	; 0D6B
	ld hl,EffectBank1AAllowed	; 0D6E
	call loc_0D86	; 0D71
	ret z	; 0D74
	ld a,018h	; 0D75
	ld (0fe3eh),a	; 0D77
	ld a,001h	; 0D7A
	ld (0feb2h),a	; 0D7C
	ld a,(0fe3dh)	; 0D7F
	di	; 0D82
	jp PlayEffectBank1A	; 0D83
loc_0D86:
	push bc	; 0D86
; Bitmap_Test [C] is number A allowed by the bitmap at HL
Bitmap_Test:
	ld c,a	; 0D87
	and 007h	; 0D88
	ld b,003h	; 0D8A
loc_0D8C:
	srl c	; 0D8C
	djnz loc_0D8C	; 0D8E
	add hl,bc	; 0D90
	ld b,a	; 0D91
	ld c,080h	; 0D92
	or a	; 0D94
	jr z,loc_0D9B	; 0D95
loc_0D97:
	srl c	; 0D97
	djnz loc_0D97	; 0D99
loc_0D9B:
	ld a,c	; 0D9B
	and (hl)	; 0D9C
	pop bc	; 0D9D
	ret	; 0D9E
; Cmd19_VoiceB [C] same for ADPCM-B, first bank: its bitmap is empty, so it never plays
Cmd19_VoiceB:
	call Queue_WaitByte	; 0D9F
	cp 010h	; 0DA2
	jp c,loc_01D7	; 0DA4
	ld hl,VoiceBank19Allowed	; 0DA7
	call loc_0D86	; 0DAA
	ret z	; 0DAD
	ld a,(0fe3dh)	; 0DAE
	di	; 0DB1
	jp loc_05A0	; 0DB2
; Cmd1B_VoiceB [C] same for ADPCM-B, second bank: its bitmap is empty, so it never plays
Cmd1B_VoiceB:
	call Queue_WaitByte	; 0DB5
	cp 010h	; 0DB8
	jp c,loc_01D7	; 0DBA
	ld hl,VoiceBank1BAllowed	; 0DBD
	call loc_0D86	; 0DC0
	ret z	; 0DC3
	ld a,(0fe3dh)	; 0DC4
	di	; 0DC7
	jp loc_05B2	; 0DC8
loc_0DCB:
	ld a,(0fe42h)	; 0DCB
	xor 0ffh	; 0DCE
	ld (0fe42h),a	; 0DD0
	xor a	; 0DD3
	ld (0fe43h),a	; 0DD4
	ret	; 0DD7
loc_0DD8:
	ret	; 0DD8
; Cmd14_StopEffect18 [C] stops effect number (next byte) of bank $18
Cmd14_StopEffect18:
	call Queue_WaitByte	; 0DD9
	cp 010h	; 0DDC
	jp c,loc_01D7	; 0DDE
	ld hl,EffectBank18Allowed	; 0DE1
	call loc_0D86	; 0DE4
	ret z	; 0DE7
	di	; 0DE8
	ld iy,0fbech	; 0DE9
	ld bc,0030bh	; 0DED
loc_0DF0:
	ld a,(iy+0)	; 0DF0
	or a	; 0DF3
	call nz,loc_0E07	; 0DF4
	ld a,(iy+7)	; 0DF7
	or a	; 0DFA
	call nz,loc_0E07	; 0DFB
	ld de,0000ah	; 0DFE
	add iy,de	; 0E01
	inc c	; 0E03
	djnz loc_0DF0	; 0E04
	ret	; 0E06
loc_0E07:
	ld a,(iy+9)	; 0E07
	or a	; 0E0A
	ret nz	; 0E0B
	ld a,(0fe3dh)	; 0E0C
	sub (iy+1)	; 0E0F
	ret nz	; 0E12
	ld (iy+0),a	; 0E13
	ld (iy+7),a	; 0E16
	ld a,c	; 0E19
	push bc	; 0E1A
	call loc_16C3	; 0E1B
	pop bc	; 0E1E
	ret	; 0E1F
; Cmd15_StopEffect1A [C] stops effect number (next byte) of bank $1A
Cmd15_StopEffect1A:
	call Queue_WaitByte	; 0E20
	cp 010h	; 0E23
	jp c,loc_01D7	; 0E25
	ld hl,EffectBank1AAllowed	; 0E28
	call loc_0D86	; 0E2B
	ret z	; 0E2E
	di	; 0E2F
	ld iy,0fbech	; 0E30
	ld bc,0030bh	; 0E34
loc_0E37:
	ld a,(iy+0)	; 0E37
	or a	; 0E3A
	call nz,loc_0E4E	; 0E3B
	ld a,(iy+7)	; 0E3E
	or a	; 0E41
	call nz,loc_0E4E	; 0E42
	ld de,0000ah	; 0E45
	add iy,de	; 0E48
	inc c	; 0E4A
	djnz loc_0E37	; 0E4B
	ret	; 0E4D
loc_0E4E:
	ld a,(iy+9)	; 0E4E
	or a	; 0E51
	ret z	; 0E52
	ld a,(0fe3dh)	; 0E53
	sub (iy+1)	; 0E56
	ret nz	; 0E59
	ld (iy+0),a	; 0E5A
	ld (iy+7),a	; 0E5D
	ld a,c	; 0E60
	push bc	; 0E61
	call loc_16C3	; 0E62
	pop bc	; 0E65
	ret	; 0E66
; Cmd03_Restart [C] silences the chip and restarts the program
Cmd03_Restart:
	di	; 0E67
	call Bank_SetDefault	; 0E68
	xor a	; 0E6B
	out (000h),a	; 0E6C
	inc a	; 0E6E
	ld (0fe99h),a	; 0E6F
	ld de,0b500h	; 0E72
	call Ym_WriteA	; 0E75
	call Ym_WriteB	; 0E78
	ld d,0b6h	; 0E7B
	call Ym_WriteA	; 0E7D
	call Ym_WriteB	; 0E80
	jp Reset	; 0E83
; Cmd04_AllOff [C] stops every voice; effects stay off until another code
Cmd04_AllOff:
	di	; 0E86
	xor a	; 0E87
	ld (0fe33h),a	; 0E88
	ld (0fe2dh),a	; 0E8B
	ld (0fe2ch),a	; 0E8E
	ld (0fcd3h),a	; 0E91
	ld de,0b500h	; 0E94
	call Ym_WriteA	; 0E97
	call Ym_WriteB	; 0E9A
	ld d,0b6h	; 0E9D
	call Ym_WriteA	; 0E9F
	call Ym_WriteB	; 0EA2
	call loc_0B69	; 0EA5
	call Fm_AllOff	; 0EA8
	call loc_0AF7	; 0EAB
	call Ssg_AllOff	; 0EAE
	call loc_178F	; 0EB1
	ld a,0ffh	; 0EB4
	ld (0fe35h),a	; 0EB6
	ld (0fe34h),a	; 0EB9
	ret	; 0EBC
; Cmd05_StopMusic [C] stops the music and refuses it until $07 or $08
Cmd05_StopMusic:
	di	; 0EBD
	call Fm_AllOff	; 0EBE
	xor a	; 0EC1
	ld (0fe2dh),a	; 0EC2
	dec a	; 0EC5
	ld (0fe34h),a	; 0EC6
	call loc_178F	; 0EC9
	ret	; 0ECC
; Cmd06_StopEffects [C] stops the effects and refuses them until $07 or $09
Cmd06_StopEffects:
	di	; 0ECD
	call loc_0B69	; 0ECE
	call Ssg_AllOff	; 0ED1
	ld a,0ffh	; 0ED4
	ld (0fe35h),a	; 0ED6
	ret	; 0ED9
; Cmd07_AllowAll [C] music and effects play again
Cmd07_AllowAll:
	di	; 0EDA
	call loc_177A	; 0EDB
	xor a	; 0EDE
	ld (0fe34h),a	; 0EDF
	ld (0fe35h),a	; 0EE2
	ret	; 0EE5
; Cmd08_AllowMusic [C]
Cmd08_AllowMusic:
	di	; 0EE6
	xor a	; 0EE7
	ld (0fe34h),a	; 0EE8
	call loc_177A	; 0EEB
	ret	; 0EEE
; Cmd09_AllowEffects [C]
Cmd09_AllowEffects:
	di	; 0EEF
	xor a	; 0EF0
	ld (0fe35h),a	; 0EF1
	call loc_177A	; 0EF4
	ret	; 0EF7
; Cmd0A_Fade [C] fade out, speed in the next byte
Cmd0A_Fade:
	call Queue_WaitByte	; 0EF8
	or a	; 0EFB
	jp z,loc_01D7	; 0EFC
	ld iy,0fabeh	; 0EFF
	ld a,(0fe3dh)	; 0F03
	ld (iy+2),a	; 0F06
	ld a,001h	; 0F09
	ld (0fe27h),a	; 0F0B
	ld a,002h	; 0F0E
	ld (0fe3ah),a	; 0F10
	ld (0fe3bh),a	; 0F13
	ret	; 0F16
loc_0F17:
	xor a	; 0F17
	ld (0fe27h),a	; 0F18
	ld iy,0fabeh	; 0F1B
	ld a,(iy+0)	; 0F1F
	and 0c7h	; 0F22
	ld (iy+0),a	; 0F24
	ret	; 0F27
; Cmd0B_VibratoBOn [I] same flag as Music4C_VibratoBOn
Cmd0B_VibratoBOn:
	ld a,001h	; 0F28
	ld (0fc36h),a	; 0F2A
	ret	; 0F2D
loc_0F2E:
	ld a,001h	; 0F2E
	ld (0fc37h),a	; 0F30
	ret	; 0F33
; Cmd0C_VibratoBOff [I]
Cmd0C_VibratoBOff:
	xor a	; 0F34
	ld (0fc36h),a	; 0F35
	ret	; 0F38
loc_0F39:
	xor a	; 0F39
	ld (0fc37h),a	; 0F3A
	ret	; 0F3D
loc_0F3E:
	ld a,0ffh	; 0F3E not referenced
	ld (0fe8ah),a	; 0F40 not referenced
	ld a,(0fe30h)	; 0F43 not referenced
	or a	; 0F46 not referenced
	jr nz,loc_0F3E	; 0F47 not referenced
	ld a,0ffh	; 0F49 not referenced
	ld (0fe30h),a	; 0F4B not referenced
	ld a,(0fe3dh)	; 0F4E not referenced
	and 003h	; 0F51 not referenced
	ld (0fe29h),a	; 0F53 not referenced
	ret	; 0F56 not referenced
	di	; 0F57 not referenced
	ld a,003h	; 0F58 not referenced
	ld (0fe29h),a	; 0F5A not referenced
	ret	; 0F5D not referenced
; Cmd0D_ClearEffectState [I] clears the state of the effect channels
Cmd0D_ClearEffectState:
	di	; 0F5E
	ld hl,0fc0ah	; 0F5F
	ld (hl),000h	; 0F62
	ld de,0fc0bh	; 0F64
	ld bc,00029h	; 0F67
	ldir	; 0F6A
	ret	; 0F6C
	xor a	; 0F6D not referenced
	ld (0fc41h),a	; 0F6E not referenced
	ret	; 0F71 not referenced
; Cmd0F_SsgOff [C] stops the SSG effect
Cmd0F_SsgOff:
	di	; 0F72
	ld a,(0fe44h)	; 0F73
	cp 004h	; 0F76
	ret z	; 0F78
	xor a	; 0F79
	ld (0fe1ch),a	; 0F7A
	call Ssg_AllOff	; 0F7D
	ret	; 0F80
; Cmd0E_Tempo [C] next byte = tempo of the music
Cmd0E_Tempo:
	call Queue_WaitByte	; 0F81
	or a	; 0F84
	jp z,loc_01D7	; 0F85
	di	; 0F88
	ld a,(0fe3dh)	; 0F89
	call Tempo_Set	; 0F8C
	ret	; 0F8F
; Cmd10_SelfTest [C] the self test
Cmd10_SelfTest:
	di	; 0F90
	call Bank_SetDefault	; 0F91
	ld a,(0fe97h)	; 0F94
	exx	; 0F97
	ld b,a	; 0F98
	exx	; 0F99
	ex af,af'	; 0F9A
	ld a,080h	; 0F9B
	ex af,af'	; 0F9D
	ld hl,00000h	; 0F9E
	xor a	; 0FA1
loc_0FA2:
	add a,(hl)	; 0FA2
	inc hl	; 0FA3
	push af	; 0FA4
	ld a,h	; 0FA5
	cp 0f0h	; 0FA6
	jr z,loc_0FAD	; 0FA8
	pop af	; 0FAA
	jr loc_0FA2	; 0FAB
loc_0FAD:
	pop af	; 0FAD
	ld b,a	; 0FAE
	ld a,(00014h)	; 0FAF
	cp b	; 0FB2
	jr z,loc_0FBB	; 0FB3
	ex af,af'	; 0FB5
	set 0,a	; 0FB6
	ex af,af'	; 0FB8
	jr loc_0FBF	; 0FB9
loc_0FBB:
	ex af,af'	; 0FBB
	res 0,a	; 0FBC
	ex af,af'	; 0FBE
loc_0FBF:
	ld ix,00fc5h	; 0FBF
	jr loc_0FD3	; 0FC3
	ex af,af'	; 0FC5
	cp 080h	; 0FC6
	ld a,001h	; 0FC8
	jr z,loc_0FCD	; 0FCA
	dec a	; 0FCC
loc_0FCD:
	out (00ch),a	; 0FCD
	exx	; 0FCF
	jp Reset	; 0FD0
loc_0FD3:
	ld hl,0f800h	; 0FD3
	ld de,0f801h	; 0FD6
	ld bc,007ffh	; 0FD9
	ld a,055h	; 0FDC
	ld (hl),a	; 0FDE
	ldir	; 0FDF
	ld hl,0f800h	; 0FE1
	ld bc,007ffh	; 0FE4
loc_0FE7:
	cpi	; 0FE7
	jp nz,loc_1011	; 0FE9
	jp pe,loc_0FE7	; 0FEC
	ld hl,0f800h	; 0FEF
	ld de,0f801h	; 0FF2
	ld bc,007ffh	; 0FF5
	ld a,0aah	; 0FF8
	ld (hl),a	; 0FFA
	ldir	; 0FFB
	ld hl,0f800h	; 0FFD
	ld bc,007ffh	; 1000
loc_1003:
	cpi	; 1003
	jp nz,loc_1011	; 1005
	jp pe,loc_1003	; 1008
	ex af,af'	; 100B
	res 1,a	; 100C
	ex af,af'	; 100E
	jr loc_1015	; 100F
loc_1011:
	ex af,af'	; 1011
	set 1,a	; 1012
	ex af,af'	; 1014
loc_1015:
	ld hl,0f800h	; 1015
	ld bc,003ffh	; 1018
loc_101B:
	ld e,l	; 101B
	ld d,h	; 101C
	ld (hl),e	; 101D
	inc hl	; 101E
	ld (hl),d	; 101F
	inc hl	; 1020
	dec bc	; 1021
	ld a,b	; 1022
	or c	; 1023
	jr nz,loc_101B	; 1024
	ld hl,0f800h	; 1026
	ld bc,003ffh	; 1029
loc_102C:
	ld e,l	; 102C
	ld d,h	; 102D
	ld a,(hl)	; 102E
	cp e	; 102F
	jr nz,loc_1043	; 1030
	inc hl	; 1032
	ld a,(hl)	; 1033
	cp d	; 1034
	jr nz,loc_1043	; 1035
	inc hl	; 1037
	dec bc	; 1038
	ld a,b	; 1039
	or c	; 103A
	jr nz,loc_102C	; 103B
	ex af,af'	; 103D
	res 2,a	; 103E
	ex af,af'	; 1040
	jp (ix)	; 1041
loc_1043:
	ex af,af'	; 1043
	set 2,a	; 1044
	ex af,af'	; 1046
	jp (ix)	; 1047
; PlayMusic [C] codes $20 to $5F: address in MusicTable, ROM window in MusicBanks
PlayMusic:
	di	; 1049
	ld a,(0fe3dh)	; 104A
loc_104D:
	push af	; 104D
	ld a,(0fe34h)	; 104E
	or a	; 1051
	jp nz,loc_130A	; 1052
	ld a,(0fe33h)	; 1055
	or a	; 1058
	jr nz,loc_1071	; 1059
	ld a,(0fc38h)	; 105B
	or a	; 105E
	jr nz,loc_1071	; 105F
loc_1061:
	xor a	; 1061
	ld (0fc41h),a	; 1062
	ld de,01001h	; 1065
	call Ym_WriteA	; 1068
	ld de,01000h	; 106B
	call Ym_WriteA	; 106E
loc_1071:
	ld a,0ffh	; 1071
	ld (0fe2dh),a	; 1073
	ld (0fe2ch),a	; 1076
	pop af	; 1079
	sub 020h	; 107A
	push af	; 107C
	push hl	; 107D
	push de	; 107E
	ld hl,MusicBanks	; 107F
	ld e,a	; 1082
	ld d,000h	; 1083
	add hl,de	; 1085
	ld a,(hl)	; 1086
	or a	; 1087
	jr nz,loc_108F	; 1088
	call Bank_SetDefault	; 108A
	jr loc_109F	; 108D
loc_108F:
	ld a,02eh	; 108F
	in a,(008h)	; 1091
	ld a,016h	; 1093
	in a,(009h)	; 1095
	ld a,00ah	; 1097
	in a,(00ah)	; 1099
	ld a,004h	; 109B
	in a,(00bh)	; 109D
loc_109F:
	pop de	; 109F
	pop hl	; 10A0
	pop af	; 10A1
	ld e,a	; 10A2
	ld d,000h	; 10A3
	ld hl,MusicTable	; 10A5
	add hl,de	; 10A8
	add hl,de	; 10A9
	ld e,(hl)	; 10AA
	inc hl	; 10AB
	ld h,(hl)	; 10AC
	ld l,e	; 10AD
	push hl	; 10AE
	pop ix	; 10AF
	ld iy,0fcech	; 10B1
	call Fm_AllOff	; 10B5
	ld hl,0f837h	; 10B8
	ld de,00010h	; 10BB
	ld (hl),000h	; 10BE
	add hl,de	; 10C0
	ld (hl),000h	; 10C1
	add hl,de	; 10C3
	ld (hl),000h	; 10C4
	add hl,de	; 10C6
	ld (hl),000h	; 10C7
	ld de,00040h	; 10C9
	add hl,de	; 10CC
	ld b,007h	; 10CD
	ld de,00010h	; 10CF
loc_10D2:
	ld (hl),000h	; 10D2
	add hl,de	; 10D4
	djnz loc_10D2	; 10D5
	ld hl,0f967h	; 10D7
	ld de,00010h	; 10DA
	ld (hl),000h	; 10DD
	add hl,de	; 10DF
	ld (hl),000h	; 10E0
	add hl,de	; 10E2
	ld (hl),000h	; 10E3
	add hl,de	; 10E5
	ld (hl),000h	; 10E6
	ld de,00040h	; 10E8
	add hl,de	; 10EB
	ld b,007h	; 10EC
	ld de,00010h	; 10EE
loc_10F1:
	ld (hl),000h	; 10F1
	add hl,de	; 10F3
	djnz loc_10F1	; 10F4
	ld a,(ix+23)	; 10F6
	ld (0fe2fh),a	; 10F9
	call Tempo_Set	; 10FC
	ld a,001h	; 10FF
	ld b,007h	; 1101
	call loc_2A6B	; 1103
	ld (iy+0),000h	; 1106
	ld a,(ix+27)	; 110A
	or 0c0h	; 110D
	ld (iy+1),a	; 110F
	ld a,0c0h	; 1112
	ld (0fb63h),a	; 1114
	ld l,(ix+1)	; 1117
	ld h,(ix+2)	; 111A
	ld (iy+9),l	; 111D
	ld (iy+10),h	; 1120
	ld (iy+11),l	; 1123
	ld (iy+12),h	; 1126
	ld de,00010h	; 1129
	add iy,de	; 112C
	ld a,002h	; 112E
	ld b,007h	; 1130
	call loc_2A6B	; 1132
	ld (iy+0),000h	; 1135
	ld a,(ix+29)	; 1139
	or 0c0h	; 113C
	ld (iy+1),a	; 113E
	ld a,0c0h	; 1141
	ld (0fb64h),a	; 1143
	ld l,(ix+3)	; 1146
	ld h,(ix+4)	; 1149
	ld (iy+9),l	; 114C
	ld (iy+10),h	; 114F
	ld (iy+11),l	; 1152
	ld (iy+12),h	; 1155
	ld de,00010h	; 1158
	add iy,de	; 115B
	ld a,003h	; 115D
	ld b,007h	; 115F
	call loc_2A6B	; 1161
	ld (iy+0),000h	; 1164
	ld a,(ix+31)	; 1168
	or 0c0h	; 116B
	ld (iy+1),a	; 116D
	ld a,0c0h	; 1170
	ld (0fbeah),a	; 1172
	ld l,(ix+5)	; 1175
	ld h,(ix+6)	; 1178
	ld (iy+9),l	; 117B
	ld (iy+10),h	; 117E
	ld (iy+11),l	; 1181
	ld (iy+12),h	; 1184
	ld de,00010h	; 1187
	add iy,de	; 118A
	ld a,004h	; 118C
	ld b,007h	; 118E
	call loc_2A6B	; 1190
	ld (iy+0),000h	; 1193
	ld a,(ix+33)	; 1197
	or 0c0h	; 119A
	ld (iy+1),a	; 119C
	ld a,0c0h	; 119F
	ld (0fbebh),a	; 11A1
	ld l,(ix+7)	; 11A4
	ld h,(ix+8)	; 11A7
	ld (iy+9),l	; 11AA
	ld (iy+10),h	; 11AD
	ld (iy+11),l	; 11B0
	ld (iy+12),h	; 11B3
	ld de,00010h	; 11B6
	add iy,de	; 11B9
	ld a,008h	; 11BB
	ld b,007h	; 11BD
	call loc_2A6B	; 11BF
	ld (iy+0),000h	; 11C2
	ld a,(ix+35)	; 11C6
	or 0c0h	; 11C9
	ld (iy+1),a	; 11CB
	ld l,(ix+9)	; 11CE
	ld h,(ix+10)	; 11D1
	ld (iy+9),l	; 11D4
	ld (iy+10),h	; 11D7
	ld (iy+11),l	; 11DA
	ld (iy+12),h	; 11DD
	ld de,00010h	; 11E0
	add iy,de	; 11E3
	ld a,009h	; 11E5
	ld b,007h	; 11E7
	call loc_2A6B	; 11E9
	ld (iy+0),000h	; 11EC
	ld a,(ix+37)	; 11F0
	or 0c0h	; 11F3
	ld (iy+1),a	; 11F5
	ld l,(ix+11)	; 11F8
	ld h,(ix+12)	; 11FB
	ld (iy+9),l	; 11FE
	ld (iy+10),h	; 1201
	ld (iy+11),l	; 1204
	ld (iy+12),h	; 1207
	ld de,00010h	; 120A
	add iy,de	; 120D
	ld a,00ah	; 120F
	ld b,007h	; 1211
	call loc_2A6B	; 1213
	ld (iy+0),000h	; 1216
	ld a,(ix+39)	; 121A
	or 0c0h	; 121D
	ld (iy+1),a	; 121F
	ld l,(ix+13)	; 1222
	ld h,(ix+14)	; 1225
	ld (iy+9),l	; 1228
	ld (iy+10),h	; 122B
	ld (iy+11),l	; 122E
	ld (iy+12),h	; 1231
	ld de,00010h	; 1234
	add iy,de	; 1237
	ld a,00bh	; 1239
	ld b,007h	; 123B
	call loc_2A6B	; 123D
	ld (iy+0),000h	; 1240
	ld a,(ix+41)	; 1244
	or 0c0h	; 1247
	ld (iy+1),a	; 1249
	ld l,(ix+15)	; 124C
	ld h,(ix+16)	; 124F
	ld (iy+9),l	; 1252
	ld (iy+10),h	; 1255
	ld (iy+11),l	; 1258
	ld (iy+12),h	; 125B
	ld de,00010h	; 125E
	add iy,de	; 1261
	ld a,00ch	; 1263
	ld b,007h	; 1265
	call loc_2A6B	; 1267
	ld (iy+0),000h	; 126A
	ld a,(ix+43)	; 126E
	or 0c0h	; 1271
	ld (iy+1),a	; 1273
	ld l,(ix+17)	; 1276
	ld h,(ix+18)	; 1279
	ld (iy+9),l	; 127C
	ld (iy+10),h	; 127F
	ld (iy+11),l	; 1282
	ld (iy+12),h	; 1285
	ld de,00010h	; 1288
	add iy,de	; 128B
	ld a,00dh	; 128D
	ld b,007h	; 128F
	call loc_2A6B	; 1291
	ld (iy+0),000h	; 1294
	ld a,(ix+45)	; 1298
	or 0c0h	; 129B
	ld (iy+1),a	; 129D
	ld l,(ix+19)	; 12A0
	ld h,(ix+20)	; 12A3
	ld (iy+9),l	; 12A6
	ld (iy+10),h	; 12A9
	ld (iy+11),l	; 12AC
	ld (iy+12),h	; 12AF
	ld de,00010h	; 12B2
	add iy,de	; 12B5
	ld a,00eh	; 12B7
	ld b,007h	; 12B9
	call loc_2A6B	; 12BB
	ld (iy+0),000h	; 12BE
	ld a,(ix+47)	; 12C2
	or 0c0h	; 12C5
	ld (iy+1),a	; 12C7
	ld l,(ix+21)	; 12CA
	ld h,(ix+22)	; 12CD
	ld (iy+9),l	; 12D0
	ld (iy+10),h	; 12D3
	ld (iy+11),l	; 12D6
	ld (iy+12),h	; 12D9
	ld de,00010h	; 12DC
	ld a,(0fe27h)	; 12DF
	or a	; 12E2
	jr nz,loc_1306	; 12E3
	ld iy,0fabeh	; 12E5
	ld b,(ix+24)	; 12E9
	ld (iy+1),b	; 12EC
	ld b,(ix+26)	; 12EF
	ld (iy+7),b	; 12F2
	ld e,(ix+25)	; 12F5
	ld (iy+6),e	; 12F8
	ld d,001h	; 12FB
	call Ym_WriteB	; 12FD
	ld hl,00000h	; 1300
	ld (0fe38h),hl	; 1303
loc_1306:
	call loc_179D	; 1306
	ret	; 1309
loc_130A:
	pop af	; 130A
	ret	; 130B
loc_130C:
	ld a,(0fe35h)	; 130C
	or a	; 130F
	jp nz,loc_1333	; 1310
	push ix	; 1313
	ld ix,0f806h	; 1315
	ld bc,00300h	; 1319
loc_131C:
	push bc	; 131C
	xor a	; 131D
	cp (ix+0)	; 131E
	jr z,loc_1326	; 1321
	call loc_1341	; 1323
loc_1326:
	pop bc	; 1326
	inc c	; 1327
	inc c	; 1328
	ld de,0000bh	; 1329
	add ix,de	; 132C
	djnz loc_131C	; 132E
	pop ix	; 1330
	ret	; 1332
loc_1333:
	call Ssg_AllOff	; 1333
	ld a,(0fe44h)	; 1336
	cp 004h	; 1339
	ret z	; 133B
	xor a	; 133C
	ld (0fe1ch),a	; 133D
	ret	; 1340
loc_1341:
	dec (ix+8)	; 1341
	ret nz	; 1344
	ld l,(ix+1)	; 1345
	ld h,(ix+2)	; 1348
	ld e,(ix+3)	; 134B
	ld d,(ix+4)	; 134E
	or a	; 1351
	sbc hl,de	; 1352
	call loc_13A4	; 1354
	ld a,c	; 1357
	out (004h),a	; 1358
	rst 008h	; 135A
	push af	; 135B
	ld a,l	; 135C
	out (005h),a	; 135D
	rst 010h	; 135F
	pop af	; 1360
	inc a	; 1361
	out (004h),a	; 1362
	rst 008h	; 1364
	ld a,h	; 1365
	out (005h),a	; 1366
	ld a,(ix+7)	; 1368
	ld (ix+8),a	; 136B
	ld e,(ix+5)	; 136E
	ld d,000h	; 1371
	ld e,003h	; 1373
	ld d,000h	; 1375
	ld l,(ix+3)	; 1377
	ld h,(ix+4)	; 137A
	ld a,(0fe42h)	; 137D
	or a	; 1380
	jr z,loc_138A	; 1381
	sbc hl,de	; 1383
	call c,loc_1398	; 1385
	jr loc_1391	; 1388
loc_138A:
	ld a,(0fe43h)	; 138A
	or a	; 138D
	jr nz,loc_1397	; 138E
	add hl,de	; 1390
loc_1391:
	ld (ix+3),l	; 1391
	ld (ix+4),h	; 1394
loc_1397:
	ret	; 1397
loc_1398:
	ld (ix+0),000h	; 1398
	call Ssg_AllOff	; 139C
	xor a	; 139F
	ld (0fe1ch),a	; 13A0
	ret	; 13A3
loc_13A4:
	push hl	; 13A4
	push de	; 13A5
	ld de,00070h	; 13A6
	or a	; 13A9
	sbc hl,de	; 13AA
	jr c,loc_13B1	; 13AC
	pop de	; 13AE
	pop hl	; 13AF
	ret	; 13B0
loc_13B1:
	pop de	; 13B1
	pop hl	; 13B2
	push af	; 13B3
	ld a,001h	; 13B4
	ld (0fe43h),a	; 13B6
	ld hl,00070h	; 13B9
	pop af	; 13BC
	ret	; 13BD
loc_13BE:
	push hl	; 13BE
	push ix	; 13BF
	exx	; 13C1
	ld d,000h	; 13C2
	cp 003h	; 13C4
	jr c,loc_13D8	; 13C6
	ld c,006h	; 13C8
	ld hl,0fb65h	; 13CA
	sub 002h	; 13CD
	ld e,a	; 13CF
	add hl,de	; 13D0
	exx	; 13D1
	ld c,007h	; 13D2
	ld h,004h	; 13D4
	jr loc_13E4	; 13D6
loc_13D8:
	ld c,004h	; 13D8
	ld hl,0fadeh	; 13DA
	ld e,a	; 13DD
	add hl,de	; 13DE
	exx	; 13DF
	ld c,005h	; 13E0
	ld h,000h	; 13E2
loc_13E4:
	ld b,a	; 13E4
	ld a,028h	; 13E5
	out (004h),a	; 13E7
	rst 008h	; 13E9
	ld a,b	; 13EA
	or h	; 13EB
	or d	; 13EC
	out (005h),a	; 13ED
	rst 010h	; 13EF
	ld ix,0faceh	; 13F0
	ld (ix+8),a	; 13F4
	and 0f0h	; 13F7
	jp z,loc_144E	; 13F9
	ld a,e	; 13FC
	push af	; 13FD
	and 01fh	; 13FE
	ld e,a	; 1400
	ld d,000h	; 1401
	ld hl,dat_5AEF	; 1403
	add hl,de	; 1406
	add hl,de	; 1407
	ld e,(hl)	; 1408
	inc hl	; 1409
	ld d,(hl)	; 140A
	pop af	; 140B
	ex (sp),ix	; 140C
	push af	; 140E
	push hl	; 140F
	ld l,(ix+15)	; 1410
	ld h,000h	; 1413
	bit 7,l	; 1415
	jr z,loc_141A	; 1417
	dec h	; 1419
loc_141A:
	add hl,de	; 141A
	ex de,hl	; 141B
	pop hl	; 141C
	pop af	; 141D
	ex (sp),ix	; 141E
	rrca	; 1420
	rrca	; 1421
	and 038h	; 1422
	or d	; 1424
	ld d,a	; 1425
	ld a,0a4h	; 1426
	add a,b	; 1428
	exx	; 1429
	out (c),a	; 142A
	rst 008h	; 142C
	exx	; 142D
	out (c),d	; 142E
	rst 010h	; 1430
	ld a,0a0h	; 1431
	add a,b	; 1433
	exx	; 1434
	out (c),a	; 1435
	rst 008h	; 1437
	exx	; 1438
	out (c),e	; 1439
	rst 010h	; 143B
	push de	; 143C
	exx	; 143D
	ld e,070h	; 143E
	ld d,000h	; 1440
	add hl,de	; 1442
	pop de	; 1443
	ld (hl),e	; 1444
	inc hl	; 1445
	inc hl	; 1446
	inc hl	; 1447
	inc hl	; 1448
	ld (hl),d	; 1449
	exx	; 144A
	call loc_1D45	; 144B
loc_144E:
	pop ix	; 144E
	pop hl	; 1450
	ret	; 1451
loc_1452:
	call loc_1515	; 1452
	ret c	; 1455
	push hl	; 1456
	sub 005h	; 1457
	ld c,e	; 1459
	ex af,af'	; 145A
	ld a,d	; 145B
	or a	; 145C
	ld e,000h	; 145D
	ld (0fe49h),a	; 145F
	jr z,loc_146E	; 1462
	ex af,af'	; 1464
	ld hl,ChannelBits	; 1465
	ld e,a	; 1468
	ld d,000h	; 1469
	add hl,de	; 146B
	ld e,(hl)	; 146C
	ex af,af'	; 146D
loc_146E:
	ld a,007h	; 146E
	out (004h),a	; 1470
	rst 008h	; 1472
	in a,(005h)	; 1473
	cpl	; 1475
	or e	; 1476
	cpl	; 1477
	ld d,007h	; 1478
	ld e,a	; 147A
	call Ym_WriteA	; 147B
	ld e,c	; 147E
	ld d,000h	; 147F
	ld a,e	; 1481
	and 01fh	; 1482
	ld e,a	; 1484
	ld hl,dat_5B2F	; 1485
	add hl,de	; 1488
	add hl,de	; 1489
	ld e,(hl)	; 148A
	inc hl	; 148B
	ld d,(hl)	; 148C
	ld a,c	; 148D
	and 0e0h	; 148E
	jr z,loc_149C	; 1490
	rlca	; 1492
	rlca	; 1493
	rlca	; 1494
	ld b,a	; 1495
loc_1496:
	srl d	; 1496
	rr e	; 1498
	djnz loc_1496	; 149A
loc_149C:
	push af	; 149C
	ld a,(0fe3ch)	; 149D
	or a	; 14A0
	jr z,loc_14CD	; 14A1
	cp 005h	; 14A3
	jr z,loc_14C3	; 14A5
	cp 006h	; 14A7
	jr z,loc_14B7	; 14A9
	ld a,(0fe49h)	; 14AB
	or a	; 14AE
	jr z,loc_14CD	; 14AF
	ld (0f804h),de	; 14B1
	jr loc_14CD	; 14B5
loc_14B7:
	ld a,(0fe49h)	; 14B7
	or a	; 14BA
	jr z,loc_14CD	; 14BB
	ld (0f802h),de	; 14BD
	jr loc_14CD	; 14C1
loc_14C3:
	ld a,(0fe49h)	; 14C3
	or a	; 14C6
	jr z,loc_14CD	; 14C7
	ld (0f800h),de	; 14C9
loc_14CD:
	pop af	; 14CD
	ex af,af'	; 14CE
	add a,a	; 14CF
	ld h,a	; 14D0
	out (004h),a	; 14D1
	rst 008h	; 14D3
	ld a,e	; 14D4
	out (005h),a	; 14D5
	rst 010h	; 14D7
	ld a,h	; 14D8
	inc a	; 14D9
	out (004h),a	; 14DA
	rst 008h	; 14DC
	ld a,d	; 14DD
	out (005h),a	; 14DE
	rst 010h	; 14E0
	pop hl	; 14E1
	ret	; 14E2
loc_14E3:
	ld a,d	; 14E3
	or a	; 14E4
	jr z,loc_1503	; 14E5
	ld d,006h	; 14E7
	call Ym_WriteA	; 14E9
	ld a,007h	; 14EC
	out (004h),a	; 14EE
	rst 008h	; 14F0
	in a,(005h)	; 14F1
	cpl	; 14F3
	and 0c7h	; 14F4
	ld d,a	; 14F6
	ld a,(0fe1eh)	; 14F7
	or d	; 14FA
	cpl	; 14FB
	ld d,007h	; 14FC
	ld e,a	; 14FE
	call Ym_WriteA	; 14FF
	ret	; 1502
loc_1503:
	ld a,007h	; 1503
	out (004h),a	; 1505
	rst 008h	; 1507
	in a,(005h)	; 1508
	cpl	; 150A
	and 0c7h	; 150B
	cpl	; 150D
	ld d,007h	; 150E
	ld e,a	; 1510
	call Ym_WriteA	; 1511
	ret	; 1514
loc_1515:
	push af	; 1515
	push hl	; 1516
	cp 005h	; 1517
	jr z,loc_1529	; 1519
	cp 006h	; 151B
	jr z,loc_1524	; 151D
	ld hl,0f81ch	; 151F
	jr loc_152C	; 1522
loc_1524:
	ld hl,0f811h	; 1524
	jr loc_152C	; 1527
loc_1529:
	ld hl,0f806h	; 1529
loc_152C:
	xor a	; 152C
	or (hl)	; 152D
	jr nz,loc_1534	; 152E
	pop hl	; 1530
	pop af	; 1531
	or a	; 1532
	ret	; 1533
loc_1534:
	pop hl	; 1534
	pop af	; 1535
	scf	; 1536
	ret	; 1537
loc_1538:
	push hl	; 1538
	push ix	; 1539
	sub 008h	; 153B
	ld c,a	; 153D
	call EffectSlot_Get	; 153E
	jr c,loc_1568	; 1541
	ld a,(0fc3bh)	; 1543
	or a	; 1546
	jr z,loc_155B	; 1547
	ld a,(ix+7)	; 1549
	or a	; 154C
	jp z,loc_144E	; 154D
	ld a,d	; 1550
	or a	; 1551
	jp z,loc_16DA	; 1552
	ld a,c	; 1555
	call loc_2B64	; 1556
	jr loc_1577	; 1559
loc_155B:
	xor a	; 155B
	cp (ix+0)	; 155C
	jp nz,loc_144E	; 155F
	cp (ix+7)	; 1562
	jp nz,loc_144E	; 1565
loc_1568:
	ld a,d	; 1568
	or a	; 1569
	jp z,loc_16DA	; 156A
	ld a,(0fe27h)	; 156D
	or a	; 1570
	jr nz,loc_1577	; 1571
	ld a,c	; 1573
	call loc_2B64	; 1574
loc_1577:
	ld a,c	; 1577
	ex (sp),ix	; 1578
	bit 3,(ix+0)	; 157A
	ex (sp),ix	; 157E
	jp nz,loc_144E	; 1580
	call EffectBank18_Get	; 1583
	call loc_02E9	; 1586
	jp loc_144E	; 1589
loc_158C:
	push hl	; 158C
	push ix	; 158D
	ld a,b	; 158F
	ld (0fc3ah),a	; 1590
	ld a,(0fc3bh)	; 1593
	or a	; 1596
	jr z,loc_15A2	; 1597
	ld a,(0fc38h)	; 1599
	or a	; 159C
	jr nz,loc_15A9	; 159D
	jp loc_144E	; 159F
loc_15A2:
	ld a,(0fe33h)	; 15A2
	or a	; 15A5
	jp nz,loc_144E	; 15A6
loc_15A9:
	ld a,(0fc38h)	; 15A9
	or a	; 15AC
	jr nz,loc_15B7	; 15AD
	ld a,(0fa88h)	; 15AF
	or a	; 15B2
	jr z,loc_15BD	; 15B3
	jr loc_15C8	; 15B5
loc_15B7:
	ld a,(0fa89h)	; 15B7
	or a	; 15BA
	jr nz,loc_15C8	; 15BB
loc_15BD:
	push ix	; 15BD
	ld ix,0fc83h	; 15BF
	ld (ix+11),b	; 15C3
	pop ix	; 15C6
loc_15C8:
	ld a,d	; 15C8
	or a	; 15C9
	jp z,loc_1713	; 15CA
	push de	; 15CD
	exx	; 15CE
	pop de	; 15CF
	exx	; 15D0
	ld a,(ix+8)	; 15D1
	or a	; 15D4
	jp z,loc_1621	; 15D5
	cp 001h	; 15D8
	jp z,loc_1665	; 15DA
	call loc_175F	; 15DD
	push hl	; 15E0
	ld a,(0fe40h)	; 15E1
	call VoiceBank19_Get	; 15E4
	pop hl	; 15E7
	push iy	; 15E8
	ld iy,0fc83h	; 15EA
	exx	; 15EE
	ld a,(0fc38h)	; 15EF
	or a	; 15F2
	jr nz,loc_15FD	; 15F3
	ld a,(0fc34h)	; 15F5
	or a	; 15F8
	jr nz,loc_1608	; 15F9
	jr loc_1603	; 15FB
loc_15FD:
	ld a,(0fc35h)	; 15FD
	or a	; 1600
	jr nz,loc_1608	; 1601
loc_1603:
	push de	; 1603
	call loc_08B8	; 1604
	pop de	; 1607
loc_1608:
	ld a,d	; 1608
	cp 005h	; 1609
	jp z,loc_16A8	; 160B
	call loc_1F8B	; 160E
	ld a,(0fc3ah)	; 1611
	ld b,a	; 1614
	call loc_1DF8	; 1615
	exx	; 1618
	call loc_06D1	; 1619
	pop iy	; 161C
	jp loc_144E	; 161E
loc_1621:
	ld hl,(0fe40h)	; 1621
	call loc_1739	; 1624
	push hl	; 1627
	call VoiceBank19_Get	; 1628
	pop hl	; 162B
	push iy	; 162C
	ld iy,0fc83h	; 162E
	exx	; 1632
	ld a,(0fc38h)	; 1633
	or a	; 1636
	jr nz,loc_1641	; 1637
	ld a,(0fc34h)	; 1639
	or a	; 163C
	jr nz,loc_164C	; 163D
	jr loc_1647	; 163F
loc_1641:
	ld a,(0fc35h)	; 1641
	or a	; 1644
	jr nz,loc_164C	; 1645
loc_1647:
	push de	; 1647
	call loc_08B8	; 1648
	pop de	; 164B
loc_164C:
	ld a,d	; 164C
	cp 005h	; 164D
	jp z,loc_16A8	; 164F
	call loc_1F8B	; 1652
	ld a,(0fc3ah)	; 1655
	ld b,a	; 1658
	call loc_1DF8	; 1659
	exx	; 165C
	call loc_06D1	; 165D
	pop iy	; 1660
	jp loc_144E	; 1662
loc_1665:
	ld a,e	; 1665
	call VoiceBank19_Get	; 1666
	ld l,(ix+10)	; 1669
	ld h,(ix+11)	; 166C
	push iy	; 166F
	ld iy,0fc83h	; 1671
	exx	; 1675
	ld a,(0fc38h)	; 1676
	or a	; 1679
	jr nz,loc_1684	; 167A
	ld a,(0fc34h)	; 167C
	or a	; 167F
	jr nz,loc_168F	; 1680
	jr loc_168A	; 1682
loc_1684:
	ld a,(0fc35h)	; 1684
	or a	; 1687
	jr nz,loc_168F	; 1688
loc_168A:
	push de	; 168A
	call loc_08B8	; 168B
	pop de	; 168E
loc_168F:
	ld a,d	; 168F
	cp 005h	; 1690
	jp z,loc_16A8	; 1692
	call loc_1F8B	; 1695
	ld a,(0fc3ah)	; 1698
	ld b,a	; 169B
	call loc_1DF8	; 169C
	exx	; 169F
	call loc_06D1	; 16A0
	pop iy	; 16A3
	jp loc_144E	; 16A5
loc_16A8:
	exx	; 16A8
	call loc_0792	; 16A9
	pop iy	; 16AC
	jp loc_144E	; 16AE
loc_16B1:
	or a	; 16B1
	jp z,loc_1503	; 16B2
	cp 005h	; 16B5
	jr nc,loc_16BC	; 16B7
	jp loc_13BE	; 16B9
loc_16BC:
	cp 008h	; 16BC
	jr nc,loc_16C3	; 16BE
	jp loc_1452	; 16C0
loc_16C3:
	cp 00eh	; 16C3
	jp z,loc_16FF	; 16C5
	push hl	; 16C8
	push ix	; 16C9
	sub 008h	; 16CB
	ld c,a	; 16CD
	call EffectSlot_Get	; 16CE
	jr c,loc_16DA	; 16D1
	xor a	; 16D3
	or (ix+0)	; 16D4
	jp nz,loc_16FB	; 16D7
loc_16DA:
	ld a,c	; 16DA
	ld hl,ChannelBits	; 16DB
	ld e,a	; 16DE
	ld d,000h	; 16DF
	add hl,de	; 16E1
	ld e,(hl)	; 16E2
	ld b,e	; 16E3
	ex af,af'	; 16E4
	ld a,080h	; 16E5
	or e	; 16E7
	ld d,000h	; 16E8
	ld e,a	; 16EA
	call Ym_WriteB	; 16EB
	ex af,af'	; 16EE
	ld e,b	; 16EF
	ld d,01ch	; 16F0
	call Ym_WriteA	; 16F2
	ld de,01c00h	; 16F5
	call Ym_WriteA	; 16F8
loc_16FB:
	pop ix	; 16FB
	pop hl	; 16FD
	ret	; 16FE
loc_16FF:
	ld a,(0fc3bh)	; 16FF
	or a	; 1702
	jr nz,loc_170C	; 1703
	ld a,(0fe33h)	; 1705
	or a	; 1708
	ret nz	; 1709
	jr loc_1710	; 170A
loc_170C:
	ld a,(0fc38h)	; 170C
	ret z	; 170F
loc_1710:
	push hl	; 1710
	push ix	; 1711
loc_1713:
	push iy	; 1713
	ld de,01100h	; 1715
	call Ym_WriteA	; 1718
	pop iy	; 171B
	pop ix	; 171D
	pop hl	; 171F
	ret	; 1720
loc_1721:
	push de	; 1721
	ld l,a	; 1722
	ld h,000h	; 1723
	add hl,hl	; 1725
	add hl,hl	; 1726
	add hl,hl	; 1727
	ld de,dat_57BE	; 1728
	add hl,de	; 172B
	pop de	; 172C
	ret	; 172D
loc_172E:
	push de	; 172E
	ld e,a	; 172F
	ld d,000h	; 1730
	ld hl,dat_56FE	; 1732
	add hl,de	; 1735
	ld a,(hl)	; 1736
	pop de	; 1737
	ret	; 1738
loc_1739:
	ld a,e	; 1739
	ld c,e	; 173A
	and 0e0h	; 173B
	rrca	; 173D
	ld b,a	; 173E
	rrca	; 173F
	rrca	; 1740
	rrca	; 1741
	rrca	; 1742
	ld e,a	; 1743
	ld d,000h	; 1744
	add hl,de	; 1746
	ex af,af'	; 1747
	ld a,(hl)	; 1748
	ex af,af'	; 1749
	ld hl,dat_586E	; 174A
	ld a,c	; 174D
	and 00fh	; 174E
	or b	; 1750
	ld e,a	; 1751
	ld d,000h	; 1752
	add hl,de	; 1754
	add hl,de	; 1755
	ld e,(hl)	; 1756
	inc hl	; 1757
	ld h,(hl)	; 1758
	ld l,e	; 1759
	ex af,af'	; 175A
	ld c,a	; 175B
	ex af,af'	; 175C
	ld a,c	; 175D
	ret	; 175E
loc_175F:
	ld a,e	; 175F
	ld c,e	; 1760
	and 0e0h	; 1761
	sub 040h	; 1763
	rrca	; 1765
	and 070h	; 1766
	ld e,a	; 1768
	ld a,c	; 1769
	and 00fh	; 176A
	or e	; 176C
	ld e,a	; 176D
	ld d,000h	; 176E
	ld hl,dat_573E	; 1770
	add hl,de	; 1773
	add hl,de	; 1774
	ld e,(hl)	; 1775
	inc hl	; 1776
	ld h,(hl)	; 1777
	ld l,e	; 1778
	ret	; 1779
loc_177A:
	ld de,0273fh	; 177A
	call Ym_WriteA	; 177D
	ret	; 1780
	ld de,02700h	; 1781 not referenced
	call Ym_WriteA	; 1784 not referenced
	ret	; 1787 not referenced
	ld de,0273ah	; 1788 not referenced
	call Ym_WriteA	; 178B not referenced
	ret	; 178E not referenced
loc_178F:
	ld de,02735h	; 178F
	call Ym_WriteA	; 1792
	ret	; 1795
loc_1796:
	ld de,0271fh	; 1796
	call Ym_WriteA	; 1799
	ret	; 179C
loc_179D:
	ld de,Music37_TimerA	; 179D
	call Ym_WriteA	; 17A0
	ret	; 17A3
loc_17A4:
	ret	; 17A4
loc_17A5:
	push bc	; 17A5
	push de	; 17A6
	push hl	; 17A7
	pop hl	; 17A8
	pop de	; 17A9
	pop bc	; 17AA
	ret	; 17AB
; Fm_LoadPatch [C] A = instrument number in FmPatches
Fm_LoadPatch:
	push af	; 17AC
	push ix	; 17AD
	push hl	; 17AF
	ld l,a	; 17B0
	ld h,000h	; 17B1
	add hl,hl	; 17B3
	add hl,hl	; 17B4
	push hl	; 17B5
	add hl,hl	; 17B6
	add hl,hl	; 17B7
	push hl	; 17B8
	add hl,hl	; 17B9
	pop de	; 17BA
	add hl,de	; 17BB
	pop de	; 17BC
	add hl,de	; 17BD
	ld de,FmPatches	; 17BE
	add hl,de	; 17C1
	push hl	; 17C2
	pop ix	; 17C3
	ld a,c	; 17C5
	cp 005h	; 17C6
	jp nc,loc_192A	; 17C8
	or a	; 17CB
	jp z,loc_192A	; 17CC
	cp 003h	; 17CF
	ld hl,0fadeh	; 17D1
	jr c,loc_17DB	; 17D4
	ld hl,0fb65h	; 17D6
	sub 002h	; 17D9
loc_17DB:
	ld e,a	; 17DB
	ld d,000h	; 17DC
	add hl,de	; 17DE
	push hl	; 17DF
	ld bc,00004h	; 17E0
	ld a,(ix+2)	; 17E3
	cp 004h	; 17E6
	call nc,loc_192F	; 17E8
	rrca	; 17EB
	rrca	; 17EC
	rrca	; 17ED
	rrca	; 17EE
	or (ix+6)	; 17EF
	ld (hl),a	; 17F2
	add hl,bc	; 17F3
	ld a,(ix+4)	; 17F4
	cp 004h	; 17F7
	call nc,loc_192F	; 17F9
	rrca	; 17FC
	rrca	; 17FD
	rrca	; 17FE
	rrca	; 17FF
	or (ix+8)	; 1800
	ld (hl),a	; 1803
	add hl,bc	; 1804
	ld a,(ix+3)	; 1805
	cp 004h	; 1808
	call nc,loc_192F	; 180A
	rrca	; 180D
	rrca	; 180E
	rrca	; 180F
	rrca	; 1810
	or (ix+7)	; 1811
	ld (hl),a	; 1814
	add hl,bc	; 1815
	ld a,(ix+5)	; 1816
	cp 004h	; 1819
	call nc,loc_192F	; 181B
	rrca	; 181E
	rrca	; 181F
	rrca	; 1820
	rrca	; 1821
	or (ix+9)	; 1822
	ld (hl),a	; 1825
	add hl,bc	; 1826
	push de	; 1827
	push hl	; 1828
	ld d,000h	; 1829
	ld e,(ix+1)	; 182B
	ld hl,dat_2B95	; 182E
	add hl,de	; 1831
	ld e,(hl)	; 1832
	pop hl	; 1833
	bit 0,e	; 1834
	jr nz,loc_183C	; 1836
	ld a,(ix+10)	; 1838
	ld (hl),a	; 183B
loc_183C:
	add hl,bc	; 183C
	bit 2,e	; 183D
	jr nz,loc_1845	; 183F
	ld a,(ix+12)	; 1841
	ld (hl),a	; 1844
loc_1845:
	add hl,bc	; 1845
	bit 1,e	; 1846
	jr nz,loc_184E	; 1848
	ld a,(ix+11)	; 184A
	ld (hl),a	; 184D
loc_184E:
	add hl,bc	; 184E
	bit 3,e	; 184F
	jr nz,loc_1857	; 1851
	ld a,(ix+13)	; 1853
	ld (hl),a	; 1856
loc_1857:
	add hl,bc	; 1857
	pop de	; 1858
	ld a,(ix+14)	; 1859
	rrca	; 185C
	rrca	; 185D
	or (ix+18)	; 185E
	ld (hl),a	; 1861
	add hl,bc	; 1862
	ld a,(ix+16)	; 1863
	rrca	; 1866
	rrca	; 1867
	or (ix+20)	; 1868
	ld (hl),a	; 186B
	add hl,bc	; 186C
	ld a,(ix+15)	; 186D
	rrca	; 1870
	rrca	; 1871
	or (ix+19)	; 1872
	ld (hl),a	; 1875
	add hl,bc	; 1876
	ld a,(ix+17)	; 1877
	rrca	; 187A
	rrca	; 187B
	or (ix+21)	; 187C
	ld (hl),a	; 187F
	add hl,bc	; 1880
	xor a	; 1881
	bit 0,(ix+51)	; 1882
	jr z,loc_188A	; 1886
	ld a,080h	; 1888
loc_188A:
	or (ix+22)	; 188A
	ld (hl),a	; 188D
	add hl,bc	; 188E
	xor a	; 188F
	bit 2,(ix+51)	; 1890
	jr z,loc_1898	; 1894
	ld a,080h	; 1896
loc_1898:
	or (ix+24)	; 1898
	ld (hl),a	; 189B
	add hl,bc	; 189C
	xor a	; 189D
	bit 1,(ix+51)	; 189E
	jr z,loc_18A6	; 18A2
	ld a,080h	; 18A4
loc_18A6:
	or (ix+23)	; 18A6
	ld (hl),a	; 18A9
	add hl,bc	; 18AA
	xor a	; 18AB
	bit 3,(ix+51)	; 18AC
	jr z,loc_18B4	; 18B0
	ld a,080h	; 18B2
loc_18B4:
	or (ix+25)	; 18B4
	ld (hl),a	; 18B7
	add hl,bc	; 18B8
	ld a,(ix+26)	; 18B9
	ld (hl),a	; 18BC
	add hl,bc	; 18BD
	ld a,(ix+28)	; 18BE
	ld (hl),a	; 18C1
	add hl,bc	; 18C2
	ld a,(ix+27)	; 18C3
	ld (hl),a	; 18C6
	add hl,bc	; 18C7
	ld a,(ix+29)	; 18C8
	ld (hl),a	; 18CB
	add hl,bc	; 18CC
	ld a,(ix+30)	; 18CD
	rrca	; 18D0
	rrca	; 18D1
	rrca	; 18D2
	rrca	; 18D3
	or (ix+34)	; 18D4
	ld (hl),a	; 18D7
	add hl,bc	; 18D8
	ld a,(ix+32)	; 18D9
	rrca	; 18DC
	rrca	; 18DD
	rrca	; 18DE
	rrca	; 18DF
	or (ix+36)	; 18E0
	ld (hl),a	; 18E3
	add hl,bc	; 18E4
	ld a,(ix+31)	; 18E5
	rrca	; 18E8
	rrca	; 18E9
	rrca	; 18EA
	rrca	; 18EB
	or (ix+35)	; 18EC
	ld (hl),a	; 18EF
	add hl,bc	; 18F0
	ld a,(ix+33)	; 18F1
	rrca	; 18F4
	rrca	; 18F5
	rrca	; 18F6
	rrca	; 18F7
	or (ix+37)	; 18F8
	ld (hl),a	; 18FB
	add hl,bc	; 18FC
	ld a,(ix+38)	; 18FD
	ld (hl),a	; 1900
	add hl,bc	; 1901
	ld a,(ix+40)	; 1902
	ld (hl),a	; 1905
	add hl,bc	; 1906
	ld a,(ix+39)	; 1907
	ld (hl),a	; 190A
	add hl,bc	; 190B
	ld a,(ix+41)	; 190C
	ld (hl),a	; 190F
	pop hl	; 1910
	ld de,00080h	; 1911
	add hl,de	; 1914
	ld a,(ix+0)	; 1915
	rlca	; 1918
	rlca	; 1919
	rlca	; 191A
	or (ix+1)	; 191B
	ld (hl),a	; 191E
	add hl,bc	; 191F
	ld a,(hl)	; 1920
	and 0c0h	; 1921
	or (ix+50)	; 1923
	ld (hl),a	; 1926
	call loc_1934	; 1927
loc_192A:
	pop hl	; 192A
	pop ix	; 192B
	pop af	; 192D
	ret	; 192E
loc_192F:
	neg	; 192F
	or 004h	; 1931
	ret	; 1933
loc_1934:
	push iy	; 1934
	ld a,(0fe3ch)	; 1936
	ld b,a	; 1939
	ld iy,0fc83h	; 193A
	ld de,00010h	; 193E
loc_1941:
	add iy,de	; 1941
	djnz loc_1941	; 1943
	ld a,(ix+42)	; 1945
	ld (iy+2),a	; 1948
	ld a,(ix+43)	; 194B
	ld (iy+3),a	; 194E
	ld a,(ix+44)	; 1951
	ld (iy+0),a	; 1954
	ld a,(ix+45)	; 1957
	ld (iy+1),a	; 195A
	ld (iy+8),000h	; 195D
	ld b,(ix+46)	; 1961
	ld e,(ix+47)	; 1964
	ld d,000h	; 1967
	call loc_197B	; 1969
	ld (iy+4),e	; 196C
	ld (iy+5),d	; 196F
	ld a,(ix+48)	; 1972
	ld (iy+15),a	; 1975
	pop iy	; 1978
	ret	; 197A
loc_197B:
	ld hl,00000h	; 197B
	ld a,b	; 197E
	or a	; 197F
	jp z,loc_198D	; 1980
	ld a,e	; 1983
	or a	; 1984
	call m,loc_1991	; 1985
loc_1988:
	add hl,de	; 1988
	djnz loc_1988	; 1989
	ex de,hl	; 198B
	ret	; 198C
loc_198D:
	ld de,00000h	; 198D
	ret	; 1990
loc_1991:
	ld d,0ffh	; 1991
	ret	; 1993
loc_1994:
	cp 005h	; 1994
	ret nc	; 1996
	or a	; 1997
	ret z	; 1998
	push hl	; 1999
	cp 003h	; 199A
	jr c,loc_19A2	; 199C
	sub 002h	; 199E
	jr loc_19B7	; 19A0
loc_19A2:
	ld hl,0fadeh	; 19A2
	ld e,a	; 19A5
	ld d,000h	; 19A6
	add hl,de	; 19A8
	push hl	; 19A9
	exx	; 19AA
	pop hl	; 19AB
	ld c,004h	; 19AC
	ld b,a	; 19AE
	exx	; 19AF
	ld c,030h	; 19B0
	add a,c	; 19B2
	ld c,005h	; 19B3
	jr loc_19CA	; 19B5
loc_19B7:
	ld hl,0fb65h	; 19B7
	ld e,a	; 19BA
	ld d,000h	; 19BB
	add hl,de	; 19BD
	push hl	; 19BE
	exx	; 19BF
	pop hl	; 19C0
	ld c,006h	; 19C1
	ld b,a	; 19C3
	exx	; 19C4
	ld c,030h	; 19C5
	add a,c	; 19C7
	ld c,007h	; 19C8
loc_19CA:
	ld b,007h	; 19CA
loc_19CC:
	push bc	; 19CC
	ld b,004h	; 19CD
loc_19CF:
	exx	; 19CF
	out (c),a	; 19D0
	rst 008h	; 19D2
	exx	; 19D3
	outi	; 19D4
	rst 010h	; 19D6
	inc hl	; 19D7
	inc hl	; 19D8
	inc hl	; 19D9
	add a,004h	; 19DA
	inc b	; 19DC
	djnz loc_19CF	; 19DD
	pop bc	; 19DF
	djnz loc_19CC	; 19E0
	exx	; 19E2
	ld de,00080h	; 19E3
	add hl,de	; 19E6
	ld a,0b0h	; 19E7
	add a,b	; 19E9
	out (c),a	; 19EA
	rst 008h	; 19EC
	ld a,(hl)	; 19ED
	exx	; 19EE
	out (c),a	; 19EF
	rst 010h	; 19F1
	exx	; 19F2
	inc hl	; 19F3
	inc hl	; 19F4
	inc hl	; 19F5
	inc hl	; 19F6
	ld a,0b4h	; 19F7
	add a,b	; 19F9
	out (c),a	; 19FA
	rst 008h	; 19FC
	ld a,(hl)	; 19FD
	exx	; 19FE
	out (c),a	; 19FF
	rst 010h	; 1A01
	pop hl	; 1A02
	ret	; 1A03
loc_1A04:
	push af	; 1A04
	ld b,(iy+2)	; 1A05
	ld a,(0fe38h)	; 1A08
	add a,b	; 1A0B
	ld (0fe38h),a	; 1A0C
	jr nc,loc_1A1C	; 1A0F
	ld a,(0fe39h)	; 1A11
	add a,0ffh	; 1A14
	ld (0fe39h),a	; 1A16
	call c,loc_1A1E	; 1A19
loc_1A1C:
	pop af	; 1A1C
	ret	; 1A1D
loc_1A1E:
	ld a,(iy+0)	; 1A1E
	and 028h	; 1A21
	cp 028h	; 1A23
	jp z,loc_1B87	; 1A25
	ld a,001h	; 1A28
	add a,(iy+1)	; 1A2A
	ld (iy+1),a	; 1A2D
	ld a,03ch	; 1A30
	cp (iy+1)	; 1A32
	call c,loc_1AD7	; 1A35
	ld a,05ah	; 1A38
	cp (iy+1)	; 1A3A
	call c,loc_1ABC	; 1A3D
	push ix	; 1A40
	ld ix,0fd2ch	; 1A42
	dec (ix+2)	; 1A46
	call z,loc_1AB3	; 1A49
	call m,loc_1AB3	; 1A4C
	ld ix,0fd3ch	; 1A4F
	dec (ix+2)	; 1A53
	call z,loc_1AB3	; 1A56
	call m,loc_1AB3	; 1A59
	ld ix,0fd4ch	; 1A5C
	dec (ix+2)	; 1A60
	call z,loc_1AB3	; 1A63
	call m,loc_1AB3	; 1A66
	ld ix,0fd5ch	; 1A69
	dec (ix+2)	; 1A6D
	call z,loc_1AB3	; 1A70
	call m,loc_1AB3	; 1A73
	ld ix,0fd6ch	; 1A76
	dec (ix+2)	; 1A7A
	call z,loc_1AB3	; 1A7D
	call m,loc_1AB3	; 1A80
	ld ix,0fd7ch	; 1A83
	dec (ix+2)	; 1A87
	call z,loc_1AB3	; 1A8A
	call m,loc_1AB3	; 1A8D
	pop ix	; 1A90
	push ix	; 1A92
	ld ix,0fd8ch	; 1A94
	ld a,(ix+2)	; 1A98
	sub 005h	; 1A9B
	bit 7,a	; 1A9D
	call nz,loc_1AD5	; 1A9F
	ld (ix+2),a	; 1AA2
	pop ix	; 1AA5
	ld a,(iy+7)	; 1AA7
	sub 006h	; 1AAA
	call c,loc_1ACE	; 1AAC
	ld (iy+7),a	; 1AAF
	ret	; 1AB2
loc_1AB3:
	ld (ix+2),000h	; 1AB3
	ld (ix+1),000h	; 1AB7
	ret	; 1ABB
loc_1ABC:
	ld (iy+1),07eh	; 1ABC
	set 3,(iy+0)	; 1AC0
	ret	; 1AC4
	ld (iy+6),001h	; 1AC5 not referenced
	set 4,(iy+0)	; 1AC9 not referenced
	ret	; 1ACD not referenced
loc_1ACE:
	ld a,000h	; 1ACE
	set 5,(iy+0)	; 1AD0
	ret	; 1AD4
loc_1AD5:
	xor a	; 1AD5
	ret	; 1AD6
loc_1AD7:
	push hl	; 1AD7
	xor a	; 1AD8
	ld (0fd2dh),a	; 1AD9
	ld (0fd3dh),a	; 1ADC
	ld (0fd4dh),a	; 1ADF
	ld (0fd5dh),a	; 1AE2
	ld (0fd6dh),a	; 1AE5
	ld (0fd7dh),a	; 1AE8
	pop hl	; 1AEB
	ret	; 1AEC
loc_1AED:
	bit 0,(ix+1)	; 1AED
	ret z	; 1AF1
	ld a,(iy+1)	; 1AF2
	add a,(ix+2)	; 1AF5
	add a,(ix+3)	; 1AF8
	jr c,loc_1B01	; 1AFB
	cp 07fh	; 1AFD
	jr c,loc_1B07	; 1AFF
loc_1B01:
	ld (ix+1),000h	; 1B01
	ld a,078h	; 1B05
loc_1B07:
	ld b,a	; 1B07
	ld a,(0fe3ch)	; 1B08
	call loc_2ACB	; 1B0B
	ret	; 1B0E
loc_1B0F:
	bit 0,(ix+1)	; 1B0F
	ret z	; 1B13
	ld a,(ix+2)	; 1B14
	sub (ix+3)	; 1B17
	jr nc,loc_1B1E	; 1B1A
	ld a,001h	; 1B1C
loc_1B1E:
	push af	; 1B1E
	push ix	; 1B1F
	ld a,(0fe3ch)	; 1B21
	sub 008h	; 1B24
	call EffectSlot_Get	; 1B26
	jr c,loc_1B36	; 1B29
	xor a	; 1B2B
	or (ix+7)	; 1B2C
	jr nz,loc_1B4A	; 1B2F
	or (ix+0)	; 1B31
	jr nz,loc_1B4A	; 1B34
loc_1B36:
	pop ix	; 1B36
	pop af	; 1B38
	ld b,a	; 1B39
	ld a,(ix+1)	; 1B3A
	and 0c0h	; 1B3D
	or b	; 1B3F
	ld b,a	; 1B40
	ld a,(0fe3ch)	; 1B41
	sub 008h	; 1B44
	call loc_2B64	; 1B46
	ret	; 1B49
loc_1B4A:
	pop ix	; 1B4A
	pop af	; 1B4C
	ret	; 1B4D
loc_1B4E:
	bit 0,(ix+1)	; 1B4E
	ret z	; 1B52
	ld a,(iy+7)	; 1B53
	bit 7,(ix+2)	; 1B56
	jr nz,loc_1B63	; 1B5A
	add a,(ix+2)	; 1B5C
	jr c,loc_1B78	; 1B5F
	jr loc_1B69	; 1B61
loc_1B63:
	add a,(ix+2)	; 1B63
	jp m,loc_1B78	; 1B66
loc_1B69:
	sub (ix+3)	; 1B69
	jr c,loc_1B78	; 1B6C
	sub (ix+3)	; 1B6E
	jr c,loc_1B78	; 1B71
	sub (ix+3)	; 1B73
	jr nc,loc_1B7D	; 1B76
loc_1B78:
	ld (ix+1),000h	; 1B78
	xor a	; 1B7C
loc_1B7D:
	ld b,a	; 1B7D
	ld a,(0fe33h)	; 1B7E
	or a	; 1B81
	ret nz	; 1B82
	call loc_2B81	; 1B83
	ret	; 1B86
loc_1B87:
	ld a,(iy+0)	; 1B87
	and 0c7h	; 1B8A
	ld (iy+0),a	; 1B8C
	xor a	; 1B8F
	ld (0fe27h),a	; 1B90
	jp loc_28FC	; 1B93
loc_1B96:
	cp 005h	; 1B96
	ret nc	; 1B98
	ld b,a	; 1B99
	dec a	; 1B9A
	ld e,a	; 1B9B
	ld d,000h	; 1B9C
	ld hl,0fc3dh	; 1B9E
	add hl,de	; 1BA1
	ld a,(hl)	; 1BA2
	or a	; 1BA3
	ret nz	; 1BA4
	ex af,af'	; 1BA5
	ld a,b	; 1BA6
	ex af,af'	; 1BA7
	call loc_1D6B	; 1BA8
	ld e,(iy+4)	; 1BAB
	ld d,(iy+5)	; 1BAE
	ld hl,00000h	; 1BB1
	or a	; 1BB4
	sbc hl,de	; 1BB5
	ret z	; 1BB7
	bit 2,(iy+8)	; 1BB8
	ret nz	; 1BBC
	bit 4,(iy+8)	; 1BBD
	jr nz,loc_1BD3	; 1BC1
	bit 3,(iy+8)	; 1BC3
	jr nz,loc_1BD3	; 1BC7
	dec (iy+14)	; 1BC9
	ret nz	; 1BCC
	ld a,(iy+3)	; 1BCD
	ld (iy+14),a	; 1BD0
loc_1BD3:
	set 4,(iy+8)	; 1BD3
	res 0,(iy+8)	; 1BD7
	dec (iy+10)	; 1BDB
	ret nz	; 1BDE
	ld a,(iy+15)	; 1BDF
	ld (iy+10),a	; 1BE2
	ld hl,01cf9h	; 1BE5
	push hl	; 1BE8
	ld c,(iy+0)	; 1BE9
	ld b,(iy+1)	; 1BEC
	ld a,d	; 1BEF
	or a	; 1BF0
	jp p,loc_1C00	; 1BF1
	ld hl,00000h	; 1BF4
	or a	; 1BF7
	sbc hl,bc	; 1BF8
	ld c,l	; 1BFA
	ld b,h	; 1BFB
	set 0,(iy+8)	; 1BFC
loc_1C00:
	ld l,(iy+6)	; 1C00
	ld h,(iy+7)	; 1C03
	ld a,(iy+2)	; 1C06
	or a	; 1C09
	jp z,loc_1C26	; 1C0A
	cp 001h	; 1C0D
	jp z,loc_1C3D	; 1C0F
	cp 002h	; 1C12
	jp z,loc_1C60	; 1C14
	cp 003h	; 1C17
	jp z,loc_1C97	; 1C19
	cp 004h	; 1C1C
	jp z,loc_1CB3	; 1C1E
	jp loc_1CD0	; 1C21
loc_1C24:
	ex de,hl	; 1C24
	ret	; 1C25
loc_1C26:
	add hl,bc	; 1C26
	ld c,l	; 1C27
	ld b,h	; 1C28
	or a	; 1C29
	bit 0,(iy+8)	; 1C2A
	call nz,loc_1C24	; 1C2E
	sbc hl,de	; 1C31
	call p,loc_1CF1	; 1C33
	ld (iy+6),c	; 1C36
	ld (iy+7),b	; 1C39
	ret	; 1C3C
loc_1C3D:
	bit 1,(iy+8)	; 1C3D
	jr nz,loc_1C53	; 1C41
	call loc_1C66	; 1C43
	bit 1,(iy+8)	; 1C46
	jr nz,loc_1C5C	; 1C4A
loc_1C4C:
	ld c,(iy+4)	; 1C4C
	ld b,(iy+5)	; 1C4F
	ret	; 1C52
loc_1C53:
	call loc_1C7D	; 1C53
	bit 1,(iy+8)	; 1C56
	jr z,loc_1C4C	; 1C5A
loc_1C5C:
	ld bc,00000h	; 1C5C
	ret	; 1C5F
loc_1C60:
	bit 1,(iy+8)	; 1C60
	jr nz,loc_1C7D	; 1C64
loc_1C66:
	add hl,bc	; 1C66
	ld c,l	; 1C67
	ld b,h	; 1C68
	or a	; 1C69
	bit 0,(iy+8)	; 1C6A
	call nz,loc_1C24	; 1C6E
	sbc hl,de	; 1C71
	call p,loc_1CE6	; 1C73
	ld (iy+6),c	; 1C76
	ld (iy+7),b	; 1C79
	ret	; 1C7C
loc_1C7D:
	sbc hl,bc	; 1C7D
	ld c,l	; 1C7F
	ld b,h	; 1C80
	ld de,00000h	; 1C81
	bit 0,(iy+8)	; 1C84
	call nz,loc_1C24	; 1C88
	sbc hl,de	; 1C8B
	call m,loc_1CF1	; 1C8D
	ld (iy+6),c	; 1C90
	ld (iy+7),b	; 1C93
	ret	; 1C96
loc_1C97:
	push de	; 1C97
	ld e,(iy+9)	; 1C98
	ld d,000h	; 1C9B
	ld a,(de)	; 1C9D
	inc e	; 1C9E
	ld (iy+9),e	; 1C9F
	pop de	; 1CA2
	bit 1,a	; 1CA3
	jr nz,loc_1CAF	; 1CA5
	bit 1,(iy+8)	; 1CA7
	jr z,loc_1C66	; 1CAB
	jr loc_1C7D	; 1CAD
loc_1CAF:
	ld bc,00000h	; 1CAF
	ret	; 1CB2
loc_1CB3:
	bit 1,(iy+8)	; 1CB3
	jr nz,loc_1CC3	; 1CB7
	call loc_1CE6	; 1CB9
	ld (iy+6),c	; 1CBC
	ld (iy+7),b	; 1CBF
	ret	; 1CC2
loc_1CC3:
	call loc_1C7D	; 1CC3
	bit 1,(iy+8)	; 1CC6
	ret nz	; 1CCA
	set 2,(iy+8)	; 1CCB
	ret	; 1CCF
loc_1CD0:
	bit 1,(iy+8)	; 1CD0
	jr nz,loc_1CD9	; 1CD4
	jp loc_1C66	; 1CD6
loc_1CD9:
	call loc_1C7D	; 1CD9
	bit 1,(iy+8)	; 1CDC
	ret nz	; 1CE0
	set 2,(iy+8)	; 1CE1
	ret	; 1CE5
loc_1CE6:
	set 1,(iy+8)	; 1CE6
	ld c,(iy+4)	; 1CEA
	ld b,(iy+5)	; 1CED
	ret	; 1CF0
loc_1CF1:
	res 1,(iy+8)	; 1CF1
	ld bc,00000h	; 1CF5
	ret	; 1CF8
	ex af,af'	; 1CF9 not referenced
	ld d,a	; 1CFA not referenced
	ex af,af'	; 1CFB not referenced
	ld a,d	; 1CFC not referenced
	call loc_1D28	; 1CFD not referenced
	add hl,bc	; 1D00 not referenced
	ex af,af'	; 1D01 not referenced
	cp 003h	; 1D02 not referenced
	jr nc,loc_1D16	; 1D04 not referenced
	ld e,0a4h	; 1D06 not referenced
	add a,e	; 1D08 not referenced
	ld d,a	; 1D09 not referenced
	ld e,h	; 1D0A not referenced
	call Ym_WriteA	; 1D0B not referenced
	sub 004h	; 1D0E not referenced
	ld d,a	; 1D10 not referenced
	ld e,l	; 1D11 not referenced
	call Ym_WriteA	; 1D12 not referenced
	ret	; 1D15 not referenced
loc_1D16:
	sub 002h	; 1D16 not referenced
	ld e,0a4h	; 1D18 not referenced
	add a,e	; 1D1A not referenced
	ld d,a	; 1D1B not referenced
	ld e,h	; 1D1C not referenced
	call Ym_WriteB	; 1D1D not referenced
	sub 004h	; 1D20 not referenced
	ld d,a	; 1D22 not referenced
	ld e,l	; 1D23 not referenced
	call Ym_WriteB	; 1D24 not referenced
	ret	; 1D27 not referenced
loc_1D28:
	ld hl,0fadeh	; 1D28 not referenced
	cp 003h	; 1D2B not referenced
	jr c,loc_1D34	; 1D2D not referenced
	ld hl,0fb65h	; 1D2F not referenced
	sub 002h	; 1D32 not referenced
loc_1D34:
	ld e,a	; 1D34 not referenced
	ld d,000h	; 1D35 not referenced
	add hl,de	; 1D37 not referenced
	ld e,070h	; 1D38 not referenced
	ld d,000h	; 1D3A not referenced
	add hl,de	; 1D3C not referenced
	ld e,(hl)	; 1D3D not referenced
	inc hl	; 1D3E not referenced
	inc hl	; 1D3F not referenced
	inc hl	; 1D40 not referenced
	inc hl	; 1D41 not referenced
	ld d,(hl)	; 1D42 not referenced
	ex de,hl	; 1D43 not referenced
	ret	; 1D44 not referenced
loc_1D45:
	push iy	; 1D45
	ld a,(0fe3ch)	; 1D47
	ld b,a	; 1D4A
	call loc_1D6B	; 1D4B
	ld a,(iy+3)	; 1D4E
	or a	; 1D51
	jr z,loc_1D64	; 1D52
	ld (iy+14),a	; 1D54
	ld (iy+8),000h	; 1D57
	ld a,(iy+15)	; 1D5B
	ld (iy+10),a	; 1D5E
	pop iy	; 1D61
	ret	; 1D63
loc_1D64:
	set 3,(iy+8)	; 1D64
	pop iy	; 1D68
	ret	; 1D6A
loc_1D6B:
	ld iy,0fc83h	; 1D6B
	ld de,00010h	; 1D6F
loc_1D72:
	add iy,de	; 1D72
	djnz loc_1D72	; 1D74
	ret	; 1D76
loc_1D77:
	ld a,(0fe33h)	; 1D77
	or a	; 1D7A
	jr nz,loc_1D84	; 1D7B
	ld a,(0fa88h)	; 1D7D
	or a	; 1D80
	ret z	; 1D81
	jr loc_1D89	; 1D82
loc_1D84:
	ld a,(0fa89h)	; 1D84
	or a	; 1D87
	ret z	; 1D88
loc_1D89:
	ld a,(0faa2h)	; 1D89
	or a	; 1D8C
	ret nz	; 1D8D
	ld a,(0fa9ch)	; 1D8E
	or a	; 1D91
	ret z	; 1D92
	cp 002h	; 1D93
	jr z,loc_1DC0	; 1D95
	ld a,(0faa3h)	; 1D97
	dec a	; 1D9A
	ld (0faa3h),a	; 1D9B
	ret nz	; 1D9E
	ld a,(0fa9eh)	; 1D9F
	ld c,a	; 1DA2
	ld a,(0faa1h)	; 1DA3
	ld (0faa3h),a	; 1DA6
	ld a,(0fa9fh)	; 1DA9
	ld b,a	; 1DAC
	ld a,(0faa0h)	; 1DAD
	sub b	; 1DB0
	jr c,loc_1DE9	; 1DB1
	cp c	; 1DB3
	jr c,loc_1DE9	; 1DB4
	ld (0faa0h),a	; 1DB6
	ld d,01bh	; 1DB9
	ld e,a	; 1DBB
	call Ym_WriteA	; 1DBC
	ret	; 1DBF
loc_1DC0:
	ld a,(0faa3h)	; 1DC0
	dec a	; 1DC3
	ld (0faa3h),a	; 1DC4
	ret nz	; 1DC7
	ld a,(0fa9eh)	; 1DC8
	ld c,a	; 1DCB
	ld a,(0faa1h)	; 1DCC
	ld (0faa3h),a	; 1DCF
	ld a,(0fa9fh)	; 1DD2
	ld b,a	; 1DD5
	ld a,(0faa0h)	; 1DD6
	add a,b	; 1DD9
	jr c,loc_1DE9	; 1DDA
	cp c	; 1DDC
	jr nc,loc_1DE9	; 1DDD
	ld (0faa0h),a	; 1DDF
	ld d,01bh	; 1DE2
	ld e,a	; 1DE4
	call Ym_WriteA	; 1DE5
	ret	; 1DE8
loc_1DE9:
	ld a,(0fa9eh)	; 1DE9
	ld d,01bh	; 1DEC
	ld e,a	; 1DEE
	call Ym_WriteA	; 1DEF
	ld a,001h	; 1DF2
	ld (0faa2h),a	; 1DF4
	ret	; 1DF7
loc_1DF8:
	ld a,(0fc38h)	; 1DF8
	or a	; 1DFB
	jr nz,loc_1E0B	; 1DFC
	ld a,(0fe33h)	; 1DFE
	or a	; 1E01
	jr nz,loc_1E0B	; 1E02
	ld a,(0fa88h)	; 1E04
	or a	; 1E07
	ret z	; 1E08
	jr loc_1E10	; 1E09
loc_1E0B:
	ld a,(0fa89h)	; 1E0B
	or a	; 1E0E
	ret z	; 1E0F
loc_1E10:
	ld a,(0fa9ch)	; 1E10
	or a	; 1E13
	ret z	; 1E14
	cp 002h	; 1E15
	jr z,loc_1E1C	; 1E17
	ld a,b	; 1E19
	jr loc_1E25	; 1E1A
loc_1E1C:
	ld a,(0fa9dh)	; 1E1C
	ld d,01bh	; 1E1F
	ld e,a	; 1E21
	call Ym_WriteA	; 1E22
loc_1E25:
	ld (0faa0h),a	; 1E25
	xor a	; 1E28
	ld (0faa2h),a	; 1E29
	ld a,(0faa1h)	; 1E2C
	ld (0faa3h),a	; 1E2F
	ret	; 1E32
loc_1E33:
	ld a,(0fe33h)	; 1E33
	or a	; 1E36
	jr nz,loc_1E40	; 1E37
	ld a,(0fc36h)	; 1E39
	or a	; 1E3C
	ret z	; 1E3D
	jr loc_1E45	; 1E3E
loc_1E40:
	ld a,(0fc37h)	; 1E40
	or a	; 1E43
	ret z	; 1E44
loc_1E45:
	ld a,(0fa8eh)	; 1E45
	or a	; 1E48
	ret nz	; 1E49
	ld de,(0fa96h)	; 1E4A
	ld hl,00000h	; 1E4E
	or a	; 1E51
	sbc hl,de	; 1E52
	ret z	; 1E54
	ld a,(0fa90h)	; 1E55
	or a	; 1E58
	jr z,loc_1E66	; 1E59
	ld a,(0fa91h)	; 1E5B
	or a	; 1E5E
	jr z,loc_1E66	; 1E5F
	dec a	; 1E61
	ld (0fa91h),a	; 1E62
	ret	; 1E65
loc_1E66:
	ld hl,(0fa8ch)	; 1E66
	ld de,(0fa8ah)	; 1E69
	add hl,de	; 1E6D
	ld d,019h	; 1E6E
	ld e,l	; 1E70
	call Ym_WriteA	; 1E71
	ld d,01ah	; 1E74
	ld e,h	; 1E76
	call Ym_WriteA	; 1E77
	ld hl,(0fa8ch)	; 1E7A
	ld bc,(0fa96h)	; 1E7D
	xor a	; 1E81
	ld (0fa99h),a	; 1E82
	ld a,(0fa95h)	; 1E85
	or a	; 1E88
	jp p,loc_1E9A	; 1E89
	push hl	; 1E8C
	ld hl,00000h	; 1E8D
	sbc hl,bc	; 1E90
	ld c,l	; 1E92
	ld b,h	; 1E93
	ld a,001h	; 1E94
	ld (0fa99h),a	; 1E96
	pop hl	; 1E99
loc_1E9A:
	ld a,(0fa8fh)	; 1E9A
	cp 000h	; 1E9D
	jp z,loc_1F08	; 1E9F
	cp 001h	; 1EA2
	jp z,loc_1F20	; 1EA4
	cp 003h	; 1EA7
	jp z,loc_1F42	; 1EA9
	cp 002h	; 1EAC
	jp z,loc_1F5A	; 1EAE
	cp 004h	; 1EB1
	jp z,loc_1F6C	; 1EB3
	cp 005h	; 1EB6
	jp z,loc_1EC3	; 1EB8
	ld a,(0fa98h)	; 1EBB
	or a	; 1EBE
	ret nz	; 1EBF
	jp loc_1EC9	; 1EC0
loc_1EC3:
	ld a,(0fa98h)	; 1EC3
	or a	; 1EC6
	jr nz,loc_1EE1	; 1EC7
loc_1EC9:
	add hl,bc	; 1EC9
	ld c,l	; 1ECA
	ld b,h	; 1ECB
	ld de,(0fa94h)	; 1ECC
	ld a,(0fa99h)	; 1ED0
	or a	; 1ED3
	call nz,loc_1C24	; 1ED4
	sbc hl,de	; 1ED7
	call p,loc_1F81	; 1ED9
	ld (0fa8ch),bc	; 1EDC
	ret	; 1EE0
loc_1EE1:
	sbc hl,bc	; 1EE1
	ld c,l	; 1EE3
	ld b,h	; 1EE4
	ld de,(0fa92h)	; 1EE5
	ld a,(0fa99h)	; 1EE9
	or a	; 1EEC
	call nz,loc_1C24	; 1EED
	sbc hl,de	; 1EF0
	jp m,loc_1EFA	; 1EF2
	ld (0fa8ch),bc	; 1EF5
	ret	; 1EF9
loc_1EFA:
	ld a,001h	; 1EFA
	ld (0fa8eh),a	; 1EFC
	ld de,(0fa92h)	; 1EFF
	ld (0fa8ch),de	; 1F03
	ret	; 1F07
loc_1F08:
	add hl,bc	; 1F08
	ld c,l	; 1F09
	ld b,h	; 1F0A
	ld de,(0fa94h)	; 1F0B
	ld a,(0fa99h)	; 1F0F
	or a	; 1F12
	call nz,loc_1C24	; 1F13
	sbc hl,de	; 1F16
	call p,loc_1F81	; 1F18
	ld (0fa8ch),bc	; 1F1B
	ret	; 1F1F
loc_1F20:
	ld a,(0fa98h)	; 1F20
	or a	; 1F23
	jr nz,loc_1F29	; 1F24
	jp loc_1EC9	; 1F26
loc_1F29:
	sbc hl,bc	; 1F29
	ld c,l	; 1F2B
	ld b,h	; 1F2C
	ld de,(0fa92h)	; 1F2D
	ld a,(0fa99h)	; 1F31
	or a	; 1F34
	call nz,loc_1C24	; 1F35
	sbc hl,de	; 1F38
	jp m,loc_1F78	; 1F3A
	ld (0fa8ch),bc	; 1F3D
	ret	; 1F41
loc_1F42:
	push de	; 1F42
	ld de,(0fa9ah)	; 1F43
	ld a,(de)	; 1F47
	inc e	; 1F48
	ld (0fa9ah),de	; 1F49
	pop de	; 1F4D
	bit 1,a	; 1F4E
	ret nz	; 1F50
	ld a,(0fa98h)	; 1F51
	or a	; 1F54
	jp z,loc_1EC9	; 1F55
	jr loc_1F29	; 1F58
loc_1F5A:
	ld a,(0fa98h)	; 1F5A
	or a	; 1F5D
	jr nz,loc_1EE1	; 1F5E
	ld a,001h	; 1F60
	ld (0fa98h),a	; 1F62
	ld hl,(0fa94h)	; 1F65
	ld (0fa8ch),hl	; 1F68
	ret	; 1F6B
loc_1F6C:
	ld a,(0fa98h)	; 1F6C
	or a	; 1F6F
	jr nz,loc_1F75	; 1F70
	jp loc_1EC9	; 1F72
loc_1F75:
	jp loc_1EFA	; 1F75
loc_1F78:
	xor a	; 1F78
	ld (0fa98h),a	; 1F79
	ld bc,(0fa92h)	; 1F7C
	ret	; 1F80
loc_1F81:
	ld a,001h	; 1F81
	ld (0fa98h),a	; 1F83
	ld bc,(0fa94h)	; 1F86
	ret	; 1F8A
loc_1F8B:
	ld a,(0fa90h)	; 1F8B
	or a	; 1F8E
	ret z	; 1F8F
	dec a	; 1F90
	ld (0fa91h),a	; 1F91
	ld hl,00000h	; 1F94
	ld (0fa8ch),hl	; 1F97
	xor a	; 1F9A
	ld (0fa98h),a	; 1F9B
	ld (0fa8eh),a	; 1F9E
	ret	; 1FA1
loc_1FA2:
	ld a,(0fe33h)	; 1FA2
	or a	; 1FA5
	ret nz	; 1FA6
	ld a,(0fe21h)	; 1FA7
	or a	; 1FAA
	ret z	; 1FAB
	ld a,(0fe22h)	; 1FAC
	ld b,a	; 1FAF
	ld a,(0fe23h)	; 1FB0
	sub b	; 1FB3
	jr c,loc_1FC6	; 1FB4
	ld (0fe23h),a	; 1FB6
	push hl	; 1FB9
	ld hl,0fc8eh	; 1FBA
	ld (hl),a	; 1FBD
	pop hl	; 1FBE
	ld d,01bh	; 1FBF
	ld e,a	; 1FC1
	call Ym_WriteA	; 1FC2
	ret	; 1FC5
loc_1FC6:
	ld de,01b00h	; 1FC6
	call Ym_WriteA	; 1FC9
	xor a	; 1FCC
	ld (0fe23h),a	; 1FCD
	push hl	; 1FD0
	ld hl,0fc8eh	; 1FD1
	ld (hl),a	; 1FD4
	pop hl	; 1FD5
	ret	; 1FD6
loc_1FD7:
	ld e,a	; 1FD7
	ld d,000h	; 1FD8
	ld hl,01ff3h	; 1FDA
	add hl,de	; 1FDD
	ld c,(hl)	; 1FDE
	ld a,b	; 1FDF
	add a,c	; 1FE0
	or a	; 1FE1
	jp m,loc_1FEA	; 1FE2
	ld e,a	; 1FE5
	ld d,000h	; 1FE6
	jr loc_1FED	; 1FE8
loc_1FEA:
	ld e,a	; 1FEA
	ld d,0ffh	; 1FEB
loc_1FED:
	ld hl,dat_201B	; 1FED
	add hl,de	; 1FF0
	ld e,(hl)	; 1FF1
	ret	; 1FF2
	defb 007h,001h,003h,000h,006h,008h,00ah,000h,000h,000h,009h,00bh,000h,002h,004h,005h	; 1FF3
	defb 0ach,0c1h,0cdh,0c2h,0ceh,0cfh,0c4h,0c0h,0c5h,0cah,0c6h,0cbh,0cch,0e1h,0edh,0e2h	; 2003
	defb 0eeh,0efh,0e4h,0e0h,0e5h,0eah,0e6h,0ebh	; 2013
dat_201B:
	defb 00ch,001h,00dh,002h,00eh,00fh,004h,000h,005h,00ah,006h,00bh,02ch,021h,02dh,022h	; 201B
	defb 02eh,02fh,024h,020h,025h,02ah,026h,02bh	; 202B
loc_2033:
	push af	; 2033
	push bc	; 2034
	push de	; 2035
	push hl	; 2036
	push ix	; 2037
	push iy	; 2039
	ld a,0ffh	; 203B
	ld (0fe31h),a	; 203D
	ld (0fe32h),a	; 2040
	ld (0fe24h),sp	; 2043
	ld a,(0feb8h)	; 2047
	out (00ch),a	; 204A
	in a,(006h)	; 204C
	ld (0fe37h),a	; 204E
	bit 7,a	; 2051
	call nz,AdpcmB_End	; 2053
	ld b,005h	; 2056
	ld a,(0fe37h)	; 2058
	bit 5,a	; 205B
	call nz,loc_0383	; 205D
	ld b,004h	; 2060
	ld a,(0fe37h)	; 2062
	bit 4,a	; 2065
	call nz,loc_0383	; 2067
	ld b,003h	; 206A
	ld a,(0fe37h)	; 206C
	bit 3,a	; 206F
	call nz,loc_0383	; 2071
	ld b,002h	; 2074
	ld a,(0fe37h)	; 2076
	bit 2,a	; 2079
	call nz,loc_0383	; 207B
	ld b,001h	; 207E
	ld a,(0fe37h)	; 2080
	bit 1,a	; 2083
	call nz,loc_0383	; 2085
	ld b,000h	; 2088
	ld a,(0fe37h)	; 208A
	bit 0,a	; 208D
	call nz,loc_0383	; 208F
	in a,(004h)	; 2092
	ld (0fe36h),a	; 2094
	bit 1,a	; 2097
	jp nz,loc_214B	; 2099
	xor a	; 209C
	ld (0fe31h),a	; 209D
	inc a	; 20A0
	ld (0fc3bh),a	; 20A1
	call loc_130C	; 20A4
	call loc_1E33	; 20A7
	call loc_1D77	; 20AA
	call loc_1FA2	; 20AD
	ld a,001h	; 20B0
	call loc_1B96	; 20B2
	ld a,002h	; 20B5
	call loc_1B96	; 20B7
	ld a,003h	; 20BA
	call loc_1B96	; 20BC
	ld a,004h	; 20BF
	call loc_1B96	; 20C1
	ld a,(0fe1ch)	; 20C4
	or a	; 20C7
	jp z,loc_20FB	; 20C8
	ld a,005h	; 20CB
	ld (0fe3ch),a	; 20CD
	ld ix,0fd9ch	; 20D0
	call loc_223C	; 20D4
	ld a,006h	; 20D7
	ld (0fe3ch),a	; 20D9
	ld ix,0fdach	; 20DC
	call loc_223C	; 20E0
	ld a,007h	; 20E3
	ld (0fe3ch),a	; 20E5
	ld ix,0fdbch	; 20E8
	call loc_223C	; 20EC
	ld a,000h	; 20EF
	ld (0fe3ch),a	; 20F1
	ld ix,0fdcch	; 20F4
	call loc_223C	; 20F8
loc_20FB:
	ld a,(0fbf3h)	; 20FB
	or a	; 20FE
	jr z,loc_210D	; 20FF
	ld a,00bh	; 2101
	ld (0fe3ch),a	; 2103
	ld ix,0fdech	; 2106
	call loc_223C	; 210A
loc_210D:
	ld a,(0fbfdh)	; 210D
	or a	; 2110
	jr z,loc_211F	; 2111
	ld a,00ch	; 2113
	ld (0fe3ch),a	; 2115
	ld ix,0fdfch	; 2118
	call loc_223C	; 211C
loc_211F:
	ld a,(0fc07h)	; 211F
	or a	; 2122
	jr z,loc_2131	; 2123
	ld a,00dh	; 2125
	ld (0fe3ch),a	; 2127
	ld ix,0fe0ch	; 212A
	call loc_223C	; 212E
loc_2131:
	ld a,(0fc38h)	; 2131
	or a	; 2134
	jp z,loc_23D1	; 2135
	ld iy,0fac6h	; 2138
	ld a,00eh	; 213C
	ld (0fe3ch),a	; 213E
	ld ix,0fddch	; 2141
	call loc_223C	; 2145
	jp loc_23D1	; 2148
loc_214B:
	xor a	; 214B
	ld (0fe32h),a	; 214C
	ld (0fc3bh),a	; 214F
	ld a,(0fe2dh)	; 2152
	or a	; 2155
	jp z,loc_23D1	; 2156
	ld ix,0fcech	; 2159
	ld iy,0fabeh	; 215D
	ld a,(0fe27h)	; 2161
	or a	; 2164
	call nz,loc_1A04	; 2165
	ld a,001h	; 2168
	ld (0fe3ch),a	; 216A
	ld ix,0fcech	; 216D
	call loc_223C	; 2171
	ld a,(0fe27h)	; 2174
	or a	; 2177
	call nz,loc_1AED	; 2178
	ld a,002h	; 217B
	ld (0fe3ch),a	; 217D
	ld ix,0fcfch	; 2180
	call loc_223C	; 2184
	ld a,(0fe27h)	; 2187
	or a	; 218A
	call nz,loc_1AED	; 218B
	ld a,003h	; 218E
	ld (0fe3ch),a	; 2190
	ld ix,0fd0ch	; 2193
	call loc_223C	; 2197
	ld a,(0fe27h)	; 219A
	or a	; 219D
	call nz,loc_1AED	; 219E
	ld a,004h	; 21A1
	ld (0fe3ch),a	; 21A3
	ld ix,0fd1ch	; 21A6
	call loc_223C	; 21AA
	ld a,(0fe27h)	; 21AD
	or a	; 21B0
	call nz,loc_1AED	; 21B1
	ld a,008h	; 21B4
	ld (0fe3ch),a	; 21B6
	ld ix,0fd2ch	; 21B9
	call loc_223C	; 21BD
	ld a,(0fe27h)	; 21C0
	or a	; 21C3
	call nz,loc_1B0F	; 21C4
	ld a,009h	; 21C7
	ld (0fe3ch),a	; 21C9
	ld ix,0fd3ch	; 21CC
	call loc_223C	; 21D0
	ld a,(0fe27h)	; 21D3
	or a	; 21D6
	call nz,loc_1B0F	; 21D7
	ld a,00ah	; 21DA
	ld (0fe3ch),a	; 21DC
	ld ix,0fd4ch	; 21DF
	call loc_223C	; 21E3
	ld a,(0fe27h)	; 21E6
	or a	; 21E9
	call nz,loc_1B0F	; 21EA
	ld a,00bh	; 21ED
	ld (0fe3ch),a	; 21EF
	ld ix,0fd5ch	; 21F2
	call loc_223C	; 21F6
	ld a,(0fe27h)	; 21F9
	or a	; 21FC
	call nz,loc_1B0F	; 21FD
	ld a,00ch	; 2200
	ld (0fe3ch),a	; 2202
	ld ix,0fd6ch	; 2205
	call loc_223C	; 2209
	ld a,(0fe27h)	; 220C
	or a	; 220F
	call nz,loc_1B0F	; 2210
	ld a,00dh	; 2213
	ld (0fe3ch),a	; 2215
	ld ix,0fd7ch	; 2218
	call loc_223C	; 221C
	ld a,(0fe27h)	; 221F
	or a	; 2222
	call nz,loc_1B0F	; 2223
	ld a,00eh	; 2226
	ld (0fe3ch),a	; 2228
	ld ix,0fd8ch	; 222B
	call loc_223C	; 222F
	ld a,(0fe27h)	; 2232
	or a	; 2235
	call nz,loc_1B4E	; 2236
	jp loc_23D1	; 2239
loc_223C:
	bit 0,(ix+1)	; 223C
	ret z	; 2240
	bit 0,(ix+0)	; 2241
	jp z,loc_2254	; 2245
	nop	; 2248
	bit 1,(ix+0)	; 2249
	jp nz,loc_2379	; 224D
	jp loc_2395	; 2250
	ret	; 2253 not referenced
loc_2254:
	ld a,(ix+0)	; 2254
	and 008h	; 2257
	ld b,0f3h	; 2259
	or b	; 225B
	ld (ix+0),a	; 225C
	ld l,(ix+9)	; 225F
	ld h,(ix+10)	; 2262
	call Track_ReadByte	; 2265
	ld (ix+9),l	; 2268
	ld (ix+10),h	; 226B
	ld a,(0fe3ch)	; 226E
	or a	; 2271
	jp z,loc_22BF	; 2272
	cp 008h	; 2275
	jp nc,loc_22CC	; 2277
	call loc_2361	; 227A
	ld a,(0fe3ch)	; 227D
	cp 005h	; 2280
	jr nc,loc_22B1	; 2282
	ld a,(iy+1)	; 2284
	add a,(ix+2)	; 2287
	add a,(ix+3)	; 228A
	jr c,loc_2293	; 228D
	cp 07fh	; 228F
	jr c,loc_2295	; 2291
loc_2293:
	ld a,07fh	; 2293
loc_2295:
	ld b,a	; 2295
	ld a,(0fe3ch)	; 2296
	call loc_2ACB	; 2299
	bit 3,(ix+0)	; 229C
	jr nz,loc_22AD	; 22A0
	push af	; 22A2
	push bc	; 22A3
	push de	; 22A4
	ld d,000h	; 22A5
	call loc_16B1	; 22A7
	pop de	; 22AA
	pop bc	; 22AB
	pop af	; 22AC
loc_22AD:
	call loc_13BE	; 22AD
	ret	; 22B0
loc_22B1:
	ld a,(ix+3)	; 22B1
	ld b,a	; 22B4
	ld a,(0fe3ch)	; 22B5
	call loc_2B57	; 22B8
	call loc_1452	; 22BB
	ret	; 22BE
loc_22BF:
	ld a,(ix+0)	; 22BF
	and 0f0h	; 22C2
	ld d,a	; 22C4
	ld e,(ix+13)	; 22C5
	call loc_14E3	; 22C8
	ret	; 22CB
loc_22CC:
	cp 00eh	; 22CC
	jp z,loc_22F2	; 22CE
	ld a,(ix+0)	; 22D1
	and 0f0h	; 22D4
	ld d,a	; 22D6
	ld e,(ix+13)	; 22D7
	ld a,(ix+2)	; 22DA
	sub (ix+3)	; 22DD
	jr nc,loc_22E3	; 22E0
	xor a	; 22E2
loc_22E3:
	ld b,a	; 22E3
	ld a,(ix+1)	; 22E4
	and 0c0h	; 22E7
	or b	; 22E9
	ld b,a	; 22EA
	ld a,(0fe3ch)	; 22EB
	call loc_1538	; 22EE
	ret	; 22F1
loc_22F2:
	ld a,(ix+8)	; 22F2
	cp 001h	; 22F5
	jr nz,loc_2309	; 22F7
	ld a,(ix+0)	; 22F9
	and 0f0h	; 22FC
	ld d,a	; 22FE
	ld a,(ix+6)	; 22FF
	ld e,(ix+13)	; 2302
	or e	; 2305
	ld e,a	; 2306
	jr loc_230C	; 2307
loc_2309:
	call loc_2361	; 2309
loc_230C:
	ld a,(iy+7)	; 230C
	add a,(ix+2)	; 230F
	sub (ix+3)	; 2312
	jr c,loc_2321	; 2315
	sub (ix+3)	; 2317
	jr c,loc_2321	; 231A
	sub (ix+3)	; 231C
	jr nc,loc_2322	; 231F
loc_2321:
	xor a	; 2321
loc_2322:
	ld b,a	; 2322
	ld a,(0fe21h)	; 2323
	or a	; 2326
	jr z,loc_232D	; 2327
	ld a,b	; 2329
	ld (0fe23h),a	; 232A
loc_232D:
	ld a,(0fe3ch)	; 232D
	bit 2,(ix+0)	; 2330
	jr nz,loc_233C	; 2334
	bit 3,(ix+0)	; 2336
	jr nz,loc_2350	; 233A
loc_233C:
	call loc_158C	; 233C
	bit 2,(ix+0)	; 233F
	ret nz	; 2343
	ld d,011h	; 2344
	ld a,(ix+1)	; 2346
	and 0c0h	; 2349
	ld e,a	; 234B
	call Ym_WriteA	; 234C
	ret	; 234F
loc_2350:
	ld d,005h	; 2350
	call loc_158C	; 2352
	ld d,011h	; 2355
	ld a,(ix+1)	; 2357
	and 0c0h	; 235A
	ld e,a	; 235C
	call Ym_WriteA	; 235D
	ret	; 2360
loc_2361:
	ld a,(ix+6)	; 2361
	ld b,(ix+7)	; 2364
	call loc_1FD7	; 2367
	ld a,(ix+0)	; 236A
	and 0f0h	; 236D
	ld d,a	; 236F
	ld a,(ix+14)	; 2370
	add a,(ix+13)	; 2373
	add a,e	; 2376
	ld e,a	; 2377
	ret	; 2378
loc_2379:
	dec (ix+4)	; 2379
	ret nz	; 237C
	res 1,(ix+0)	; 237D
	ld a,(ix+5)	; 2381
	or a	; 2384
	jr z,loc_2399	; 2385
	bit 3,(ix+0)	; 2387
	ret nz	; 238B
	ld a,(0fe3ch)	; 238C
	ld d,000h	; 238F
	call loc_16B1	; 2391
	ret	; 2394
loc_2395:
	dec (ix+5)	; 2395
	ret nz	; 2398
loc_2399:
	res 0,(ix+0)	; 2399
	bit 3,(ix+0)	; 239D
	jp nz,loc_2254	; 23A1
	ld a,(0fe3ch)	; 23A4
	cp 005h	; 23A7
	jp c,loc_23CA	; 23A9
loc_23AC:
	cp 00eh	; 23AC
	jp z,loc_2254	; 23AE
	cp 008h	; 23B1
	jr nc,loc_23BD	; 23B3
	ld d,000h	; 23B5
	call loc_16B1	; 23B7
	jp loc_2254	; 23BA
loc_23BD:
	cp 00eh	; 23BD
	jp c,loc_2254	; 23BF
	ld d,000h	; 23C2
	call loc_16B1	; 23C4
	jp loc_2254	; 23C7
loc_23CA:
	cp 001h	; 23CA
	jr c,loc_23AC	; 23CC
	jp loc_2254	; 23CE
loc_23D1:
	ld a,(0fe32h)	; 23D1
	or a	; 23D4
	jp nz,loc_23E6	; 23D5
	call loc_179D	; 23D8
	pop iy	; 23DB
	pop ix	; 23DD
	pop hl	; 23DF
	pop de	; 23E0
	pop bc	; 23E1
	pop af	; 23E2
	ei	; 23E3
	reti	; 23E4
loc_23E6:
	call loc_1796	; 23E6
	pop iy	; 23E9
	pop ix	; 23EB
	pop hl	; 23ED
	pop de	; 23EE
	pop bc	; 23EF
	pop af	; 23F0
	ei	; 23F1
	reti	; 23F2
; Track_ReadByte [C] reads the next byte of a track: length and note
Track_ReadByte:
	ld a,(0fe3ch)	; 23F4
	ld b,a	; 23F7
	ex af,af'	; 23F8
	ld a,b	; 23F9
	ex af,af'	; 23FA
	ld a,(hl)	; 23FB
	or a	; 23FC
	jp z,loc_247D	; 23FD
	cp 031h	; 2400
	jp c,loc_2481	; 2402
	cp 060h	; 2405
	jp c,loc_24EF	; 2407
	bit 7,a	; 240A
	jp nz,loc_2412	; 240C
	jp Track_ReadByte	; 240F
loc_2412:
	sub 080h	; 2412
	ex af,af'	; 2414
	ld c,a	; 2415
	ex af,af'	; 2416
	call Fm_LoadPatch	; 2417
	ld a,(0fe3ch)	; 241A
	call loc_1994	; 241D
	inc hl	; 2420
	bit 7,(hl)	; 2421
	call nz,loc_2433	; 2423
	bit 7,(hl)	; 2426
	call nz,loc_2463	; 2428
	bit 7,(hl)	; 242B
	call nz,loc_245B	; 242D
	jp Track_ReadByte	; 2430
loc_2433:
	ld a,(0fe3ch)	; 2433
	cp 008h	; 2436
	jr nc,loc_2442	; 2438
	ld a,(hl)	; 243A
	sub 088h	; 243B
	ld (ix+2),a	; 243D
	inc hl	; 2440
	ret	; 2441
loc_2442:
	cp 00eh	; 2442
	jr z,loc_2453	; 2444
	ld a,(0fe27h)	; 2446
	or a	; 2449
	ret nz	; 244A
	ld a,(hl)	; 244B
	sub 080h	; 244C
	ld (ix+2),a	; 244E
	inc hl	; 2451
	ret	; 2452
loc_2453:
	ld a,(hl)	; 2453
	sub 0b8h	; 2454
	ld (ix+2),a	; 2456
	inc hl	; 2459
	ret	; 245A
loc_245B:
	ld a,(hl)	; 245B
	sub 0b8h	; 245C
	ld (ix+15),a	; 245E
	inc hl	; 2461
	ret	; 2462
loc_2463:
	ld a,(hl)	; 2463
	and 00fh	; 2464
	bit 0,a	; 2466
	jr z,loc_2470	; 2468
	and 00eh	; 246A
	neg	; 246C
	jr loc_2472	; 246E
loc_2470:
	and 00eh	; 2470
loc_2472:
	rrca	; 2472
	rrca	; 2473
	rrca	; 2474
	rrca	; 2475
	and 0f0h	; 2476
	ld (ix+14),a	; 2478
	inc hl	; 247B
	ret	; 247C
loc_247D:
	inc hl	; 247D
	ld a,(hl)	; 247E
	jr loc_2481	; 247F
loc_2481:
	ex af,af'	; 2481
	ld a,(0fe3ch)	; 2482
	ex af,af'	; 2485
	call Track_SetLength	; 2486
	ld (ix+4),b	; 2489
	ld (ix+5),a	; 248C
	inc hl	; 248F
	ld a,(hl)	; 2490
	bit 6,a	; 2491
	jr nz,loc_24D7	; 2493
	bit 7,a	; 2495
	jr z,loc_249F	; 2497
	res 3,(ix+0)	; 2499
	jr loc_24A3	; 249D
loc_249F:
	set 3,(ix+0)	; 249F
loc_24A3:
	ld a,(0fe3ch)	; 24A3
	cp 00eh	; 24A6
	jr nz,loc_24AE	; 24A8
	xor a	; 24AA
	ld (0fe21h),a	; 24AB
loc_24AE:
	ld a,(hl)	; 24AE
	and 03fh	; 24AF
	ld (ix+3),a	; 24B1
	inc hl	; 24B4
	ld a,(0fe3ch)	; 24B5
	or a	; 24B8
	jr z,loc_24CD	; 24B9
	cp 008h	; 24BB
	jr nc,loc_24CD	; 24BD
loc_24BF:
	ld a,(hl)	; 24BF
	and 00fh	; 24C0
	ld (ix+6),a	; 24C2
	ld a,(hl)	; 24C5
	and 0f0h	; 24C6
	ld (ix+13),a	; 24C8
	inc hl	; 24CB
	ret	; 24CC
loc_24CD:
	cp 00eh	; 24CD
	jr z,loc_24BF	; 24CF
	ld a,(hl)	; 24D1
	ld (ix+13),a	; 24D2
	inc hl	; 24D5
	ret	; 24D6
loc_24D7:
	ld a,(0fe3ch)	; 24D7
	cp 00eh	; 24DA
	jr nz,loc_24E2	; 24DC
	xor a	; 24DE
	ld (0fe21h),a	; 24DF
loc_24E2:
	ld a,00fh	; 24E2
	and (ix+0)	; 24E4
	or 004h	; 24E7
	ld (ix+0),a	; 24E9
	inc hl	; 24EC
	inc hl	; 24ED
	ret	; 24EE
loc_24EF:
	sub 030h	; 24EF
	inc hl	; 24F1
	exx	; 24F2
	ld hl,Track_ReadByte	; 24F3
	push hl	; 24F6
	ld e,a	; 24F7
	add a,a	; 24F8
	add a,e	; 24F9
	ld e,a	; 24FA
	ld d,000h	; 24FB
	ld hl,MusicOpcodeTable	; 24FD
	add hl,de	; 2500
	jp (hl)	; 2501
; MusicOpcodeTable [C] 48 jp instructions: bytes $30 to $5F of the music data
MusicOpcodeTable:
	jp loc_2592	; 2502
	jp Music31_Repeat	; 2505
	jp Music31_Repeat	; 2508
	jp Music33_Tempo	; 250B
	jp Music34_RepeatEnd	; 250E
	jp Music35_Call	; 2511
	jp Music36_Return	; 2514
	jp Music37_TimerA	; 2517
	jp Music34_RepeatEnd	; 251A
	jp Music39_Jump	; 251D
	jp Music3A_Transpose	; 2520
	jp Music3B_Effect	; 2523
	jp loc_2592	; 2526
	jp Music3D_Gate	; 2529
	jp loc_2592	; 252C
	jp Music3F_Fade	; 252F
	jp Music40_End	; 2532
	jp Music41_Halt	; 2535
	jp Music42_Restart	; 2538
	jp Music43_VoiceB	; 253B
	jp Music44_Side	; 253E
	jp Music45_Clear	; 2541
	jp Music46_SampleB	; 2544
	jp Music47_NextTune	; 2547
	jp loc_2592	; 254A
	jp loc_2592	; 254D
	jp loc_2592	; 2550
	jp Music4B_VibratoB	; 2553
	jp Music4C_VibratoBOn	; 2556
	jp loc_2842	; 2559
	jp Music4E_Lfo	; 255C
	jp loc_2775	; 255F
	jp Music50_ChipWrite	; 2562
	jp loc_2765	; 2565
	jp loc_2799	; 2568
	jp loc_274D	; 256B
	jp loc_2715	; 256E
	jp loc_26FB	; 2571
	jp Music56_Volume	; 2574
	jp loc_26A6	; 2577
	jp loc_2693	; 257A
	jp loc_2672	; 257D
	jp loc_261C	; 2580
	jp loc_2612	; 2583
	jp loc_260B	; 2586
	jp loc_2604	; 2589
	jp loc_25FD	; 258C
	jp loc_2594	; 258F
loc_2592:
	exx	; 2592
	ret	; 2593
loc_2594:
	exx	; 2594
	push ix	; 2595
	ld a,(0fe3ch)	; 2597
	cp 005h	; 259A
	jr z,loc_25C8	; 259C
	cp 006h	; 259E
	jr z,loc_25B8	; 25A0
	cp 007h	; 25A2
	jp nz,loc_25F6	; 25A4
	ld ix,0f81ch	; 25A7
	xor a	; 25AB
	cp (ix+0)	; 25AC
	jp nz,loc_25F9	; 25AF
	ld de,(0f804h)	; 25B2
	jr loc_25D6	; 25B6
loc_25B8:
	ld ix,0f811h	; 25B8
	xor a	; 25BC
	cp (ix+0)	; 25BD
	jr nz,loc_25F9	; 25C0
	ld de,(0f802h)	; 25C2
	jr loc_25D6	; 25C6
loc_25C8:
	ld ix,0f806h	; 25C8
	xor a	; 25CC
	cp (ix+0)	; 25CD
	jr nz,loc_25F9	; 25D0
	ld de,(0f800h)	; 25D2
loc_25D6:
	xor a	; 25D6
	ld (0fe42h),a	; 25D7
	ld (0fe43h),a	; 25DA
	ld (ix+3),a	; 25DD
	ld (ix+4),a	; 25E0
	dec a	; 25E3
	ld (ix+0),0ffh	; 25E4
	ld (ix+1),e	; 25E8
	ld (ix+2),d	; 25EB
	ld a,(hl)	; 25EE
	ld (ix+7),a	; 25EF
	ld (ix+8),a	; 25F2
	inc hl	; 25F5
loc_25F6:
	pop ix	; 25F6
	ret	; 25F8
loc_25F9:
	inc hl	; 25F9
	pop ix	; 25FA
	ret	; 25FC
loc_25FD:
	exx	; 25FD
	ld a,(hl)	; 25FE
	ld (0fe22h),a	; 25FF
	inc hl	; 2602
	ret	; 2603
loc_2604:
	exx	; 2604
	ld a,(hl)	; 2605
	ld (0fc37h),a	; 2606
	inc hl	; 2609
	ret	; 260A
loc_260B:
	exx	; 260B
	ld a,(hl)	; 260C
	ld (0fa89h),a	; 260D
	inc hl	; 2610
	ret	; 2611
loc_2612:
	exx	; 2612
	ld a,(hl)	; 2613
	ld (0fc3ch),a	; 2614
	ld (0fa88h),a	; 2617
	inc hl	; 261A
	ret	; 261B
loc_261C:
	exx	; 261C
	ld a,(0fe3ch)	; 261D
	cp 00bh	; 2620
	jr z,loc_262C	; 2622
	cp 00ch	; 2624
	jr z,loc_2644	; 2626
	cp 00dh	; 2628
	jr z,loc_265B	; 262A
loc_262C:
	xor a	; 262C
	ld (0fbf3h),a	; 262D
	ld de,00088h	; 2630
	call Ym_WriteB	; 2633
	ld de,01c08h	; 2636
	call Ym_WriteA	; 2639
	ld de,01c00h	; 263C
	call Ym_WriteA	; 263F
	ret	; 2642
	ret	; 2643 not referenced
loc_2644:
	xor a	; 2644
	ld (0fbfdh),a	; 2645
	ld de,00090h	; 2648
	call Ym_WriteB	; 264B
	ld de,01c10h	; 264E
	call Ym_WriteA	; 2651
	ld de,01c00h	; 2654
	call Ym_WriteA	; 2657
	ret	; 265A
loc_265B:
	xor a	; 265B
	ld (0fc07h),a	; 265C
	ld de,000a0h	; 265F
	call Ym_WriteB	; 2662
	ld de,01c20h	; 2665
	call Ym_WriteA	; 2668
	ld de,01c00h	; 266B
	call Ym_WriteA	; 266E
	ret	; 2671
loc_2672:
	exx	; 2672
	xor a	; 2673
	ld (0fc38h),a	; 2674
	ld (0fe33h),a	; 2677
	ld de,01001h	; 267A
	call Ym_WriteA	; 267D
	ld de,01c80h	; 2680
	call Ym_WriteA	; 2683
	ld de,01c00h	; 2686
	call Ym_WriteA	; 2689
	ld de,01000h	; 268C
	call Ym_WriteA	; 268F
	ret	; 2692
loc_2693:
	exx	; 2693
	ld a,(0fc38h)	; 2694
	or a	; 2697
	jr nz,loc_26A0	; 2698
	ld a,(hl)	; 269A
	ld (0fc34h),a	; 269B
	inc hl	; 269E
	ret	; 269F
loc_26A0:
	ld a,(hl)	; 26A0
	ld (0fc35h),a	; 26A1
	inc hl	; 26A4
	ret	; 26A5
loc_26A6:
	exx	; 26A6
	ld a,(0fc3bh)	; 26A7
	or a	; 26AA
	jr nz,loc_26D1	; 26AB
	inc a	; 26AD
	ld (0fc34h),a	; 26AE
	ld a,(0fc38h)	; 26B1
	or a	; 26B4
	jr nz,loc_26D8	; 26B5
loc_26B7:
	ld a,(hl)	; 26B7
	ld (0fa9ch),a	; 26B8
	inc hl	; 26BB
	ld a,(hl)	; 26BC
	ld (0faa1h),a	; 26BD
	inc hl	; 26C0
	ld a,(hl)	; 26C1
	ld (0fa9dh),a	; 26C2
	inc hl	; 26C5
	ld a,(hl)	; 26C6
	ld (0fa9eh),a	; 26C7
	inc hl	; 26CA
	ld a,(hl)	; 26CB
	ld (0fa9fh),a	; 26CC
	inc hl	; 26CF
	ret	; 26D0
loc_26D1:
	ld a,001h	; 26D1
	ld (0fc35h),a	; 26D3
	jr loc_26B7	; 26D6
loc_26D8:
	ld a,(hl)	; 26D8
	ld (0fab6h),a	; 26D9
	inc hl	; 26DC
	ld a,(hl)	; 26DD
	ld (0fabbh),a	; 26DE
	inc hl	; 26E1
	ld a,(hl)	; 26E2
	ld (0fab7h),a	; 26E3
	inc hl	; 26E6
	ld a,(hl)	; 26E7
	ld (0fab8h),a	; 26E8
	inc hl	; 26EB
	ld a,(hl)	; 26EC
	ld (0fab9h),a	; 26ED
	inc hl	; 26F0
	ret	; 26F1
; Music56_Volume [C] 1 byte: volume + $80
Music56_Volume:
	exx	; 26F2
	ld a,(hl)	; 26F3
	sub 080h	; 26F4
	ld (ix+2),a	; 26F6
	inc hl	; 26F9
	ret	; 26FA
loc_26FB:
	exx	; 26FB
	ld a,(0fe44h)	; 26FC
	cp 004h	; 26FF
	jr nz,loc_2707	; 2701
	xor a	; 2703
	ld (0fe44h),a	; 2704
loc_2707:
	xor a	; 2707
	ld (0fe1ch),a	; 2708
	call Ssg_AllOff	; 270B
	ld sp,(0fe24h)	; 270E
	jp loc_23D1	; 2712
loc_2715:
	exx	; 2715
	ld a,(hl)	; 2716
	push hl	; 2717
	push ix	; 2718
	push iy	; 271A
	call loc_09A3	; 271C
	pop iy	; 271F
	pop ix	; 2721
	pop hl	; 2723
	inc hl	; 2724
	ret	; 2725
; Music33_Tempo [C] 1 byte: timer B of the YM2610
Music33_Tempo:
	exx	; 2726
	ld a,(hl)	; 2727
	exx	; 2728
	call Tempo_Set	; 2729
	exx	; 272C
	inc hl	; 272D
	ret	; 272E
; Music37_TimerA [C] 2 bytes: registers $25 and $24
Music37_TimerA:
	exx	; 272F
	push ix	; 2730
	ld ix,0faceh	; 2732
	ld e,(hl)	; 2736
	ld d,025h	; 2737
	call Ym_WriteA	; 2739
	ld (ix+5),e	; 273C
	inc hl	; 273F
	ld e,(hl)	; 2740
	ld d,024h	; 2741
	call Ym_WriteA	; 2743
	ld (ix+4),e	; 2746
	inc hl	; 2749
	pop ix	; 274A
	ret	; 274C
loc_274D:
	exx	; 274D
	ld a,(hl)	; 274E
	ld e,a	; 274F
	ld d,00dh	; 2750
	call Ym_WriteA	; 2752
	inc hl	; 2755
	ld e,(hl)	; 2756
	ld d,00bh	; 2757
	call Ym_WriteA	; 2759
	inc hl	; 275C
	ld e,(hl)	; 275D
	ld d,00ch	; 275E
	call Ym_WriteA	; 2760
	inc hl	; 2763
	ret	; 2764
loc_2765:
	exx	; 2765
	ld a,(hl)	; 2766
	ld (0fe1eh),a	; 2767
	inc hl	; 276A
	ret	; 276B
; Music50_ChipWrite [C] 2 bytes: register and value
Music50_ChipWrite:
	exx	; 276C
	ld d,(hl)	; 276D
	inc hl	; 276E
	ld e,(hl)	; 276F
	inc hl	; 2770
	call Ym_WriteA	; 2771
	ret	; 2774
loc_2775:
	exx	; 2775
	ld a,(hl)	; 2776
	push af	; 2777
	exx	; 2778
	ld hl,0fc3dh	; 2779
	ld a,(0fe3ch)	; 277C
	dec a	; 277F
	ld e,a	; 2780
	ld d,000h	; 2781
	add hl,de	; 2783
	pop af	; 2784
	ld (hl),a	; 2785
	exx	; 2786
	inc hl	; 2787
	ret	; 2788
; Music4E_Lfo [C] 1 byte: register $22 of the YM2610
Music4E_Lfo:
	exx	; 2789
	ld e,(hl)	; 278A
	ld d,022h	; 278B
	call Ym_WriteA	; 278D
	inc hl	; 2790
	ret	; 2791
; Music4C_VibratoBOn [C] 1 byte
Music4C_VibratoBOn:
	exx	; 2792
	ld a,(hl)	; 2793
	ld (0fc36h),a	; 2794
	inc hl	; 2797
	ret	; 2798
loc_2799:
	exx	; 2799
	ld a,(hl)	; 279A
	ld (0fc37h),a	; 279B
	inc hl	; 279E
	ret	; 279F
; Music4B_VibratoB [C] 8 bytes: vibrato of the ADPCM-B notes
Music4B_VibratoB:
	exx	; 27A0
	ld a,(0fc3bh)	; 27A1
	or a	; 27A4
	jr nz,loc_27D4	; 27A5
	inc a	; 27A7
	ld (0fc34h),a	; 27A8
	ld a,(0fc38h)	; 27AB
	or a	; 27AE
	jr nz,loc_27DB	; 27AF
loc_27B1:
	ld a,(hl)	; 27B1
	ld (0fa90h),a	; 27B2
	inc hl	; 27B5
	ld a,(hl)	; 27B6
	ld (0fa8fh),a	; 27B7
	inc hl	; 27BA
	ld e,(hl)	; 27BB
	inc hl	; 27BC
	ld d,(hl)	; 27BD
	inc hl	; 27BE
	ld (0fa92h),de	; 27BF
	ld e,(hl)	; 27C3
	inc hl	; 27C4
	ld d,(hl)	; 27C5
	inc hl	; 27C6
	ld (0fa94h),de	; 27C7
	ld e,(hl)	; 27CB
	inc hl	; 27CC
	ld d,(hl)	; 27CD
	inc hl	; 27CE
	ld (0fa96h),de	; 27CF
	ret	; 27D3
loc_27D4:
	ld a,001h	; 27D4
	ld (0fc35h),a	; 27D6
	jr loc_27B1	; 27D9
loc_27DB:
	ld a,(hl)	; 27DB
	ld (0faaah),a	; 27DC
	inc hl	; 27DF
	ld a,(hl)	; 27E0
	ld (0faa9h),a	; 27E1
	inc hl	; 27E4
	ld e,(hl)	; 27E5
	inc hl	; 27E6
	ld d,(hl)	; 27E7
	inc hl	; 27E8
	ld (0faach),de	; 27E9
	ld e,(hl)	; 27ED
	inc hl	; 27EE
	ld d,(hl)	; 27EF
	inc hl	; 27F0
	ld (0faaeh),de	; 27F1
	ld e,(hl)	; 27F5
	inc hl	; 27F6
	ld d,(hl)	; 27F7
	inc hl	; 27F8
	ld (0fab0h),de	; 27F9
	ret	; 27FD
; Music47_NextTune [C] 1 byte: code of the tune to start
Music47_NextTune:
	exx	; 27FE
	ld a,(hl)	; 27FF
	call loc_104D	; 2800
	ld sp,(0fe24h)	; 2803
	jp loc_23D1	; 2807
; Music46_SampleB [C] 1 byte: sample of the ADPCM-B notes
Music46_SampleB:
	exx	; 280A
	ld a,(hl)	; 280B
	cp 040h	; 280C
	jr c,loc_281A	; 280E
	cp 080h	; 2810
	jr c,loc_2821	; 2812
	cp 0c0h	; 2814
	jr c,loc_2832	; 2816
	inc hl	; 2818
	ret	; 2819
loc_281A:
	ld a,001h	; 281A
	ld (ix+8),a	; 281C
	inc hl	; 281F
	ret	; 2820
loc_2821:
	sub 040h	; 2821
	push hl	; 2823
	call loc_172E	; 2824
	ld (0fe40h),a	; 2827
	ld a,002h	; 282A
	ld (ix+8),a	; 282C
	pop hl	; 282F
	inc hl	; 2830
	ret	; 2831
loc_2832:
	sub 080h	; 2832
	push hl	; 2834
	call loc_1721	; 2835
	ld (0fe40h),hl	; 2838
	xor a	; 283B
	ld (ix+8),a	; 283C
	pop hl	; 283F
	inc hl	; 2840
	ret	; 2841
loc_2842:
	ld hl,0fc0ah	; 2842
	ld de,00007h	; 2845
	ld bc,00600h	; 2848
loc_284B:
	ld (hl),c	; 284B
	add hl,de	; 284C
	djnz loc_284B	; 284D
	exx	; 284F
	ret	; 2850
; Music45_Clear [C] clears $FC41
Music45_Clear:
	exx	; 2851
	xor a	; 2852
	ld (0fc41h),a	; 2853
	ret	; 2856
; Music44_Side [C] 1 byte: left, right or both
Music44_Side:
	ld a,(0fe3ch)	; 2857
	cp 005h	; 285A
	jr c,loc_286B	; 285C
	cp 008h	; 285E
	jp c,loc_28F4	; 2860
	cp 00eh	; 2863
	jp c,loc_28AF	; 2865
	jp loc_28E2	; 2868
loc_286B:
	cp 003h	; 286B
	jr nc,loc_2881	; 286D
	ld l,0b4h	; 286F
	add a,l	; 2871
	ld c,a	; 2872
	ld l,a	; 2873
	ld h,000h	; 2874
	ld de,0faaeh	; 2876
	call loc_2895	; 2879
	call Ym_WriteA	; 287C
	exx	; 287F
	ret	; 2880
loc_2881:
	sub 002h	; 2881
	ld l,0b4h	; 2883
	add a,l	; 2885
	ld c,a	; 2886
	ld l,a	; 2887
	ld h,000h	; 2888
	ld de,0fb35h	; 288A
	call loc_2895	; 288D
	call Ym_WriteB	; 2890
	exx	; 2893
	ret	; 2894
loc_2895:
	add hl,de	; 2895
	ld a,03fh	; 2896
	and (hl)	; 2898
	ld (hl),a	; 2899
	exx	; 289A
	ld a,(hl)	; 289B
	and 003h	; 289C
	rrca	; 289E
	rrca	; 289F
	inc hl	; 28A0
	exx	; 28A1
	ld e,a	; 28A2
	or (ix+1)	; 28A3
	ld (ix+1),a	; 28A6
	ld a,e	; 28A9
	or (hl)	; 28AA
	ld (hl),a	; 28AB
	ld d,c	; 28AC
	ld e,a	; 28AD
	ret	; 28AE
loc_28AF:
	push iy	; 28AF
	sub 008h	; 28B1
	ld d,000h	; 28B3
	ld e,a	; 28B5
	ld iy,0fc53h	; 28B6
	add iy,de	; 28BA
	ld c,008h	; 28BC
	add a,c	; 28BE
	ld d,a	; 28BF
	ld a,(iy+8)	; 28C0
	and 01fh	; 28C3
	ld b,a	; 28C5
	exx	; 28C6
	ld a,(hl)	; 28C7
	inc hl	; 28C8
	rrca	; 28C9
	rrca	; 28CA
	and 0c0h	; 28CB
	ld e,a	; 28CD
	ld a,03fh	; 28CE
	and (ix+1)	; 28D0
	or e	; 28D3
	ld (ix+1),a	; 28D4
	ld a,e	; 28D7
	exx	; 28D8
	or b	; 28D9
	ld e,a	; 28DA
	ld (iy+8),e	; 28DB
	exx	; 28DE
	pop iy	; 28DF
	ret	; 28E1
loc_28E2:
	exx	; 28E2
	ld a,(ix+1)	; 28E3
	and 03fh	; 28E6
	ld b,a	; 28E8
	ld a,(hl)	; 28E9
	rrca	; 28EA
	rrca	; 28EB
	and 0c0h	; 28EC
	or b	; 28EE
	ld (ix+1),a	; 28EF
	inc hl	; 28F2
	ret	; 28F3
loc_28F4:
	exx	; 28F4
	inc hl	; 28F5
	ret	; 28F6
; Music41_Halt [C] stops the Z80
Music41_Halt:
	exx	; 28F7
	di	; 28F8
	halt	; 28F9
	ret	; 28FA
; Music40_End [C] end of the tune
Music40_End:
	exx	; 28FB
loc_28FC:
	xor a	; 28FC
	ld (0fe2dh),a	; 28FD
	ld (0fe2ch),a	; 2900
	call Fm_AllOff	; 2903
	ld a,(0fe33h)	; 2906
	or a	; 2909
	jr nz,loc_291E	; 290A
	ld de,01001h	; 290C
	call Ym_WriteA	; 290F
	ld de,01000h	; 2912
	call Ym_WriteA	; 2915
	ld de,00087h	; 2918
	call Ym_WriteB	; 291B
loc_291E:
	ld d,001h	; 291E
	ld e,03fh	; 2920
	call Ym_WriteB	; 2922
	call Bank_SetDefault	; 2925
	ld sp,(0fe24h)	; 2928
	jp loc_23D1	; 292C
; Music42_Restart [C] back to the first byte of the track
Music42_Restart:
	exx	; 292F
	ld l,(ix+11)	; 2930
	ld h,(ix+12)	; 2933
	ld (ix+9),l	; 2936
	ld (ix+10),h	; 2939
	ret	; 293C
; Music39_Jump [C] 2 bytes: address; ends most looping tunes
Music39_Jump:
	exx	; 293D
	ld e,(hl)	; 293E
	inc hl	; 293F
	ld h,(hl)	; 2940
	ld l,e	; 2941
	ret	; 2942
; Music31_Repeat [C] start of a passage played n times; 1 byte: n
Music31_Repeat:
	ld hl,0f827h	; 2943
	call loc_295C	; 2946
	exx	; 2949
	ld a,(hl)	; 294A
	inc hl	; 294B
	push hl	; 294C
	exx	; 294D
	ld c,a	; 294E
	inc (hl)	; 294F
	ld a,(hl)	; 2950
	call loc_2993	; 2951
	pop de	; 2954
	ld (hl),c	; 2955
	inc hl	; 2956
	ld (hl),e	; 2957
	inc hl	; 2958
	ld (hl),d	; 2959
	exx	; 295A
	ret	; 295B
loc_295C:
	ld a,(0fc3bh)	; 295C
	or a	; 295F
	jr nz,loc_296E	; 2960
	ld a,(0fe3ch)	; 2962
loc_2965:
	add a,a	; 2965
	add a,a	; 2966
	add a,a	; 2967
	add a,a	; 2968
	ld e,a	; 2969
	ld d,000h	; 296A
	add hl,de	; 296C
	ret	; 296D
loc_296E:
	ld a,(0fe3ch)	; 296E
	cp 00dh	; 2971
	jr z,loc_2987	; 2973
	cp 00ch	; 2975
	jr z,loc_298B	; 2977
	cp 00bh	; 2979
	jr z,loc_298F	; 297B
	cp 010h	; 297D
	jr z,loc_2983	; 297F
	jr loc_2965	; 2981
loc_2983:
	ld a,010h	; 2983
	jr loc_2965	; 2985
loc_2987:
	ld a,00fh	; 2987
	jr loc_2965	; 2989
loc_298B:
	ld a,011h	; 298B
	jr loc_2965	; 298D
loc_298F:
	ld a,012h	; 298F
	jr loc_2965	; 2991
loc_2993:
	ld e,a	; 2993
	add a,a	; 2994
	add a,e	; 2995
	ld e,a	; 2996
	ld d,000h	; 2997
	add hl,de	; 2999
	ret	; 299A
; Music34_RepeatEnd [C] end of the passage
Music34_RepeatEnd:
	ld hl,0f827h	; 299B
	call loc_295C	; 299E
	ld a,(hl)	; 29A1
	ld b,h	; 29A2
	ld c,l	; 29A3
	call loc_2993	; 29A4
	dec (hl)	; 29A7
	jr z,loc_29B2	; 29A8
	inc hl	; 29AA
	ld e,(hl)	; 29AB
	inc hl	; 29AC
	ld d,(hl)	; 29AD
	push de	; 29AE
	exx	; 29AF
	pop hl	; 29B0
	ret	; 29B1
loc_29B2:
	ld h,b	; 29B2
	ld l,c	; 29B3
	dec (hl)	; 29B4
	exx	; 29B5
	ret	; 29B6
; Music35_Call [C] plays a passage kept elsewhere; 2 bytes: address
Music35_Call:
	ld hl,0f957h	; 29B7
	call loc_295C	; 29BA
	inc (hl)	; 29BD
	ld a,(hl)	; 29BE
	call loc_2993	; 29BF
	exx	; 29C2
	ld e,(hl)	; 29C3
	inc hl	; 29C4
	ld d,(hl)	; 29C5
	inc hl	; 29C6
	ex de,hl	; 29C7
	push de	; 29C8
	exx	; 29C9
	pop de	; 29CA
	ld (hl),e	; 29CB
	inc hl	; 29CC
	ld (hl),d	; 29CD
	exx	; 29CE
	ret	; 29CF
; Music36_Return [C] end of a passage that was called
Music36_Return:
	exx	; 29D0
	push hl	; 29D1
	ld hl,0f957h	; 29D2
	call loc_295C	; 29D5
	ld a,(hl)	; 29D8
	or a	; 29D9
	jr z,loc_29E6	; 29DA
	dec (hl)	; 29DC
	call loc_2993	; 29DD
	ld e,(hl)	; 29E0
	inc hl	; 29E1
	ld h,(hl)	; 29E2
	ld l,e	; 29E3
	pop de	; 29E4
	ret	; 29E5
loc_29E6:
	pop hl	; 29E6
	ret	; 29E7
; Music3B_Effect [C] 1 byte: number in EffectBank18
Music3B_Effect:
	exx	; 29E8
	push ix	; 29E9
	push iy	; 29EB
	push hl	; 29ED
	ld a,(hl)	; 29EE
	call PlayEffectBank18	; 29EF
	pop hl	; 29F2
	pop iy	; 29F3
	pop ix	; 29F5
	inc hl	; 29F7
	ret	; 29F8
; Music43_VoiceB [C] 1 byte: number in VoiceBank19
Music43_VoiceB:
	exx	; 29F9
	push ix	; 29FA
	push iy	; 29FC
	push hl	; 29FE
	ld a,(hl)	; 29FF
	call loc_05A0	; 2A00
	pop hl	; 2A03
	pop iy	; 2A04
	pop ix	; 2A06
	inc hl	; 2A08
	ret	; 2A09
; Music3D_Gate [C] 1 byte: row of GateTable
Music3D_Gate:
	exx	; 2A0A
	ld b,(hl)	; 2A0B
	ld a,(0fe3ch)	; 2A0C
	call loc_2A6B	; 2A0F
	inc hl	; 2A12
	ret	; 2A13
; Music3F_Fade [C] 1 byte: speed
Music3F_Fade:
	exx	; 2A14
	ld a,001h	; 2A15
	ld (0fe27h),a	; 2A17
	ld a,(hl)	; 2A1A
	ld (iy+2),a	; 2A1B
	inc hl	; 2A1E
	ret	; 2A1F
; Music3A_Transpose [C] 1 byte: semitones + $88
Music3A_Transpose:
	exx	; 2A20
	ld a,(hl)	; 2A21
	sub 088h	; 2A22
	ld (ix+7),a	; 2A24
	inc hl	; 2A27
	ret	; 2A28
; Track_SetLength [C] length of a note in ticks
Track_SetLength:
	push hl	; 2A29
	ld c,a	; 2A2A
	rrca	; 2A2B
	rrca	; 2A2C
	rrca	; 2A2D
	and 01fh	; 2A2E
	push af	; 2A30
	ld hl,0fcddh	; 2A31
	ex af,af'	; 2A34
	ld e,a	; 2A35
	ld d,000h	; 2A36
	ex af,af'	; 2A38
	add hl,de	; 2A39
	ld b,(hl)	; 2A3A
	ld a,007h	; 2A3B
	cp b	; 2A3D
	jp z,loc_2A65	; 2A3E
	pop af	; 2A41
	ld d,c	; 2A42
	or a	; 2A43
	jr z,loc_2A52	; 2A44
	inc b	; 2A46
	ld e,000h	; 2A47
	ld c,a	; 2A49
loc_2A4A:
	add a,e	; 2A4A
	ld e,c	; 2A4B
	djnz loc_2A4A	; 2A4C
	ld b,a	; 2A4E
	ld a,d	; 2A4F
	jr loc_2A68	; 2A50
loc_2A52:
	ld a,c	; 2A52
	ld e,b	; 2A53
	ld d,000h	; 2A54
	ld hl,GateTable	; 2A56
	add hl,de	; 2A59
	add a,a	; 2A5A
	add a,a	; 2A5B
	add a,a	; 2A5C
	ld e,a	; 2A5D
	ld d,000h	; 2A5E
	add hl,de	; 2A60
	ld b,(hl)	; 2A61
	ld a,c	; 2A62
	jr loc_2A68	; 2A63
loc_2A65:
	pop af	; 2A65
	ld a,c	; 2A66
	ld b,c	; 2A67
loc_2A68:
	sub b	; 2A68
	pop hl	; 2A69
	ret	; 2A6A
loc_2A6B:
	push af	; 2A6B
	push hl	; 2A6C
	push de	; 2A6D
	ld e,a	; 2A6E
	ld d,000h	; 2A6F
	ld hl,0fcddh	; 2A71
	add hl,de	; 2A74
	ld a,b	; 2A75
	and 007h	; 2A76
	ld (hl),a	; 2A78
	pop de	; 2A79
	pop hl	; 2A7A
	pop af	; 2A7B
	ret	; 2A7C
; Tempo_Set [C] YM2610 timer B
Tempo_Set:
	push ix	; 2A7D
	ld ix,0faceh	; 2A7F
	ld e,a	; 2A83
	ld d,026h	; 2A84
	call Ym_WriteA	; 2A86
	ld (ix+6),a	; 2A89
	pop ix	; 2A8C
	ret	; 2A8E
loc_2A8F:
	push ix	; 2A8F
	ld ix,0faceh	; 2A91
	and 00fh	; 2A95
	add a,a	; 2A97
	ld e,a	; 2A98
	ld d,000h	; 2A99
	ld hl,dat_2B9D	; 2A9B
	add hl,de	; 2A9E
	ld e,(hl)	; 2A9F
	ld d,025h	; 2AA0
	call Ym_WriteA	; 2AA2
	ld (ix+5),e	; 2AA5
	inc hl	; 2AA8
	ld e,(hl)	; 2AA9
	ld d,024h	; 2AAA
	call Ym_WriteA	; 2AAC
	ld (ix+4),e	; 2AAF
	pop ix	; 2AB2
	ret	; 2AB4
; Ym_WriteA [C] register D = E, first port
Ym_WriteA:
	push af	; 2AB5
	ld a,d	; 2AB6
	out (004h),a	; 2AB7
	rst 008h	; 2AB9
	ld a,e	; 2ABA
	out (005h),a	; 2ABB
	rst 010h	; 2ABD
	pop af	; 2ABE
	ret	; 2ABF
; Ym_WriteB [C] register D = E, second port
Ym_WriteB:
	push af	; 2AC0
	ld a,d	; 2AC1
	out (006h),a	; 2AC2
	rst 008h	; 2AC4
	ld a,e	; 2AC5
	out (007h),a	; 2AC6
	rst 010h	; 2AC8
	pop af	; 2AC9
	ret	; 2ACA
loc_2ACB:
	push af	; 2ACB
	push bc	; 2ACC
	push de	; 2ACD
	push hl	; 2ACE
	push ix	; 2ACF
	cp 003h	; 2AD1
	jr nc,loc_2AE0	; 2AD3
	ld c,005h	; 2AD5
	ld hl,0fadeh	; 2AD7
	exx	; 2ADA
	ld c,004h	; 2ADB
	jp loc_2AEA	; 2ADD
loc_2AE0:
	ld c,007h	; 2AE0
	ld hl,0fb65h	; 2AE2
	exx	; 2AE5
	ld c,006h	; 2AE6
	sub 002h	; 2AE8
loc_2AEA:
	ld l,a	; 2AEA
	ld a,040h	; 2AEB
	add a,l	; 2AED
	ld b,a	; 2AEE
	ex af,af'	; 2AEF
	ld a,b	; 2AF0
	ex af,af'	; 2AF1
	ld a,l	; 2AF2
	exx	; 2AF3
	ld e,a	; 2AF4
	ld d,000h	; 2AF5
	add hl,de	; 2AF7
	push hl	; 2AF8
	pop ix	; 2AF9
	ld a,07fh	; 2AFB
	and b	; 2AFD
	ld b,a	; 2AFE
	ld e,080h	; 2AFF
	ld d,000h	; 2B01
	add hl,de	; 2B03
	ld a,(hl)	; 2B04
	and 007h	; 2B05
	ld e,a	; 2B07
	ld d,000h	; 2B08
	ld hl,dat_2B95	; 2B0A
	add hl,de	; 2B0D
	ld a,(hl)	; 2B0E
	bit 0,a	; 2B0F
	call nz,loc_2B2A	; 2B11
	bit 1,a	; 2B14
	call nz,loc_2B33	; 2B16
	bit 2,a	; 2B19
	call nz,loc_2B3C	; 2B1B
	bit 3,a	; 2B1E
	call nz,loc_2B45	; 2B20
	pop ix	; 2B23
	pop hl	; 2B25
	pop de	; 2B26
	pop bc	; 2B27
	pop af	; 2B28
	ret	; 2B29
loc_2B2A:
	ld (ix+16),b	; 2B2A
	ld l,000h	; 2B2D
	call loc_2B4A	; 2B2F
	ret	; 2B32
loc_2B33:
	ld (ix+24),b	; 2B33
	ld l,008h	; 2B36
	call loc_2B4A	; 2B38
	ret	; 2B3B
loc_2B3C:
	ld (ix+20),b	; 2B3C
	ld l,004h	; 2B3F
	call loc_2B4A	; 2B41
	ret	; 2B44
loc_2B45:
	ld (ix+28),b	; 2B45
	ld l,00ch	; 2B48
loc_2B4A:
	ex af,af'	; 2B4A
	add a,l	; 2B4B
	exx	; 2B4C
	out (c),a	; 2B4D
	ld a,b	; 2B4F
	ex af,af'	; 2B50
	rst 008h	; 2B51
	exx	; 2B52
	out (c),b	; 2B53
	rst 010h	; 2B55
	ret	; 2B56
loc_2B57:
	ex af,af'	; 2B57
	push de	; 2B58
	add a,003h	; 2B59
	ld d,a	; 2B5B
	ld a,b	; 2B5C
	ld e,b	; 2B5D
	call Ym_WriteA	; 2B5E
	pop de	; 2B61
	ex af,af'	; 2B62
	ret	; 2B63
loc_2B64:
	push af	; 2B64
	push de	; 2B65
	push ix	; 2B66
	ld ix,0fc53h	; 2B68
	ld e,a	; 2B6C
	ld d,000h	; 2B6D
	add ix,de	; 2B6F
	ld d,008h	; 2B71
	add a,d	; 2B73
	ld d,a	; 2B74
	ld e,b	; 2B75
	ld (ix+8),e	; 2B76
	call Ym_WriteB	; 2B79
	pop ix	; 2B7C
	pop de	; 2B7E
	pop af	; 2B7F
	ret	; 2B80
loc_2B81:
	push de	; 2B81
	push ix	; 2B82
	ld ix,0fc83h	; 2B84
	ld (ix+11),b	; 2B88
	ld d,01bh	; 2B8B
	ld e,b	; 2B8D
	call Ym_WriteA	; 2B8E
	pop ix	; 2B91
	pop de	; 2B93
	ret	; 2B94
dat_2B95:
	defb 008h,008h,008h,008h,00ah,00eh,00eh,00fh	; 2B95
dat_2B9D:
	defb 0ebh,002h,0d5h,001h,0c0h,000h,051h,000h,032h,000h,028h,000h,01eh,000h	; 2B9D
; GateTable [C] ticks cut from the end of a note: 8 columns of the length / 4, 8 rows chosen by command $3D
GateTable:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,001h,001h,001h,001h	; 2BAB
	defb 001h,001h,001h,001h,002h,002h,002h,002h,001h,001h,002h,002h,002h,002h,003h,003h	; 2BBB
	defb 001h,001h,002h,002h,003h,003h,004h,004h,001h,001h,002h,003h,003h,004h,005h,005h	; 2BCB
	defb 001h,002h,002h,003h,004h,005h,005h,006h,001h,002h,003h,004h,004h,005h,006h,007h	; 2BDB
; ChannelBits [C] 1, 2, 4, 8, 16, 32
ChannelBits:
	defb 001h,002h,004h,008h,010h,020h	; 2BEB
; ReplyTable [C] answer to codes $FC, $FD and $FE; 0 = answer the code itself. The 68000 never reads it
ReplyTable:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2BF1
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C01
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C11
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C21
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C31
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C41
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C51
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C61
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C71
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C81
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2C91
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2CA1
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2CB1
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2CC1
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2CD1
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,043h,012h,021h,000h	; 2CE1
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2CF1
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2D01
; MusicBanks [C] 1 = the tune is in the second position of the ROM windows
MusicBanks:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,000h	; 2D10
	defb 000h,000h,001h,000h,000h,000h,000h,000h,000h,001h,001h,001h,000h,000h,001h,000h	; 2D20
	defb 000h,001h,000h,000h,001h,000h,000h,001h,000h,000h,000h,000h,000h,000h,000h,000h	; 2D30
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2D40
; FmPatches [C] 20 FM instruments of 52 bytes
FmPatches:
	defb 001h,004h,000h,000h,000h,000h,000h,000h,006h,001h,014h,000h,01ah,000h,000h,001h	; 2D50
	defb 003h,001h,019h,019h,019h,019h,002h,006h,002h,00ch,00ah,00ah,009h,00fh,001h,001h	; 2D60
	defb 000h,00ah,003h,003h,003h,004h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2D70
	defb 000h,000h,000h,000h,007h,001h,003h,001h,0fdh,0ffh,000h,007h,001h,001h,018h,019h	; 2D80
	defb 023h,000h,001h,002h,002h,003h,01fh,01fh,01fh,01fh,00fh,00dh,009h,003h,00ah,002h	; 2D90
	defb 008h,008h,003h,009h,00bh,00bh,00dh,00fh,008h,00ah,000h,000h,000h,000h,000h,000h	; 2DA0
	defb 000h,000h,000h,000h,000h,000h,000h,000h,007h,006h,003h,0fdh,0fdh,001h,002h,001h	; 2DB0
	defb 002h,001h,01eh,019h,00fh,005h,000h,002h,002h,000h,01fh,01fh,01fh,01fh,003h,00ah	; 2DC0
	defb 003h,00ah,002h,002h,002h,002h,00ah,00ch,00ah,007h,003h,007h,003h,007h,000h,000h	; 2DD0
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,007h,005h,0feh,0fdh	; 2DE0
	defb 0ffh,001h,001h,003h,001h,002h,017h,00ch,014h,016h,000h,000h,001h,001h,01fh,01fh	; 2DF0
	defb 01fh,01fh,000h,000h,000h,000h,001h,002h,002h,003h,00ah,002h,002h,005h,00fh,00fh	; 2E00
	defb 00fh,00fh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2E10
	defb 007h,005h,000h,000h,000h,000h,001h,002h,002h,002h,01fh,008h,008h,007h,000h,000h	; 2E20
	defb 002h,000h,01fh,008h,00ah,00ah,008h,008h,008h,008h,000h,001h,000h,000h,000h,001h	; 2E30
	defb 001h,001h,002h,006h,007h,006h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2E40
	defb 000h,000h,000h,000h,007h,007h,0fdh,0feh,001h,003h,001h,002h,000h,001h,014h,000h	; 2E50
	defb 01ah,000h,000h,001h,003h,001h,00ah,00ah,00ah,00ah,000h,000h,000h,000h,00ah,00ah	; 2E60
	defb 009h,00fh,001h,001h,000h,00ah,00fh,00fh,00fh,00fh,000h,000h,000h,000h,000h,000h	; 2E70
	defb 000h,000h,000h,000h,000h,000h,000h,000h,006h,005h,000h,0feh,000h,001h,001h,000h	; 2E80
	defb 002h,001h,019h,012h,01ch,019h,003h,002h,002h,002h,01fh,01fh,01fh,01fh,000h,001h	; 2E90
	defb 002h,001h,001h,001h,000h,000h,008h,008h,008h,008h,009h,009h,009h,009h,000h,000h	; 2EA0
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,007h,005h,001h,001h	; 2EB0
	defb 0feh,000h,001h,002h,003h,004h,01ch,01dh,018h,00fh,003h,003h,002h,002h,01fh,01fh	; 2EC0
	defb 01fh,01fh,002h,005h,004h,008h,002h,003h,002h,003h,002h,001h,001h,00fh,006h,006h	; 2ED0
	defb 006h,006h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2EE0
	defb 007h,001h,000h,0feh,000h,000h,001h,001h,000h,000h,01ch,022h,01fh,000h,000h,001h	; 2EF0
	defb 001h,001h,01fh,01fh,01fh,01fh,010h,011h,009h,009h,007h,000h,000h,000h,00ch,00fh	; 2F00
	defb 00fh,00fh,008h,008h,008h,008h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2F10
	defb 000h,000h,000h,000h,007h,005h,001h,000h,000h,0ffh,001h,002h,002h,002h,01eh,019h	; 2F20
	defb 014h,014h,000h,001h,001h,001h,01fh,01fh,01fh,01fh,00ah,008h,00ah,008h,001h,000h	; 2F30
	defb 000h,000h,000h,000h,000h,000h,006h,005h,007h,007h,000h,000h,000h,000h,000h,000h	; 2F40
	defb 000h,000h,000h,000h,000h,000h,000h,000h,002h,004h,0fdh,0fdh,003h,003h,005h,001h	; 2F50
	defb 003h,001h,01eh,010h,019h,003h,001h,000h,000h,001h,014h,011h,012h,00dh,001h,003h	; 2F60
	defb 002h,008h,001h,001h,001h,001h,001h,002h,001h,002h,000h,007h,000h,007h,000h,000h	; 2F70
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,006h,004h,003h,001h	; 2F80
	defb 0ffh,0fdh,000h,002h,003h,001h,021h,000h,01eh,000h,001h,002h,001h,002h,01fh,01fh	; 2F90
	defb 01fh,01fh,008h,008h,002h,001h,00ah,00ah,008h,008h,003h,009h,00bh,00bh,005h,005h	; 2FA0
	defb 005h,006h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2FB0
	defb 000h,006h,000h,000h,000h,000h,001h,001h,001h,001h,014h,014h,000h,000h,000h,000h	; 2FC0
	defb 000h,000h,01fh,00fh,00fh,00fh,00ah,00ah,008h,008h,000h,000h,000h,000h,000h,000h	; 2FD0
	defb 000h,000h,003h,007h,007h,007h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 2FE0
	defb 000h,000h,000h,000h,007h,001h,0fdh,003h,002h,0ffh,006h,006h,001h,001h,034h,02eh	; 2FF0
	defb 00fh,006h,003h,001h,002h,002h,018h,018h,016h,014h,001h,01bh,003h,008h,001h,004h	; 3000
	defb 001h,001h,00fh,002h,003h,003h,003h,003h,004h,005h,000h,000h,000h,000h,000h,000h	; 3010
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,006h,000h,000h,000h,000h,001h,002h	; 3020
	defb 000h,001h,014h,019h,000h,000h,000h,000h,000h,000h,01fh,014h,014h,00fh,000h,000h	; 3030
	defb 001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,00ah,00ah,00ah,00ah,000h,000h	; 3040
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,007h,004h,003h,0fdh	; 3050
	defb 003h,0fdh,008h,002h,002h,001h,028h,014h,014h,000h,001h,000h,002h,000h,01fh,01fh	; 3060
	defb 01fh,01fh,00fh,00ah,009h,008h,00fh,006h,006h,006h,00fh,00fh,00fh,00fh,008h,007h	; 3070
	defb 007h,007h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 3080
	defb 005h,004h,002h,0fdh,0feh,003h,003h,002h,002h,001h,015h,063h,040h,05ah,000h,000h	; 3090
	defb 000h,000h,008h,009h,007h,008h,003h,002h,001h,003h,00ah,00bh,00ah,00ch,000h,001h	; 30A0
	defb 009h,002h,007h,007h,007h,007h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 30B0
	defb 000h,000h,000h,000h,007h,006h,000h,001h,000h,0ffh,002h,001h,002h,001h,01dh,036h	; 30C0
	defb 01bh,000h,000h,003h,000h,002h,01fh,01fh,01fh,01fh,001h,000h,001h,000h,004h,004h	; 30D0
	defb 004h,007h,001h,00fh,000h,002h,00ah,006h,006h,007h,000h,000h,000h,000h,000h,000h	; 30E0
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,004h,003h,0fdh,0fdh,003h,003h,008h	; 30F0
	defb 004h,000h,015h,063h,040h,05ah,000h,000h,000h,000h,00fh,00fh,00fh,00fh,00ch,00ch	; 3100
	defb 00ch,005h,006h,005h,006h,000h,000h,001h,009h,002h,007h,007h,007h,007h,000h,000h	; 3110
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,004h,000h,000h	; 3120
	defb 000h,000h,000h,000h,006h,001h,014h,000h,01ah,000h,000h,001h,003h,001h,019h,019h	; 3130
	defb 019h,019h,002h,006h,002h,00ch,00ah,00ah,009h,00fh,001h,001h,000h,00ah,004h,005h	; 3140
	defb 002h,005h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 3150
; MusicTable [C] address of each tune, from code $20
MusicTable:
	defb 06fh,05bh,0e4h,05bh,02bh,083h,083h,09bh,000h,000h,000h,000h,0f3h,0ach,022h,0b4h	; 3160
	defb 000h,000h,000h,000h,041h,0bdh,000h,080h,001h,090h,066h,09bh,0cch,0ach,09eh,0cbh	; 3170
	defb 0dfh,0cch,082h,0ceh,004h,0bdh,034h,0d0h,0e0h,0d3h,031h,0d8h,070h,0d9h,000h,000h	; 3180
	defb 083h,0ddh,0a5h,0c2h,0cfh,0c5h,048h,0d1h,084h,0e3h,000h,0e7h,0deh,0d3h,08eh,0e9h	; 3190
	defb 06ah,0edh,0e0h,0d5h,056h,0eeh,00ah,0efh,0dbh,0e2h,000h,000h,000h,000h,072h,0e6h	; 31A0
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 31B0
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 31C0
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,011h,0f5h	; 31D0
; SsgEffectTable [C] address of each SSG effect, from code $60
SsgEffectTable:
	defb 0d3h,034h,00eh,036h,0b9h,036h,019h,037h,0c1h,037h,0eeh,037h,0dbh,038h,0ceh,039h	; 31E0
	defb 0b2h,03ah,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 31F0
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 3200
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,018h,03bh	; 3210
	defb 001h,024h,032h,001h,080h,09eh,044h,003h,002h,08fh,0eah,002h,00eh,0eah,002h,00dh	; 3220
	defb 0eah,002h,00ch,0eah,002h,00bh,0eah,002h,00ah,0eah,002h,009h,0eah,002h,008h,0eah	; 3230
	defb 002h,007h,0eah,002h,006h,0eah,002h,005h,0eah,002h,004h,0eah,002h,003h,0eah,002h	; 3240
	defb 002h,0eah,002h,001h,0eah,012h,000h,0eah,030h,080h,0eah,030h,080h,0eah,002h,081h	; 3250
	defb 0eah,002h,002h,0eah,002h,003h,0eah,002h,004h,0eah,002h,005h,0eah,002h,006h,0eah	; 3260
	defb 002h,007h,0eah,002h,008h,0eah,002h,009h,0eah,002h,00ah,0eah,002h,00bh,0eah,002h	; 3270
	defb 00ch,0eah,002h,00dh,0eah,002h,00eh,0eah,002h,00fh,0eah,002h,010h,0eah,002h,011h	; 3280
	defb 0eah,002h,012h,0eah,002h,013h,0eah,002h,014h,0eah,002h,015h,0eah,002h,016h,0eah	; 3290
	defb 002h,017h,0eah,002h,018h,0eah,05ah,000h,001h,0ach,032h,001h,080h,09eh,044h,003h	; 32A0
	defb 030h,080h,0c7h,030h,000h,0c7h,018h,000h,0c7h,030h,080h,0cbh,030h,000h,0cbh,030h	; 32B0
	defb 000h,0cbh,05ah,000h,001h,0c8h,032h,001h,080h,09eh,044h,003h,030h,080h,0d2h,020h	; 32C0
	defb 000h,0d3h,030h,080h,0d3h,030h,000h,0d3h,030h,000h,0d3h,020h,000h,0d3h,030h,080h	; 32D0
	defb 0d4h,030h,000h,0d4h,020h,000h,0d4h,05ah,000h,001h,0edh,032h,001h,080h,09eh,044h	; 32E0
	defb 003h,030h,080h,0d5h,030h,000h,0d5h,018h,000h,0d5h,018h,000h,0d5h,030h,080h,0d6h	; 32F0
	defb 030h,000h,0d6h,030h,000h,0d6h,030h,000h,0d6h,05ah,000h,001h,00fh,033h,001h,080h	; 3300
	defb 09eh,044h,003h,030h,080h,0d7h,01ah,000h,0d7h,030h,080h,0d8h,030h,000h,0d8h,01ah	; 3310
	defb 000h,0d8h,030h,080h,0d9h,030h,000h,0d9h,030h,000h,0d9h,05ah,000h,001h,031h,033h	; 3320
	defb 001h,080h,09eh,00ch,040h,000h,030h,080h,0b7h,030h,000h,0b7h,030h,000h,0b7h,030h	; 3330
	defb 000h,0b7h,030h,000h,0b7h,05ah,000h,001h,04bh,033h,001h,080h,09ah,044h,001h,00dh	; 3340
	defb 040h,000h,030h,080h,0b7h,030h,000h,0b7h,030h,000h,0b7h,030h,000h,0b7h,02fh,000h	; 3350
	defb 0b7h,05ah,000h,001h,067h,033h,001h,080h,09ch,044h,003h,018h,083h,03fh,030h,080h	; 3360
	defb 03fh,030h,080h,03fh,018h,084h,03fh,018h,082h,03fh,030h,080h,03fh,05ah,000h,004h	; 3370
	defb 083h,033h,001h,080h,09fh,044h,002h,002h,040h,000h,002h,08fh,0eah,002h,00eh,0eah	; 3380
	defb 002h,00dh,0eah,002h,00ch,0eah,002h,00bh,0eah,002h,00ah,0eah,002h,009h,0eah,002h	; 3390
	defb 008h,0eah,002h,007h,0eah,002h,006h,0eah,002h,005h,0eah,002h,004h,0eah,002h,003h	; 33A0
	defb 0eah,002h,002h,0eah,002h,001h,0eah,012h,000h,0eah,030h,080h,0eah,030h,080h,0eah	; 33B0
	defb 030h,080h,0eah,018h,080h,0eah,002h,081h,0eah,002h,002h,0eah,002h,003h,0eah,002h	; 33C0
	defb 004h,0eah,002h,005h,0eah,002h,006h,0eah,002h,007h,0eah,002h,008h,0eah,002h,009h	; 33D0
	defb 0eah,002h,00ah,0eah,002h,00bh,0eah,002h,00ch,0eah,002h,00dh,0eah,002h,00eh,0eah	; 33E0
	defb 002h,00fh,0eah,010h,08dh,0edh,00ch,08fh,0edh,016h,088h,0edh,00ch,08bh,0edh,008h	; 33F0
	defb 08dh,0edh,012h,089h,0edh,00ch,08eh,0edh,024h,088h,0edh,00ch,08fh,0edh,008h,08dh	; 3400
	defb 0edh,018h,08ah,0edh,030h,088h,0edh,05ah,000h,005h,083h,033h,001h,080h,09fh,044h	; 3410
	defb 003h,003h,040h,000h,002h,040h,000h,002h,08fh,0eah,002h,00eh,0eah,002h,00dh,0eah	; 3420
	defb 002h,00ch,0eah,002h,00bh,0eah,002h,00ah,0eah,002h,009h,0eah,002h,008h,0eah,002h	; 3430
	defb 007h,0eah,002h,006h,0eah,002h,005h,0eah,002h,004h,0eah,002h,003h,0eah,002h,002h	; 3440
	defb 0eah,002h,001h,0eah,012h,000h,0eah,030h,080h,0eah,030h,080h,0eah,030h,080h,0eah	; 3450
	defb 018h,080h,0eah,002h,081h,0eah,002h,002h,0eah,002h,003h,0eah,002h,004h,0eah,002h	; 3460
	defb 005h,0eah,002h,006h,0eah,002h,007h,0eah,002h,008h,0eah,002h,009h,0eah,002h,00ah	; 3470
	defb 0eah,002h,00bh,0eah,002h,00ch,0eah,002h,00dh,0eah,002h,00eh,0eah,002h,00fh,0eah	; 3480
	defb 006h,08ch,0edh,00ch,08eh,0edh,016h,088h,0edh,00ch,08bh,0edh,004h,08eh,0edh,006h	; 3490
	defb 08dh,0edh,018h,08ah,0edh,024h,088h,0edh,004h,08ch,0edh,008h,08ah,0edh,030h,088h	; 34A0
	defb 0edh,05ah,000h,001h,0b8h,034h,0a0h,001h,080h,0b8h,046h,000h,030h,080h,02bh,030h	; 34B0
	defb 000h,02bh,01ch,000h,02bh,030h,080h,02ch,030h,000h,02ch,030h,000h,02ch,030h,000h	; 34C0
	defb 02ch,059h,000h,005h,0e1h,034h,042h,035h,0a6h,035h,007h,036h,001h,001h,001h,001h	; 34D0
	defb 000h,002h,08dh,0ach,002h,00dh,0aeh,002h,00dh,0a0h,002h,00dh,0cch,002h,088h,0ach	; 34E0
	defb 001h,008h,0aeh,001h,008h,0a0h,001h,008h,0cch,002h,083h,0ach,001h,003h,0aeh,001h	; 34F0
	defb 003h,0a0h,001h,003h,0cch,002h,084h,0ach,001h,004h,0aeh,001h,004h,0a0h,001h,004h	; 3500
	defb 0cch,002h,083h,0ach,001h,003h,0aeh,001h,003h,0a0h,001h,003h,0cch,002h,081h,0ach	; 3510
	defb 001h,001h,0aeh,001h,001h,0a0h,001h,001h,0cch,002h,080h,0ach,001h,000h,0aeh,001h	; 3520
	defb 000h,0a0h,001h,000h,0cch,002h,080h,0ach,001h,000h,0aeh,001h,000h,0a0h,001h,000h	; 3530
	defb 0cch,055h,001h,040h,000h,002h,08dh,0bch,002h,00dh,0beh,002h,00dh,0b0h,002h,00dh	; 3540
	defb 0dch,002h,088h,0bch,001h,008h,0beh,001h,008h,0b0h,001h,008h,0dch,002h,083h,0bch	; 3550
	defb 001h,003h,0beh,001h,003h,0b0h,001h,003h,0dch,002h,084h,0bch,001h,004h,0beh,001h	; 3560
	defb 004h,0b0h,001h,004h,0dch,002h,083h,0bch,001h,003h,0beh,001h,003h,0b0h,001h,003h	; 3570
	defb 0dch,002h,081h,0bch,001h,001h,0beh,001h,001h,0b0h,001h,001h,0dch,002h,080h,0bch	; 3580
	defb 001h,000h,0beh,001h,000h,0b0h,001h,000h,0dch,002h,080h,0bch,001h,000h,0beh,001h	; 3590
	defb 000h,0b0h,001h,000h,0dch,055h,002h,08dh,080h,002h,00dh,0ach,002h,00dh,0aeh,002h	; 35A0
	defb 00dh,0a0h,002h,088h,080h,001h,008h,0ach,001h,008h,0aeh,001h,008h,0a0h,002h,083h	; 35B0
	defb 080h,001h,003h,0ach,001h,003h,0aeh,001h,003h,0a0h,002h,084h,080h,001h,004h,0ach	; 35C0
	defb 001h,004h,0aeh,001h,004h,0a0h,002h,083h,080h,001h,003h,0ach,001h,003h,0aeh,001h	; 35D0
	defb 003h,0a0h,002h,081h,080h,001h,001h,0ach,001h,001h,0aeh,001h,001h,0a0h,002h,080h	; 35E0
	defb 080h,001h,000h,0ach,001h,000h,0aeh,001h,000h,0a0h,002h,080h,080h,001h,000h,0ach	; 35F0
	defb 001h,000h,0aeh,001h,000h,0a0h,055h,030h,040h,000h,030h,040h,000h,055h,005h,01ch	; 3600
	defb 036h,04dh,036h,081h,036h,0b2h,036h,001h,001h,001h,001h,000h,002h,08ah,0c0h,002h	; 3610
	defb 00ah,0a0h,002h,08ah,0cbh,002h,00ah,0abh,002h,087h,0c0h,002h,007h,0a0h,002h,087h	; 3620
	defb 0cbh,002h,007h,0abh,002h,083h,0c0h,002h,003h,0a0h,002h,083h,0cbh,002h,003h,0abh	; 3630
	defb 002h,080h,0c0h,002h,000h,0a0h,002h,080h,0cbh,002h,000h,0abh,055h,001h,040h,000h	; 3640
	defb 002h,08ah,0c0h,002h,00ah,0a0h,002h,08ah,0cbh,002h,00ah,0abh,002h,087h,0c0h,002h	; 3650
	defb 007h,0a0h,002h,087h,0cbh,002h,007h,0abh,002h,083h,0c0h,002h,003h,0a0h,002h,083h	; 3660
	defb 0cbh,002h,003h,0abh,002h,080h,0c0h,002h,000h,0a0h,002h,080h,0cbh,002h,000h,0abh	; 3670
	defb 055h,002h,08ah,0d0h,002h,00ah,0b0h,002h,08ah,0dbh,002h,00ah,0bbh,002h,085h,0d0h	; 3680
	defb 002h,005h,0b0h,002h,085h,0dbh,002h,005h,0bbh,002h,083h,0d0h,002h,003h,0b0h,002h	; 3690
	defb 083h,0dbh,002h,003h,0bbh,002h,080h,0d0h,002h,000h,0b0h,002h,080h,0dbh,002h,000h	; 36A0
	defb 0bbh,055h,030h,040h,000h,030h,040h,000h,055h,005h,0c7h,036h,0e0h,036h,0f9h,036h	; 36B0
	defb 012h,037h,001h,001h,001h,001h,000h,001h,08bh,0aeh,001h,08bh,0a0h,001h,088h,0aeh	; 36C0
	defb 001h,088h,0a0h,001h,084h,0aeh,001h,084h,0a0h,001h,081h,0aeh,001h,081h,0a0h,055h	; 36D0
	defb 001h,08bh,0ach,001h,08bh,0aeh,001h,08ah,0ach,001h,08ah,0aeh,001h,084h,0ach,001h	; 36E0
	defb 084h,0aeh,001h,081h,0ach,001h,081h,0aeh,055h,001h,08bh,0beh,001h,08bh,0b0h,001h	; 36F0
	defb 088h,0beh,001h,088h,0b0h,001h,084h,0beh,001h,084h,0b0h,001h,081h,0beh,001h,081h	; 3700
	defb 0b0h,055h,030h,040h,000h,030h,040h,000h,055h,005h,027h,037h,058h,037h,089h,037h	; 3710
	defb 0bah,037h,001h,001h,001h,001h,000h,002h,08bh,0aeh,002h,08bh,0a0h,002h,08bh,0aeh	; 3720
	defb 002h,08bh,0a0h,002h,087h,0aeh,002h,087h,0a0h,002h,087h,0aeh,002h,087h,0a0h,002h	; 3730
	defb 083h,0aeh,002h,083h,0a0h,002h,083h,0aeh,002h,083h,0a0h,002h,082h,0aeh,002h,082h	; 3740
	defb 0a0h,002h,082h,0aeh,002h,082h,0a0h,055h,002h,08bh,0ach,002h,08bh,0aeh,002h,08bh	; 3750
	defb 0ach,002h,08bh,0aeh,002h,087h,0ach,002h,087h,0aeh,002h,087h,0ach,002h,087h,0aeh	; 3760
	defb 002h,083h,0ach,002h,083h,0aeh,002h,083h,0ach,002h,083h,0aeh,002h,081h,0ach,002h	; 3770
	defb 081h,0aeh,002h,081h,0ach,002h,081h,0aeh,055h,002h,08bh,0beh,002h,08bh,0b0h,002h	; 3780
	defb 08bh,0beh,002h,08bh,0b0h,002h,087h,0beh,002h,087h,0b0h,002h,087h,0beh,002h,087h	; 3790
	defb 0b0h,002h,083h,0beh,002h,083h,0b0h,002h,083h,0beh,002h,083h,0b0h,002h,081h,0beh	; 37A0
	defb 002h,081h,0b0h,002h,081h,0beh,002h,081h,0b0h,055h,030h,040h,000h,030h,040h,000h	; 37B0
	defb 055h,005h,0cfh,037h,0d6h,037h,0e0h,037h,0e7h,037h,001h,001h,001h,001h,000h,002h	; 37C0
	defb 088h,0ach,002h,080h,0ach,055h,001h,080h,09ch,002h,088h,09ch,001h,080h,09ch,055h	; 37D0
	defb 002h,080h,08ch,002h,088h,08ch,055h,030h,040h,000h,030h,040h,000h,055h,005h,0fch	; 37E0
	defb 037h,042h,038h,08bh,038h,0d4h,038h,001h,001h,001h,001h,000h,003h,08dh,0a0h,003h	; 37F0
	defb 083h,0a0h,002h,08dh,0aah,002h,08ch,0abh,002h,08ch,0cch,002h,08ah,0aah,002h,08ah	; 3800
	defb 0abh,002h,08ah,0cch,002h,088h,0aah,002h,088h,0abh,002h,088h,0cch,002h,086h,0aah	; 3810
	defb 002h,086h,0abh,002h,086h,0cch,002h,085h,0aah,002h,084h,0abh,002h,084h,0cch,002h	; 3820
	defb 082h,0aah,002h,082h,0abh,002h,082h,0cch,002h,081h,0aah,002h,081h,0abh,002h,081h	; 3830
	defb 0cch,055h,001h,040h,000h,003h,08ch,0aeh,003h,083h,0aeh,002h,08ch,0afh,002h,08ch	; 3840
	defb 0a0h,002h,08ch,0aeh,002h,08ah,0afh,002h,08ah,0a0h,002h,08ah,0aeh,002h,088h,0afh	; 3850
	defb 002h,088h,0a0h,002h,088h,0aeh,002h,086h,0afh,002h,086h,0a0h,002h,086h,0aeh,002h	; 3860
	defb 084h,0afh,002h,084h,0a0h,002h,084h,0aeh,002h,082h,0afh,002h,082h,0a0h,002h,082h	; 3870
	defb 0aeh,002h,081h,0afh,002h,081h,0a0h,002h,081h,0aeh,055h,001h,040h,000h,003h,08ch	; 3880
	defb 0b0h,003h,083h,0b0h,002h,08ch,0bah,002h,08ch,0bbh,002h,08ch,0dch,002h,08ah,0bah	; 3890
	defb 002h,08ah,0bbh,002h,08ah,0dch,002h,088h,0bah,002h,088h,0bbh,002h,088h,0dch,002h	; 38A0
	defb 086h,0bah,002h,086h,0bbh,002h,086h,0dch,002h,084h,0bah,002h,084h,0bbh,002h,084h	; 38B0
	defb 0dch,002h,082h,0bah,002h,082h,0bbh,002h,082h,0dch,002h,081h,0bah,002h,081h,0bbh	; 38C0
	defb 002h,081h,0dch,055h,030h,040h,000h,030h,040h,000h,055h,005h,0e9h,038h,032h,039h	; 38D0
	defb 07eh,039h,0c7h,039h,001h,001h,001h,001h,000h,002h,08ch,0cch,002h,00ch,0ceh,002h	; 38E0
	defb 00ch,0c0h,001h,00ch,0cch,002h,007h,0cch,001h,007h,0ceh,001h,007h,0c0h,002h,007h	; 38F0
	defb 0cch,002h,003h,0cch,001h,003h,0ceh,002h,003h,0c0h,001h,003h,0cch,002h,001h,0cch	; 3900
	defb 001h,001h,0ceh,001h,001h,0c0h,002h,001h,0cch,001h,000h,0cch,001h,000h,0ceh,001h	; 3910
	defb 000h,0c0h,001h,000h,0cch,002h,000h,0cch,001h,000h,0ceh,002h,000h,0c0h,001h,000h	; 3920
	defb 0cch,055h,001h,040h,000h,002h,08ch,0dch,002h,00ch,0deh,002h,00ch,0d0h,001h,00ch	; 3930
	defb 0dch,002h,007h,0dch,001h,007h,0deh,001h,007h,0d0h,002h,007h,0dch,002h,003h,0dch	; 3940
	defb 001h,003h,0deh,002h,003h,0d0h,001h,003h,0dch,002h,001h,0dch,001h,001h,0deh,001h	; 3950
	defb 001h,0d0h,002h,001h,0dch,002h,000h,0dch,001h,000h,0deh,001h,000h,0ddh,001h,000h	; 3960
	defb 0dch,002h,000h,0dch,001h,000h,0deh,002h,000h,0d0h,001h,000h,0dch,055h,002h,08ch	; 3970
	defb 0a0h,002h,00ch,0cch,002h,00ch,0ceh,001h,00ch,0c0h,002h,007h,0a0h,001h,007h,0cch	; 3980
	defb 001h,007h,0ceh,002h,007h,0c0h,002h,003h,0a0h,001h,003h,0cch,002h,003h,0ceh,001h	; 3990
	defb 003h,0c0h,002h,001h,0a0h,001h,001h,0cch,001h,001h,0ceh,002h,001h,0c0h,001h,000h	; 39A0
	defb 0a0h,001h,000h,0cch,001h,000h,0ceh,001h,000h,0c0h,002h,000h,0a0h,001h,000h,0cch	; 39B0
	defb 002h,000h,0ceh,001h,000h,0c0h,055h,030h,040h,000h,030h,040h,000h,055h,003h,0dch	; 39C0
	defb 039h,01fh,03ah,065h,03ah,0abh,03ah,001h,001h,001h,001h,000h,003h,08bh,0abh,002h	; 39D0
	defb 08bh,0cdh,002h,08bh,0ceh,002h,08bh,0cfh,002h,088h,0cdh,002h,089h,0ceh,002h,089h	; 39E0
	defb 0cfh,002h,087h,0cdh,002h,087h,0ceh,002h,087h,0cfh,002h,085h,0cdh,002h,085h,0ceh	; 39F0
	defb 002h,085h,0cfh,002h,083h,0cdh,002h,083h,0ceh,002h,083h,0cfh,002h,081h,0cdh,002h	; 3A00
	defb 081h,0ceh,002h,081h,0cfh,002h,080h,0cdh,002h,080h,0ceh,002h,080h,0cfh,055h,001h	; 3A10
	defb 040h,000h,003h,08bh,0a0h,002h,08bh,0abh,002h,08bh,0cch,002h,08bh,0cdh,002h,089h	; 3A20
	defb 0abh,002h,089h,0cch,002h,089h,0cdh,002h,087h,0abh,002h,087h,0cch,002h,087h,0cdh	; 3A30
	defb 002h,085h,0abh,002h,085h,0cch,002h,085h,0cdh,002h,083h,0abh,002h,083h,0cch,002h	; 3A40
	defb 083h,0cdh,002h,081h,0abh,002h,081h,0cch,002h,081h,0cdh,002h,080h,0abh,002h,080h	; 3A50
	defb 0cch,002h,080h,0cdh,055h,001h,040h,000h,003h,08bh,0bbh,002h,08bh,0ddh,002h,08bh	; 3A60
	defb 0deh,002h,08bh,0dfh,002h,089h,0ddh,002h,089h,0deh,002h,089h,0dfh,002h,087h,0ddh	; 3A70
	defb 002h,087h,0deh,002h,087h,0dfh,002h,085h,0ddh,002h,085h,0deh,002h,085h,0dfh,002h	; 3A80
	defb 083h,0ddh,002h,083h,0deh,002h,083h,0dfh,002h,081h,0ddh,002h,081h,0deh,002h,081h	; 3A90
	defb 0dfh,002h,080h,0ddh,002h,080h,0deh,002h,080h,0dfh,055h,030h,040h,000h,030h,040h	; 3AA0
	defb 000h,055h,005h,0c0h,03ah,0d9h,03ah,0f5h,03ah,011h,03bh,001h,001h,001h,001h,000h	; 3AB0
	defb 002h,08bh,0abh,002h,08bh,0cbh,002h,086h,0abh,002h,086h,0cbh,002h,084h,0abh,002h	; 3AC0
	defb 084h,0cbh,002h,082h,0abh,002h,082h,0cbh,055h,001h,040h,000h,002h,08bh,0a0h,002h	; 3AD0
	defb 08bh,0c0h,002h,086h,0a0h,002h,086h,0c0h,002h,084h,0a0h,002h,084h,0c0h,002h,082h	; 3AE0
	defb 0a0h,002h,082h,0c0h,055h,001h,040h,000h,002h,08bh,0bbh,002h,08bh,0dbh,002h,086h	; 3AF0
	defb 0bbh,002h,086h,0dbh,002h,084h,0bbh,002h,084h,0dbh,002h,082h,0bbh,002h,082h,0dbh	; 3B00
	defb 055h,030h,040h,000h,030h,040h,000h,055h,000h,026h,03bh,057h,03bh,085h,03bh,0b3h	; 3B10
	defb 03bh,001h,001h,001h,001h,000h,053h,00eh,000h,001h,051h,000h,004h,08ah,08dh,004h	; 3B20
	defb 006h,08dh,004h,08ah,0ach,004h,006h,0ach,004h,08ah,0abh,004h,006h,0abh,004h,088h	; 3B30
	defb 0abh,004h,004h,0abh,004h,086h,0abh,004h,003h,0abh,004h,084h,0abh,004h,002h,0abh	; 3B40
	defb 004h,082h,0abh,004h,001h,0abh,055h,002h,040h,000h,004h,08ah,08fh,004h,006h,08fh	; 3B50
	defb 004h,08ah,0aeh,004h,006h,0aeh,004h,08ah,0cdh,004h,006h,0cdh,004h,088h,0cdh,004h	; 3B60
	defb 004h,0cdh,004h,086h,0cdh,004h,003h,0cdh,004h,084h,0cdh,004h,002h,0cdh,004h,082h	; 3B70
	defb 0cdh,004h,001h,0cdh,055h,004h,040h,000h,004h,08ah,08ah,004h,004h,08ah,004h,08ah	; 3B80
	defb 0a0h,004h,006h,0a0h,004h,08ah,0c4h,004h,004h,0c4h,004h,088h,0c4h,004h,004h,0c4h	; 3B90
	defb 004h,086h,0c4h,004h,003h,0c4h,004h,084h,0c4h,004h,002h,0c4h,004h,082h,0c4h,004h	; 3BA0
	defb 001h,0c4h,055h,030h,040h,000h,00ah,040h,000h,042h	; 3BB0
; EffectBank18Allowed [C] bitmap: numbers that $18 may play
EffectBank18Allowed:
	defb 000h,000h,000h,000h,000h,000h,000h,01fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,003h	; 3BBA
	defb 0ffh,0ffh,03fh,003h,000h,007h,0e0h,07fh,0e0h,0f3h,0c0h,01fh,0ffh,0ffh,000h,000h	; 3BCA
; EffectBank1AAllowed [C] bitmap: numbers that $1A may play
EffectBank1AAllowed:
	defb 000h,000h,07fh,0ffh,00fh,0c0h,001h,01fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 3BDA
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,07fh,0ffh,0fbh,0ffh,0ffh,0ffh,0ffh,000h,000h	; 3BEA
; EffectBank18 [C] 240 records of 11 bytes: priority, start, end, repeats, repeat start and end, volume and side; also read by the music
EffectBank18:
	defb 001h,000h,000h,088h,001h,000h,000h,000h,0ffh,0ffh,0dfh,001h,089h,001h,0d3h,001h	; 3BFA
	defb 000h,000h,000h,0ffh,0ffh,0dfh,001h,0d4h,001h,0dbh,001h,000h,000h,000h,0ffh,0ffh	; 3C0A
	defb 0dfh,001h,0dch,001h,0e3h,001h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0e4h,001h,0ech	; 3C1A
	defb 001h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0edh,001h,0ffh,001h,000h,000h,000h,0ffh	; 3C2A
	defb 0ffh,0dfh,001h,000h,002h,044h,002h,000h,000h,000h,0ffh,0ffh,0dfh,001h,045h,002h	; 3C3A
	defb 07dh,002h,000h,000h,000h,0ffh,0ffh,0dfh,001h,07eh,002h,0b2h,002h,000h,000h,000h	; 3C4A
	defb 0ffh,0ffh,0dfh,001h,0b3h,002h,0e3h,002h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0e4h	; 3C5A
	defb 002h,00dh,003h,000h,000h,000h,0ffh,0ffh,0dfh,001h,00eh,003h,036h,003h,000h,000h	; 3C6A
	defb 000h,0ffh,0ffh,0dfh,001h,037h,003h,05fh,003h,000h,000h,000h,0ffh,0ffh,0dfh,001h	; 3C7A
	defb 060h,003h,087h,003h,000h,000h,000h,0ffh,0ffh,0dfh,001h,088h,003h,0aeh,003h,000h	; 3C8A
	defb 000h,000h,0ffh,0ffh,0dfh,001h,0afh,003h,0d5h,003h,000h,000h,000h,0ffh,0ffh,0dfh	; 3C9A
	defb 001h,0d6h,003h,0dfh,003h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0e0h,003h,0eah,003h	; 3CAA
	defb 000h,000h,000h,0ffh,0ffh,0dfh,001h,0ebh,003h,0ffh,003h,000h,000h,000h,0ffh,0ffh	; 3CBA
	defb 0dfh,001h,000h,004h,026h,004h,000h,000h,000h,0ffh,0ffh,0dfh,001h,027h,004h,04ch	; 3CCA
	defb 004h,000h,000h,000h,0ffh,0ffh,0dfh,001h,04dh,004h,072h,004h,000h,000h,000h,0ffh	; 3CDA
	defb 0ffh,0dfh,001h,073h,004h,098h,004h,000h,000h,000h,0ffh,0ffh,0dfh,001h,099h,004h	; 3CEA
	defb 0bdh,004h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0beh,004h,0e2h,004h,000h,000h,000h	; 3CFA
	defb 0ffh,0ffh,0dfh,001h,0e3h,004h,007h,005h,000h,000h,000h,0ffh,0ffh,0dfh,001h,008h	; 3D0A
	defb 005h,02ah,005h,000h,000h,000h,0ffh,0ffh,0dfh,001h,02bh,005h,04dh,005h,000h,000h	; 3D1A
	defb 000h,0ffh,0ffh,0dfh,001h,04eh,005h,070h,005h,000h,000h,000h,0ffh,0ffh,0dfh,001h	; 3D2A
	defb 071h,005h,092h,005h,000h,000h,000h,0ffh,0ffh,0dfh,001h,093h,005h,0adh,005h,000h	; 3D3A
	defb 000h,000h,0ffh,0ffh,0dfh,001h,0aeh,005h,0c7h,005h,000h,000h,000h,0ffh,0ffh,0dfh	; 3D4A
	defb 001h,0c8h,005h,0d2h,005h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0d3h,005h,0e6h,005h	; 3D5A
	defb 000h,000h,000h,0ffh,0ffh,0dfh,001h,0e7h,005h,0ffh,005h,000h,000h,000h,0ffh,0ffh	; 3D6A
	defb 0dfh,001h,000h,006h,099h,006h,000h,000h,000h,0ffh,0ffh,0dfh,001h,09ah,006h,0b3h	; 3D7A
	defb 006h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0b4h,006h,0cbh,006h,000h,000h,000h,0ffh	; 3D8A
	defb 0ffh,0dfh,001h,0cch,006h,0e3h,006h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0e4h,006h	; 3D9A
	defb 0fbh,006h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0fch,006h,013h,007h,000h,000h,000h	; 3DAA
	defb 0ffh,0ffh,0dfh,001h,014h,007h,02bh,007h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0ach	; 3DBA
	defb 006h,043h,007h,000h,000h,000h,0ffh,0ffh,0dfh,001h,044h,007h,05ah,007h,000h,000h	; 3DCA
	defb 000h,0ffh,0ffh,0dfh,001h,05bh,007h,071h,007h,000h,000h,000h,0ffh,0ffh,0dfh,001h	; 3DDA
	defb 072h,007h,088h,007h,000h,000h,000h,0ffh,0ffh,0dfh,001h,089h,007h,09fh,007h,000h	; 3DEA
	defb 000h,000h,0ffh,0ffh,0dfh,001h,0a0h,007h,0b6h,007h,000h,000h,000h,0ffh,0ffh,0dfh	; 3DFA
	defb 001h,0b7h,007h,0cdh,007h,000h,000h,000h,0ffh,0ffh,0dfh,001h,0ceh,007h,0e2h,007h	; 3E0A
	defb 000h,000h,000h,0ffh,0ffh,0dfh,001h,0e3h,007h,0f3h,007h,000h,000h,000h,0ffh,0ffh	; 3E1A
	defb 0dfh,001h,0f4h,007h,0ffh,007h,000h,000h,000h,0ffh,0ffh,0dfh,001h,000h,008h,019h	; 3E2A
	defb 008h,000h,000h,000h,0ffh,0ffh,0dfh,001h,01ah,008h,02fh,008h,000h,000h,000h,0ffh	; 3E3A
	defb 0ffh,0dfh,001h,030h,008h,045h,008h,000h,000h,000h,0ffh,0ffh,0dfh,001h,046h,008h	; 3E4A
	defb 059h,008h,000h,000h,000h,0ffh,0ffh,0dfh,001h,05ah,008h,06dh,008h,000h,000h,000h	; 3E5A
	defb 0ffh,0ffh,0dfh,001h,06eh,008h,07eh,008h,000h,000h,000h,0ffh,0ffh,0dfh,001h,07fh	; 3E6A
	defb 008h,08ch,008h,000h,000h,000h,0ffh,0ffh,0dfh,011h,016h,018h,02dh,018h,000h,000h	; 3E7A
	defb 000h,0ffh,0ffh,0d9h,011h,02eh,018h,04eh,018h,000h,000h,000h,0ffh,0ffh,09eh,011h	; 3E8A
	defb 02eh,018h,04eh,018h,000h,000h,000h,0ffh,0ffh,0d9h,011h,02eh,018h,04eh,018h,000h	; 3E9A
	defb 000h,000h,0ffh,0ffh,05eh,004h,0a8h,00ah,0e9h,00ah,000h,000h,000h,0ffh,0ffh,05ch	; 3EAA
	defb 005h,03ah,00ah,07dh,00ah,000h,000h,000h,0ffh,0ffh,09ch,006h,03ah,00ah,07dh,00ah	; 3EBA
	defb 000h,000h,000h,0ffh,0ffh,05ch,008h,0a8h,01dh,0ffh,01dh,000h,000h,000h,0ffh,0ffh	; 3ECA
	defb 0ddh,005h,08dh,008h,0a7h,008h,000h,000h,000h,0ffh,0ffh,0ddh,001h,05dh,020h,0a1h	; 3EDA
	defb 020h,000h,000h,000h,0ffh,0ffh,0d8h,001h,0a2h,020h,0fbh,020h,000h,000h,000h,0ffh	; 3EEA
	defb 0ffh,0dbh,005h,000h,01eh,08fh,01eh,000h,000h,000h,0ffh,0ffh,09eh,005h,000h,01eh	; 3EFA
	defb 08fh,01eh,000h,000h,000h,0ffh,0ffh,0deh,005h,000h,01eh,08fh,01eh,000h,000h,000h	; 3F0A
	defb 0ffh,0ffh,05eh,001h,000h,012h,069h,012h,000h,000h,000h,0ffh,0ffh,0dfh,00ah,01bh	; 3F1A
	defb 01bh,02dh,01bh,000h,000h,000h,0ffh,0ffh,09bh,00ah,01bh,01bh,02dh,01bh,000h,000h	; 3F2A
	defb 000h,0ffh,0ffh,0dbh,00ah,01bh,01bh,02dh,01bh,000h,000h,000h,0ffh,0ffh,05bh,005h	; 3F3A
	defb 0a8h,008h,0cah,008h,000h,000h,000h,0ffh,0ffh,09eh,005h,0a8h,008h,0cah,008h,000h	; 3F4A
	defb 000h,000h,0ffh,0ffh,0deh,005h,0a8h,008h,0cah,008h,000h,000h,000h,0ffh,0ffh,05eh	; 3F5A
	defb 001h,092h,00eh,0b7h,00eh,000h,000h,000h,0ffh,0ffh,0ddh,005h,0fch,020h,051h,021h	; 3F6A
	defb 000h,000h,000h,0ffh,0ffh,09fh,005h,0fch,020h,051h,021h,000h,000h,000h,0ffh,0ffh	; 3F7A
	defb 0dbh,005h,0fch,020h,051h,021h,000h,000h,000h,0ffh,0ffh,05fh,00ah,0b4h,00ch,0cdh	; 3F8A
	defb 00ch,000h,000h,000h,0ffh,0ffh,09dh,00ah,0b4h,00ch,0cdh,00ch,000h,000h,000h,0ffh	; 3F9A
	defb 0ffh,0dah,00ah,0b4h,00ch,0cdh,00ch,000h,000h,000h,0ffh,0ffh,05dh,005h,0cbh,008h	; 3FAA
	defb 0edh,008h,000h,000h,000h,0ffh,0ffh,09fh,005h,0cbh,008h,0edh,008h,000h,000h,000h	; 3FBA
	defb 0ffh,0ffh,0ddh,005h,0cbh,008h,0edh,008h,000h,000h,000h,0ffh,0ffh,05fh,005h,000h	; 3FCA
	defb 022h,043h,022h,000h,000h,000h,0ffh,0ffh,0ddh,005h,000h,00ah,018h,00ah,000h,000h	; 3FDA
	defb 000h,0ffh,0ffh,0dah,004h,019h,00ah,039h,00ah,000h,000h,000h,0ffh,0ffh,0dch,005h	; 3FEA
	defb 03ah,00ah,07dh,00ah,000h,000h,000h,0ffh,0ffh,0dch,00ah,0a0h,01fh,0b0h,01fh,000h	; 3FFA
	defb 000h,000h,0ffh,0ffh,09fh,00ah,0a0h,01fh,0b0h,01fh,000h,000h,000h,0ffh,0ffh,0dch	; 400A
	defb 00ah,0a0h,01fh,0b0h,01fh,000h,000h,000h,0ffh,0ffh,05fh,001h,07eh,00ah,0a7h,00ah	; 401A
	defb 000h,000h,000h,0ffh,0ffh,09ah,002h,07eh,00ah,0a7h,00ah,000h,000h,000h,0ffh,0ffh	; 402A
	defb 05ah,001h,0a8h,00ah,0e9h,00ah,000h,000h,000h,0ffh,0ffh,09ch,002h,0a8h,00ah,0e9h	; 403A
	defb 00ah,000h,000h,000h,0ffh,0ffh,05ch,005h,0eah,00ah,00ah,00bh,000h,000h,000h,0ffh	; 404A
	defb 0ffh,0dah,001h,0a8h,00ah,0e9h,00ah,000h,000h,000h,0ffh,0ffh,09ch,002h,0a8h,00ah	; 405A
	defb 0e9h,00ah,000h,000h,000h,0ffh,0ffh,05ch,005h,00bh,00bh,037h,00bh,000h,000h,000h	; 406A
	defb 0ffh,0ffh,0d8h,00ah,038h,00bh,046h,00bh,000h,000h,000h,0ffh,0ffh,09dh,00ah,038h	; 407A
	defb 00bh,046h,00bh,000h,000h,000h,0ffh,0ffh,0d9h,00ah,038h,00bh,046h,00bh,000h,000h	; 408A
	defb 000h,0ffh,0ffh,05dh,00ah,047h,00bh,06ah,00bh,000h,000h,000h,0ffh,0ffh,0d5h,00ah	; 409A
	defb 06bh,00bh,08dh,00bh,000h,000h,000h,0ffh,0ffh,09ah,00bh,06bh,00bh,08dh,00bh,000h	; 40AA
	defb 000h,000h,0ffh,0ffh,05ah,005h,0d0h,01fh,0ffh,01fh,000h,000h,000h,0ffh,0ffh,09fh	; 40BA
	defb 006h,0d0h,01fh,0ffh,01fh,000h,000h,000h,0ffh,0ffh,05fh,008h,0b1h,01fh,0cfh,01fh	; 40CA
	defb 000h,000h,000h,0ffh,0ffh,09dh,008h,0b1h,01fh,0cfh,01fh,000h,000h,000h,0ffh,0ffh	; 40DA
	defb 0ddh,008h,0b1h,01fh,0cfh,01fh,000h,000h,000h,0ffh,0ffh,05dh,00ah,08eh,00bh,0ach	; 40EA
	defb 00bh,000h,000h,000h,0ffh,0ffh,09eh,00ah,08eh,00bh,0ach,00bh,000h,000h,000h,0ffh	; 40FA
	defb 0ffh,0dch,00ah,08eh,00bh,0ach,00bh,000h,000h,000h,0ffh,0ffh,05eh,00ah,0adh,00bh	; 410A
	defb 0b6h,00bh,000h,000h,000h,0ffh,0ffh,09fh,00ah,0adh,00bh,0b6h,00bh,000h,000h,000h	; 411A
	defb 0ffh,0ffh,0dbh,00ah,0adh,00bh,0b6h,00bh,000h,000h,000h,0ffh,0ffh,05fh,00ah,0b7h	; 412A
	defb 00bh,0c3h,00bh,000h,000h,000h,0ffh,0ffh,09fh,00ah,0b7h,00bh,0c3h,00bh,000h,000h	; 413A
	defb 000h,0ffh,0ffh,0dch,00ah,0b7h,00bh,0c3h,00bh,000h,000h,000h,0ffh,0ffh,05fh,00ah	; 414A
	defb 0c4h,00bh,0d1h,00bh,000h,000h,000h,0ffh,0ffh,09fh,008h,0d7h,017h,0ffh,017h,000h	; 415A
	defb 000h,000h,0ffh,0ffh,0d9h,008h,0d7h,017h,0ffh,017h,000h,000h,000h,0ffh,0ffh,05eh	; 416A
	defb 011h,016h,018h,02dh,018h	; 417A
dat_417F:
	defb 000h,000h,000h,0ffh,0ffh,09eh,008h,0d2h,00bh,0e3h,00bh,000h,000h,000h,0ffh,0ffh	; 417F
	defb 09dh,008h,0d2h,00bh,0e3h,00bh,000h,000h,000h,0ffh,0ffh,0dbh,008h,0d2h,00bh,0e3h	; 418F
	defb 00bh,000h,000h,000h,0ffh,0ffh,05dh,008h,000h,00ch,00fh,00ch,000h,000h,000h,0ffh	; 419F
	defb 0ffh,09eh,008h,000h,00ch,00fh,00ch,000h,000h,000h,0ffh,0ffh,0dah,008h,000h,00ch	; 41AF
	defb 00fh,00ch,000h,000h,000h,0ffh,0ffh,05eh,003h,098h,01bh,0ffh,01bh,000h,000h,000h	; 41BF
	defb 0ffh,0ffh,09ch,002h,098h,01bh,0ffh,01bh,000h,000h,000h,0ffh,0ffh,0d9h,004h,098h	; 41CF
	defb 01bh,0ffh,01bh,000h,000h,000h,0ffh,0ffh,05ch,008h,010h,00ch,036h,00ch,000h,000h	; 41DF
	defb 000h,0ffh,0ffh,09dh,008h,010h,00ch,036h,00ch,000h,000h,000h,0ffh,0ffh,0d9h,008h	; 41EF
	defb 010h,00ch,036h,00ch,000h,000h,000h,0ffh,0ffh,05dh,008h,037h,00ch,063h,00ch,000h	; 41FF
	defb 000h,000h,0ffh,0ffh,09ch,008h,037h,00ch,063h,00ch,000h,000h,000h,0ffh,0ffh,0d8h	; 420F
	defb 008h,037h,00ch,063h,00ch,000h,000h,000h,0ffh,0ffh,05ch,00ah,0c4h,00bh,0d1h,00bh	; 421F
	defb 000h,000h,000h,0ffh,0ffh,0dch,00ah,0c4h,00bh,0d1h,00bh,000h,000h,000h,0ffh,0ffh	; 422F
	defb 05fh,005h,0eeh,008h,011h,009h,000h,000h,000h,0ffh,0ffh,0ddh,00ah,0fbh,01ch,01ah	; 423F
	defb 01dh,000h,000h,000h,0ffh,0ffh,0ddh,010h,064h,00ch,087h,00ch,000h,000h,000h,0ffh	; 424F
	defb 0ffh,09bh,011h,064h,00ch,087h,00ch,000h,000h,000h,0ffh,0ffh,05bh,004h,019h,00ah	; 425F
	defb 039h,00ah,000h,000h,000h,0ffh,0ffh,09bh,005h,019h,00ah,039h,00ah,000h,000h,000h	; 426F
	defb 0ffh,0ffh,05bh,00ah,088h,00ch,094h,00ch,000h,000h,000h,0ffh,0ffh,09fh,00ah,088h	; 427F
	defb 00ch,094h,00ch,000h,000h,000h,0ffh,0ffh,0dch,00ah,088h,00ch,094h,00ch,000h,000h	; 428F
	defb 000h,0ffh,0ffh,05fh,00ah,0e4h,00bh,0ebh,00bh,000h,000h,000h,0ffh,0ffh,099h,00ah	; 429F
	defb 0e4h,00bh,0ebh,00bh,000h,000h,000h,0ffh,0ffh,0d5h,00ah,0e4h,00bh,0ebh,00bh,000h	; 42AF
	defb 000h,000h,0ffh,0ffh,059h,005h,0c4h,023h,0e2h,023h,000h,000h,000h,0ffh,0ffh,09eh	; 42BF
	defb 005h,0c4h,023h,0e2h,023h,000h,000h,000h,0ffh,0ffh,0dbh,00ah,095h,00ch,0a6h,00ch	; 42CF
	defb 000h,000h,000h,0ffh,0ffh,09dh,00ah,095h,00ch,0a6h,00ch,000h,000h,000h,0ffh,0ffh	; 42DF
	defb 0dah,00ah,095h,00ch,0a6h,00ch,000h,000h,000h,0ffh,0ffh,05dh,009h,0a7h,00ch,0b3h	; 42EF
	defb 00ch,000h,000h,000h,0ffh,0ffh,09ch,009h,0a7h,00ch,0b3h,00ch,000h,000h,000h,0ffh	; 42FF
	defb 0ffh,0d8h,009h,0a7h,00ch,0b3h,00ch,000h,000h,000h,0ffh,0ffh,05ch,009h,0e3h,023h	; 430F
	defb 0ffh,023h,000h,000h,000h,0ffh,0ffh,09dh,009h,0e3h,023h,0ffh,023h,000h,000h,000h	; 431F
	defb 0ffh,0ffh,0d9h,009h,0e3h,023h,0ffh,023h,000h,000h,000h,0ffh,0ffh,05dh,009h,012h	; 432F
	defb 009h,02ch,009h,000h,000h,000h,0ffh,0ffh,09fh,009h,012h,009h,02ch,009h,000h,000h	; 433F
	defb 000h,0ffh,0ffh,0ddh,009h,012h,009h,02ch,009h,000h,000h,000h,0ffh,0ffh,05fh,00ah	; 434F
	defb 02eh,00eh,06dh,00eh,000h,000h,000h,0ffh,0ffh,0dfh,00ah,0b4h,00ch,0cdh,00ch,000h	; 435F
	defb 000h,000h,0ffh,0ffh,09dh,00ah,0b4h,00ch,0cdh,00ch,000h,000h,000h,0ffh,0ffh,0dah	; 436F
	defb 00ah,0b4h,00ch,0cdh,00ch,000h,000h,000h,0ffh,0ffh,05dh,00bh,0b4h,00ch,0cdh,00ch	; 437F
	defb 000h,000h,000h,0ffh,0ffh,09dh,00bh,0b4h,00ch,0cdh,00ch,000h,000h,000h,0ffh,0ffh	; 438F
	defb 0dah,00bh,0b4h,00ch,0cdh,00ch,000h,000h,000h,0ffh,0ffh,05dh,00ah,0ceh,00ch,0e5h	; 439F
	defb 00ch,000h,000h,000h,0ffh,0ffh,09ch,00ah,0ceh,00ch,0e5h,00ch,000h,000h,000h,0ffh	; 43AF
	defb 0ffh,0dah,00ah,0ceh,00ch,0e5h,00ch,000h,000h,000h,0ffh,0ffh,05ch,001h,06ah,012h	; 43BF
	defb 0f6h,012h,000h,000h,000h,0ffh,0ffh,0dfh,003h,000h,01ah,08ch,01ah,000h,000h,000h	; 43CF
	defb 0ffh,0ffh,09fh,004h,000h,01ah,08ch,01ah,000h,000h,000h,0ffh,0ffh,05fh,00ah,0e6h	; 43DF
	defb 00ch,0fdh,00ch,000h,000h,000h,0ffh,0ffh,0d6h,003h,0a8h,00ah,0e9h,00ah,000h,000h	; 43EF
	defb 000h,0ffh,0ffh,09ch,004h,0a8h,00ah,0e9h,00ah,000h,000h,000h,0ffh,0ffh,05ch,001h	; 43FF
	defb 0feh,00ch,054h,00dh,000h,000h,000h,0ffh,0ffh,09fh,002h,0feh,00ch,054h,00dh,000h	; 440F
	defb 000h,000h,0ffh,0ffh,05fh,004h,055h,00dh,092h,00dh,000h,000h,000h,0ffh,0ffh,09fh	; 441F
	defb 005h,055h,00dh,092h,00dh,000h,000h,000h,0ffh,0ffh,05fh,00ah,093h,00dh,0a7h,00dh	; 442F
	defb 000h,000h,000h,0ffh,0ffh,09dh,00ah,093h,00dh,0a7h,00dh,000h,000h,000h,0ffh,0ffh	; 443F
	defb 0d9h,00ah,093h,00dh,0a7h,00dh,000h,000h,000h,0ffh,0ffh,05dh,005h,000h,014h,051h	; 444F
	defb 014h,000h,000h,000h,0ffh,0ffh,0dfh,005h,052h,014h,099h,014h,000h,000h,000h,0ffh	; 445F
	defb 0ffh,0dfh,005h,09ah,014h,053h,015h,000h,000h,000h,0ffh,0ffh,0dfh,005h,054h,015h	; 446F
	defb 08ah,015h,000h,000h,000h,0ffh,0ffh,0dfh,005h,000h,016h,0c3h,016h,000h,000h,000h	; 447F
	defb 0ffh,0ffh,0dfh,005h,0a8h,00dh,0d0h,00dh,000h,000h,000h,0ffh,0ffh,09dh,005h,0a8h	; 448F
	defb 00dh,0d0h,00dh,000h,000h,000h,0ffh,0ffh,0d9h,005h,0a8h,00dh,0d0h,00dh,000h,000h	; 449F
	defb 000h,0ffh,0ffh,05dh,005h,0c4h,023h,0e2h,023h,000h,000h,000h,0ffh,0ffh,05eh,005h	; 44AF
	defb 0c4h,016h,01ah,017h,000h,000h,000h,0ffh,0ffh,0dfh,005h,0f7h,012h,039h,013h,000h	; 44BF
	defb 000h,000h,0ffh,0ffh,0dfh,001h,0fch,020h,051h,021h,000h,000h,000h,0ffh,0ffh,0dfh	; 44CF
	defb 001h,09ch,023h,0c3h,023h,000h,000h,000h,0ffh,0ffh,0d6h,008h,0a8h,00ah,0e9h,00ah	; 44DF
	defb 000h,000h,000h,0ffh,0ffh,0dch,008h,0d7h,017h,0ffh,017h,000h,000h,000h,0ffh,0ffh	; 44EF
	defb 09eh,00ah,000h,010h,030h,010h,000h,000h,000h,0ffh,0ffh,0ddh,003h,031h,010h,08fh	; 44FF
	defb 010h,000h,000h,000h,0ffh,0ffh,0ddh,00ah,090h,010h,0e1h,010h,000h,000h,000h,0ffh	; 450F
	defb 0ffh,0ddh,00ah,0e2h,010h,039h,011h,000h,000h,000h,0ffh,0ffh,0ddh,005h,03ah,013h	; 451F
	defb 0afh,013h,000h,000h,000h,0ffh,0ffh,0deh,00ah,03ah,011h,05fh,011h,000h,000h,000h	; 452F
	defb 0ffh,0ffh,0ddh,00ah,0b0h,013h,0dfh,013h,000h,000h,000h,0ffh,0ffh,0deh,00ah,060h	; 453F
	defb 011h,0a7h,011h,000h,000h,000h,0ffh,0ffh,0ddh,00ah,0a8h,011h,0ffh,011h,000h,000h	; 454F
	defb 000h,0ffh,0ffh,0ddh,00ah,000h,00eh,01bh,00eh,000h,000h,000h,0ffh,0ffh,09ah,00ah	; 455F
	defb 000h,00eh,01bh,00eh,000h,000h,000h,0ffh,0ffh,0d6h,00ah,000h,00eh,01bh,00eh,000h	; 456F
	defb 000h,000h,0ffh,0ffh,05ah,00ah,01ch,00eh,02dh,00eh,000h,000h,000h,0ffh,0ffh,0dah	; 457F
	defb 00ah,01ch,00eh,02dh,00eh,000h,000h,000h,0ffh,0ffh,0d6h,00ah,01ch,00eh,02dh,00eh	; 458F
	defb 000h,000h,000h,0ffh,0ffh,0dah,00ah,02dh,009h,047h,009h,000h,000h,000h,0ffh,0ffh	; 459F
	defb 09dh,00ah,02dh,009h,047h,009h,000h,000h,000h,0ffh,0ffh,0d9h,00ah,02dh,009h,047h	; 45AF
	defb 009h,000h,000h,000h,0ffh,0ffh,05dh,009h,0ech,00bh,0ffh,00bh,000h,000h,000h,0ffh	; 45BF
	defb 0ffh,095h,009h,0ech,00bh,0ffh,00bh,000h,000h,000h,0ffh,0ffh,0d2h,009h,0ech,00bh	; 45CF
	defb 0ffh,00bh,000h,000h,000h,0ffh,0ffh,055h,005h,06eh,00eh,091h,00eh,000h,000h,000h	; 45DF
	defb 0ffh,0ffh,09fh,005h,06eh,00eh,091h,00eh,000h,000h,000h,0ffh,0ffh,0dch,005h,06eh	; 45EF
	defb 00eh,091h,00eh,000h,000h,000h,0ffh,0ffh,05fh,001h,092h,00eh,0b7h,00eh,000h,000h	; 45FF
	defb 000h,0ffh,0ffh,0ddh,002h,0feh,00ch,054h,00dh,000h,000h,000h,0ffh,0ffh,09fh,003h	; 460F
	defb 0feh,00ch,054h,00dh,000h,000h,000h,0ffh,0ffh,0dch,004h,0feh,00ch,054h,00dh,000h	; 461F
	defb 000h,000h,0ffh,0ffh,05fh,005h,086h,022h,0beh,022h,000h,000h,000h,0ffh,0ffh,0dfh	; 462F
	defb 005h,065h,023h,09bh,023h,000h,000h,000h,0ffh,0ffh,0dfh	; 463F
; EffectBank1A [C] 240 records, same format
EffectBank1A:
	defb 001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh	; 464A
	defb 000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh	; 465A
	defb 0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh	; 466A
	defb 0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh	; 467A
	defb 0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h	; 468A
	defb 0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h	; 469A
	defb 0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h	; 46AA
	defb 000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h	; 46BA
	defb 000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h	; 46CA
	defb 000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h	; 46DA
	defb 000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h	; 46EA
	defb 001h,000h,000h,0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,011h,08bh,015h,092h,015h	; 46FA
	defb 000h,000h,000h,0ffh,0ffh,09eh,011h,08bh,015h,092h,015h,000h,000h,000h,0ffh,0ffh	; 470A
	defb 0d9h,011h,08bh,015h,092h,015h,000h,000h,000h,0ffh,0ffh,05eh,011h,093h,015h,09eh	; 471A
	defb 015h,000h,000h,000h,0ffh,0ffh,09eh,011h,093h,015h,09eh,015h,000h,000h,000h,0ffh	; 472A
	defb 0ffh,0d9h,011h,093h,015h,09eh,015h,000h,000h,000h,0ffh,0ffh,05eh,011h,09fh,015h	; 473A
	defb 0a6h,015h,000h,000h,000h,0ffh,0ffh,09eh,011h,09fh,015h,0a6h,015h,000h,000h,000h	; 474A
	defb 0ffh,0ffh,0d9h,011h,09fh,015h,0a6h,015h,000h,000h,000h,0ffh,0ffh,05eh,011h,01bh	; 475A
	defb 017h,04ch,017h,000h,000h,000h,0ffh,0ffh,09fh,011h,01bh,017h,04ch,017h,000h,000h	; 476A
	defb 000h,0ffh,0ffh,0dah,011h,01bh,017h,04ch,017h,000h,000h,000h,0ffh,0ffh,05fh,011h	; 477A
	defb 0a7h,015h,0e7h,015h,000h,000h,000h,0ffh,0ffh,09eh,011h,0a7h,015h,0e7h,015h,000h	; 478A
	defb 000h,000h,0ffh,0ffh,0d9h,011h,0a7h,015h,0e7h,015h,000h,000h,000h,0ffh,0ffh,05eh	; 479A
	defb 011h,04dh,017h,056h,017h,000h,000h,000h,0ffh,0ffh,09eh,011h,04dh,017h,056h,017h	; 47AA
	defb 000h,000h,000h,0ffh,0ffh,0d9h,011h,04dh,017h,056h,017h,000h,000h,000h,0ffh,0ffh	; 47BA
	defb 05eh,011h,0e8h,015h,0ffh,015h,000h,000h,000h,0ffh,0ffh,09fh,011h,0e8h,015h,0ffh	; 47CA
	defb 015h,000h,000h,000h,0ffh,0ffh,0dah,011h,0e8h,015h,0ffh,015h,000h,000h,000h,0ffh	; 47DA
	defb 0ffh,05fh,011h,057h,017h,091h,017h,000h,000h,000h,0ffh,0ffh,09fh,011h,057h,017h	; 47EA
	defb 091h,017h,000h,000h,000h,0ffh,0ffh,0dah,011h,057h,017h,091h,017h,000h,000h,000h	; 47FA
	defb 0ffh,0ffh,05fh,011h,092h,017h,0a4h,017h,000h,000h,000h,0ffh,0ffh,09fh,011h,092h	; 480A
	defb 017h,0a4h,017h,000h,000h,000h,0ffh,0ffh,0dah,011h,092h,017h,0a4h,017h,000h,000h	; 481A
	defb 000h,0ffh,0ffh,05fh,011h,000h,018h,015h,018h,000h,000h,000h,0ffh,0ffh,09fh,011h	; 482A
	defb 000h,018h,015h,018h,000h,000h,000h,0ffh,0ffh,0dah,011h,000h,018h,015h,018h,000h	; 483A
	defb 000h,000h,0ffh,0ffh,05fh,008h,0a5h,017h,0d6h,017h,000h,000h,000h,0ffh,0ffh,09fh	; 484A
	defb 008h,0a5h,017h,0d6h,017h,000h,000h,000h,0ffh,0ffh,0dah,008h,0a5h,017h,0d6h,017h	; 485A
	defb 000h,000h,000h,0ffh,0ffh,05fh,008h,0d7h,017h,0ffh,017h,000h,000h,000h,0ffh,0ffh	; 486A
	defb 09eh,008h,0d7h,017h,0ffh,017h,000h,000h,000h,0ffh,0ffh,0d9h,008h,0d7h,017h,0ffh	; 487A
	defb 017h,000h,000h,000h,0ffh,0ffh,05eh,011h,016h,018h,02dh,018h,000h,000h,000h,0ffh	; 488A
	defb 0ffh,09eh,011h,016h,018h,02dh,018h,000h,000h,000h,0ffh,0ffh,0d9h,011h,016h,018h	; 489A
	defb 02dh,018h,000h,000h,000h,0ffh,0ffh,05eh,011h,02eh,018h,04eh,018h,000h,000h,000h	; 48AA
	defb 0ffh,0ffh,09eh,011h,02eh,018h,04eh,018h,000h,000h,000h,0ffh,0ffh,0d9h,011h,02eh	; 48BA
	defb 018h,04eh,018h,000h,000h,000h,0ffh,0ffh,05eh,011h,04fh,018h,062h,018h,000h,000h	; 48CA
	defb 000h,0ffh,0ffh,09eh,011h,04fh,018h,062h,018h,000h,000h,000h,0ffh,0ffh,0d9h,011h	; 48DA
	defb 04fh,018h,062h,018h,000h,000h,000h,0ffh,0ffh,05eh,011h,063h,018h,083h,018h,000h	; 48EA
	defb 000h,000h,0ffh,0ffh,09eh,011h,063h,018h,083h,018h,000h,000h,000h,0ffh,0ffh,0d9h	; 48FA
	defb 011h,063h,018h,083h,018h,000h,000h,000h,0ffh,0ffh,05eh,011h,084h,018h,098h,018h	; 490A
	defb 000h,000h,000h,0ffh,0ffh,09eh,011h,084h,018h,098h,018h,000h,000h,000h,0ffh,0ffh	; 491A
	defb 0d9h,011h,084h,018h,098h,018h,000h,000h,000h,0ffh,0ffh,05eh,008h,099h,018h,0d0h	; 492A
	defb 018h,000h,000h,000h,0ffh,0ffh,09fh,008h,099h,018h,0d0h,018h,000h,000h,000h,0ffh	; 493A
	defb 0ffh,0dah,008h,099h,018h,0d0h,018h,000h,000h,000h,0ffh,0ffh,05fh,008h,0d1h,018h	; 494A
	defb 00ah,019h,000h,000h,000h,0ffh,0ffh,09fh,008h,0d1h,018h,00ah,019h,000h,000h,000h	; 495A
	defb 0ffh,0ffh,0dah,008h,0d1h,018h,00ah,019h,000h,000h,000h,0ffh,0ffh,05fh,011h,00bh	; 496A
	defb 019h,022h,019h,000h,000h,000h,0ffh,0ffh,09fh,011h,00bh,019h,022h,019h,000h,000h	; 497A
	defb 000h,0ffh,0ffh,0dah,011h,00bh,019h,022h,019h,000h,000h,000h,0ffh,0ffh,05fh,011h	; 498A
	defb 0e0h,013h,0ffh,013h,000h,000h,000h,0ffh,0ffh,09fh,011h,0e0h,013h,0ffh,013h,000h	; 499A
	defb 000h,000h,0ffh,0ffh,0dah,011h,0e0h,013h,0ffh,013h,000h,000h,000h,0ffh,0ffh,05fh	; 49AA
	defb 011h,023h,019h,042h,019h,000h,000h,000h,0ffh,0ffh,09fh,011h,023h,019h,042h,019h	; 49BA
	defb 000h,000h,000h,0ffh,0ffh,0dah,011h,023h,019h,042h,019h,000h,000h,000h,0ffh,0ffh	; 49CA
	defb 05fh,011h,043h,019h,059h,019h,000h,000h,000h,0ffh,0ffh,09eh,011h,043h,019h,059h	; 49DA
	defb 019h,000h,000h,000h,0ffh,0ffh,0d9h,011h,043h,019h,059h,019h,000h,000h,000h,0ffh	; 49EA
	defb 0ffh,05eh,011h,05ah,019h,083h,019h,000h,000h,000h,0ffh,0ffh,09fh,011h,05ah,019h	; 49FA
	defb 083h,019h,000h,000h,000h,0ffh,0ffh,0dah,011h,05ah,019h,083h,019h,000h,000h,000h	; 4A0A
	defb 0ffh,0ffh,05fh,011h,084h,019h,098h,019h,000h,000h,000h,0ffh,0ffh,09eh,011h,084h	; 4A1A
	defb 019h,098h,019h,000h,000h,000h,0ffh,0ffh,0d9h,011h,084h,019h,098h,019h,000h,000h	; 4A2A
	defb 000h,0ffh,0ffh,05eh,008h,099h,019h,0bfh,019h,000h,000h,000h,0ffh,0ffh,09eh,008h	; 4A3A
	defb 099h,019h,0bfh,019h,000h,000h,000h,0ffh,0ffh,0d9h,008h,099h,019h,0bfh,019h,000h	; 4A4A
	defb 000h,000h,0ffh,0ffh,05eh,011h,08dh,01ah,0a2h,01ah,000h,000h,000h,0ffh,0ffh,09eh	; 4A5A
	defb 011h,08dh,01ah,0a2h,01ah,000h,000h,000h,0ffh,0ffh,0d9h,011h,08dh,01ah,0a2h,01ah	; 4A6A
	defb 000h,000h,000h,0ffh,0ffh,05eh,011h,0e6h,021h,0ffh,021h,000h,000h,000h,0ffh,0ffh	; 4A7A
	defb 09fh,011h,0e6h,021h,0ffh,021h,000h,000h,000h,0ffh,0ffh,0dah,011h,0e6h,021h,0ffh	; 4A8A
	defb 021h,000h,000h,000h,0ffh,0ffh,05fh,008h,048h,009h,07eh,009h,000h,000h,000h,0ffh	; 4A9A
	defb 0ffh,09fh,008h,048h,009h,07eh,009h,000h,000h,000h,0ffh,0ffh,0dah,008h,048h,009h	; 4AAA
	defb 07eh,009h,000h,000h,000h,0ffh,0ffh,05fh,011h,0a3h,01ah,0bah,01ah,000h,000h,000h	; 4ABA
	defb 0ffh,0ffh,09eh,011h,0a3h,01ah,0bah,01ah,000h,000h,000h,0ffh,0ffh,0d9h,011h,0a3h	; 4ACA
	defb 01ah,0bah,01ah,000h,000h,000h,0ffh,0ffh,05eh,011h,0c0h,019h,0dah,019h,000h,000h	; 4ADA
	defb 000h,0ffh,0ffh,09eh,011h,0c0h,019h,0dah,019h,000h,000h,000h,0ffh,0ffh,0d9h,011h	; 4AEA
	defb 0c0h,019h,0dah,019h,000h,000h,000h,0ffh,0ffh,05eh,011h,0dbh,019h,0fah,019h,000h	; 4AFA
	defb 000h,000h,0ffh,0ffh,09eh,011h,0dbh,019h,0fah,019h,000h,000h,000h,0ffh,0ffh,0d9h	; 4B0A
	defb 011h,0dbh,019h,0fah,019h,000h,000h,000h,0ffh,0ffh,05eh,008h,0bbh,01ah,0cch,01ah	; 4B1A
	defb 000h,000h,000h,0ffh,0ffh,09eh,008h,0bbh,01ah,0cch,01ah,000h,000h,000h,0ffh,0ffh	; 4B2A
	defb 0d9h,008h,0bbh,01ah,0cch,01ah,000h,000h,000h,0ffh,0ffh,05eh,00ah,09eh,021h,0e5h	; 4B3A
	defb 021h,000h,000h,000h,0ffh,0ffh,09eh,00ah,09eh,021h,0e5h,021h,000h,000h,000h,0ffh	; 4B4A
	defb 0ffh,0d9h,00ah,09eh,021h,0e5h,021h,000h,000h,000h,0ffh,0ffh,05eh,008h,0b8h,00eh	; 4B5A
	defb 0cdh,00eh,000h,000h,000h,0ffh,0ffh,09dh,008h,0b8h,00eh,0cdh,00eh,000h,000h,000h	; 4B6A
	defb 0ffh,0ffh,0d9h,008h,0b8h,00eh,0cdh,00eh,000h,000h,000h,0ffh,0ffh,05dh,008h,0d1h	; 4B7A
	defb 00dh,0efh,00dh,000h,000h,000h,0ffh,0ffh,0deh,008h,0ceh,00eh,0d6h,00eh,000h,000h	; 4B8A
	defb 000h,0ffh,0ffh,09ah,008h,0ceh,00eh,0d6h,00eh,000h,000h,000h,0ffh,0ffh,0d6h,008h	; 4B9A
	defb 0ceh,00eh,0d6h,00eh,000h,000h,000h,0ffh,0ffh,05ah,005h,02eh,023h,064h,023h,000h	; 4BAA
	defb 000h,000h,0ffh,0ffh,0ddh,005h,090h,01eh,01eh,01fh,000h,000h,000h,0ffh,0ffh,0dfh	; 4BBA
	defb 00ah,0d7h,00eh,00dh,00fh,000h,000h,000h,0ffh,0ffh,09ah,00ah,0d7h,00eh,00dh,00fh	; 4BCA
	defb 000h,000h,000h,0ffh,0ffh,0d6h,00ah,0d7h,00eh,00dh,00fh,000h,000h,000h,0ffh,0ffh	; 4BDA
	defb 05ah,00ch,00eh,00fh,046h,00fh,000h,000h,000h,0ffh,0ffh,09ah,00ch,00eh,00fh,046h	; 4BEA
	defb 00fh,000h,000h,000h,0ffh,0ffh,0d6h,00ch,00eh,00fh,046h,00fh,000h,000h,000h,0ffh	; 4BFA
	defb 0ffh,05ah,00ah,07fh,009h,09eh,009h,000h,000h,000h,0ffh,0ffh,09dh,00ah,07fh,009h	; 4C0A
	defb 09eh,009h,000h,000h,000h,0ffh,0ffh,0d9h,00ah,07fh,009h,09eh,009h,000h,000h,000h	; 4C1A
	defb 0ffh,0ffh,05dh,009h,047h,00fh,08dh,00fh,000h,000h,000h,0ffh,0ffh,09dh,009h,047h	; 4C2A
	defb 00fh,08dh,00fh,000h,000h,000h,0ffh,0ffh,0d9h,009h,047h,00fh,08dh,00fh,000h,000h	; 4C3A
	defb 000h,0ffh,0ffh,05dh,00ah,08eh,00fh,0bfh,00fh,000h,000h,000h,0ffh,0ffh,09fh,00ah	; 4C4A
	defb 08eh,00fh,0bfh,00fh,000h,000h,000h,0ffh,0ffh,0dch,00ah,08eh,00fh,0bfh,00fh,000h	; 4C5A
	defb 000h,000h,0ffh,0ffh,05fh,008h,000h,01ch,01dh,01ch,000h,000h,000h,0ffh,0ffh,09dh	; 4C6A
	defb 008h,000h,01ch,01dh,01ch,000h,000h,000h,0ffh,0ffh,0d9h,008h,000h,01ch,01dh,01ch	; 4C7A
	defb 000h,000h,000h,0ffh,0ffh,05dh,00ah,0c0h,00fh,0d5h,00fh,000h,000h,000h,0ffh,0ffh	; 4C8A
	defb 09dh,00ah,0c0h,00fh,0d5h,00fh,000h,000h,000h,0ffh,0ffh,0d9h,00ah,0c0h,00fh,0d5h	; 4C9A
	defb 00fh,000h,000h,000h,0ffh,0ffh,05dh,008h,01eh,01ch,034h,01ch,000h,000h,000h,0ffh	; 4CAA
	defb 0ffh,0deh,008h,01eh,01ch,034h,01ch,000h,000h,000h,0ffh,0ffh,0deh,008h,01eh,01ch	; 4CBA
	defb 034h,01ch,000h,000h,000h,0ffh,0ffh,0deh,005h,0d6h,00fh,0ffh,00fh,000h,000h,000h	; 4CCA
	defb 0ffh,0ffh,09fh,005h,0d6h,00fh,0ffh,00fh,000h,000h,000h,0ffh,0ffh,05fh,005h,0d6h	; 4CDA
	defb 00fh,0ffh,00fh,000h,000h,000h,0ffh,0ffh,09fh,005h,0d6h,00fh,0ffh,00fh,000h,000h	; 4CEA
	defb 000h,0ffh,0ffh,05fh,00ah,035h,01ch,04bh,01ch,000h,000h,000h,0ffh,0ffh,09fh,00ah	; 4CFA
	defb 035h,01ch,04bh,01ch,000h,000h,000h,0ffh,0ffh,0ddh,00ah,035h,01ch,04bh,01ch,000h	; 4D0A
	defb 000h,000h,0ffh,0ffh,09fh,008h,0f7h,022h,02dh,023h,000h,000h,000h,0ffh,0ffh,09eh	; 4D1A
	defb 008h,0f7h,022h,02dh,023h,000h,000h,000h,0ffh,0ffh,0dch,008h,0f7h,022h,02dh,023h	; 4D2A
	defb 000h,000h,000h,0ffh,0ffh,05eh,00ah,0a0h,01fh,0b0h,01fh,000h,000h,000h,0ffh,0ffh	; 4D3A
	defb 09fh,00ah,0a0h,01fh,0b0h,01fh,000h,000h,000h,0ffh,0ffh,0dch,00ah,0a0h,01fh,0b0h	; 4D4A
	defb 01fh,000h,000h,000h,0ffh,0ffh,05fh,005h,01fh,01fh,09fh,01fh,000h,000h,000h,0ffh	; 4D5A
	defb 0ffh,0ddh,001h,04ch,01ch,0abh,01ch,000h,000h,000h,0ffh,0ffh,098h,002h,04ch,01ch	; 4D6A
	defb 0abh,01ch,000h,000h,000h,0ffh,0ffh,058h,005h,0cbh,008h,0edh,008h,000h,000h,000h	; 4D7A
	defb 0ffh,0ffh,09eh,005h,0cbh,008h,0edh,008h,000h,000h,000h,0ffh,0ffh,0dch,005h,0cbh	; 4D8A
	defb 008h,0edh,008h,000h,000h,000h,0ffh,0ffh,05eh,005h,08dh,008h,0a7h,008h,000h,000h	; 4D9A
	defb 000h,0ffh,0ffh,09dh,006h,08dh,008h,0a7h,008h,000h,000h,000h,0ffh,0ffh,05dh,005h	; 4DAA
	defb 0ach,01ch,0c3h,01ch,000h,000h,000h,0ffh,0ffh,09fh,005h,0ach,01ch,0c3h,01ch,000h	; 4DBA
	defb 000h,000h,0ffh,0ffh,0dch,005h,0ach,01ch,0c3h,01ch,000h,000h,000h,0ffh,0ffh,05fh	; 4DCA
	defb 005h,0c4h,01ch,0d4h,01ch,000h,000h,000h,0ffh,0ffh,09fh,005h,0c4h,01ch,0d4h,01ch	; 4DDA
	defb 000h,000h,000h,0ffh,0ffh,0dch,005h,0c4h,01ch,0d4h,01ch,000h,000h,000h,0ffh,0ffh	; 4DEA
	defb 05fh,00ah,0f0h,00dh,0ffh,00dh,000h,000h,000h,0ffh,0ffh,09eh,00ah,0f0h,00dh,0ffh	; 4DFA
	defb 00dh,000h,000h,000h,0ffh,0ffh,0dah,00ah,0f0h,00dh,0ffh,00dh,000h,000h,000h,0ffh	; 4E0A
	defb 0ffh,05eh,004h,0d5h,01ch,0fah,01ch,000h,000h,000h,0ffh,0ffh,0dch,001h,000h,000h	; 4E1A
	defb 0ffh,0ffh,000h,000h,000h,0ffh,0ffh,0d0h,001h,000h,000h,0ffh,0ffh,000h,000h,000h	; 4E2A
	defb 0ffh,0ffh,0d0h,00ah,0fbh,01ch,01ah,01dh,000h,000h,000h,0ffh,0ffh,0d8h,00ah,01bh	; 4E3A
	defb 01dh,044h,01dh,000h,000h,000h,0ffh,0ffh,09dh,00ah,01bh,01dh,044h,01dh,000h,000h	; 4E4A
	defb 000h,0ffh,0ffh,0dah,00ah,01bh,01dh,044h,01dh,000h,000h,000h,0ffh,0ffh,05dh,001h	; 4E5A
	defb 045h,01dh,061h,01dh,000h,000h,000h,0ffh,0ffh,0dah,001h,062h,01dh,088h,01dh,000h	; 4E6A
	defb 000h,000h,0ffh,0ffh,0dah,005h,089h,01dh,0a7h,01dh,000h,000h,000h,0ffh,0ffh,09fh	; 4E7A
	defb 005h,089h,01dh,0a7h,01dh,000h,000h,000h,0ffh,0ffh,0ddh,005h,089h,01dh,0a7h,01dh	; 4E8A
	defb 000h,000h,000h,0ffh,0ffh,05fh,002h,0cdh,01ah,01ah,01bh,000h,000h,000h,0ffh,0ffh	; 4E9A
	defb 09eh,003h,0cdh,01ah,01ah,01bh,000h,000h,000h,0ffh,0ffh,05eh,00ah,01bh,01dh,044h	; 4EAA
	defb 01dh,000h,000h,000h,0ffh,0ffh,0dah,00ah,088h,01bh,097h,01bh,000h,000h,000h,0ffh	; 4EBA
	defb 0ffh,05dh,00ah,02eh,01bh,054h,01bh,000h,000h,000h,0ffh,0ffh,0dah,00ah,055h,01bh	; 4ECA
	defb 087h,01bh,000h,000h,000h,0ffh,0ffh,0d7h,00ah,01bh,01bh,02dh,01bh,000h,000h,000h	; 4EDA
	defb 0ffh,0ffh,0dbh,00ah,02eh,00eh,06dh,00eh,000h,000h,000h,0ffh,0ffh,0d9h,010h,000h	; 4EEA
	defb 020h,05ch,020h,000h,000h,000h,0ffh,0ffh,09eh,010h,000h,020h,05ch,020h,000h,000h	; 4EFA
	defb 000h,0ffh,0ffh,0dbh,010h,000h,020h,05ch,020h,000h,000h,000h,0ffh,0ffh,05eh,005h	; 4F0A
	defb 098h,01bh,0ffh,01bh,000h,000h,000h,0ffh,0ffh,0d9h,00ah,0c7h,009h,0e3h,009h,000h	; 4F1A
	defb 000h,000h,0ffh,0ffh,0d7h,00ah,0e6h,00ch,0fdh,00ch,000h,000h,000h,0ffh,0ffh,09eh	; 4F2A
	defb 00ah,0e6h,00ch,0fdh,00ch,000h,000h,000h,0ffh,0ffh,0dah,00ah,0e6h,00ch,0fdh,00ch	; 4F3A
	defb 000h,000h,000h,0ffh,0ffh,05eh,005h,052h,021h,09dh,021h,000h,000h,000h,0ffh,0ffh	; 4F4A
	defb 0dfh,005h,044h,022h,085h,022h,000h,000h,000h,0ffh,0ffh,0dfh,005h,09fh,009h,0c6h	; 4F5A
	defb 009h,000h,000h,000h,0ffh,0ffh,09eh,005h,09fh,009h,0c6h,009h,000h,000h,000h,0ffh	; 4F6A
	defb 0ffh,0dbh,005h,09fh,009h,0c6h,009h,000h,000h,000h,0ffh,0ffh,05eh,005h,0bfh,022h	; 4F7A
	defb 0f6h,022h,000h,000h,000h,0ffh,0ffh,0d3h,008h,0e4h,009h,0ffh,009h,000h,000h,000h	; 4F8A
	defb 0ffh,0ffh,09ch,008h,0e4h,009h,0ffh,009h,000h,000h,000h,0ffh,0ffh,0d9h,008h,0e4h	; 4F9A
	defb 009h,0ffh,009h,000h,000h,000h,0ffh,0ffh,05ch,00ah,0e4h,009h,0ffh,009h,000h,000h	; 4FAA
	defb 000h,0ffh,0ffh,09ch,00ah,0e4h,009h,0ffh,009h,000h,000h,000h,0ffh,0ffh,0d9h,00ah	; 4FBA
	defb 0e4h,009h,0ffh,009h,000h,000h,000h,0ffh,0ffh,05ch,00ah,0a2h,020h,0fbh,020h,000h	; 4FCA
	defb 000h,000h,0ffh,0ffh,0d4h,00ah,0fbh,01ch,01ah,01dh,000h,000h,000h,0ffh,0ffh,09bh	; 4FDA
	defb 00ah,0fbh,01ch,01ah,01dh,000h,000h,000h,0ffh,0ffh,05bh,001h,04ch,01ch,0abh,01ch	; 4FEA
	defb 000h,000h,000h,0ffh,0ffh,0dah,00ah,05dh,020h,0a1h,020h,000h,000h,000h,0ffh,0ffh	; 4FFA
	defb 0d0h,008h,0cdh,01ah,01ah,01bh,000h,000h,000h,0ffh,0ffh,0d6h,011h,04dh,017h,056h	; 500A
	defb 017h,000h,000h,000h,0ffh,0ffh,09eh,011h,04dh,017h,056h,017h,000h,000h,000h,0ffh	; 501A
	defb 0ffh,0d9h,011h,04dh,017h,056h,017h,000h,000h,000h,0ffh,0ffh,05eh,011h,0e8h,015h	; 502A
	defb 0ffh,015h,000h,000h,000h,0ffh,0ffh,09fh,011h,092h,017h,0a4h,017h,000h,000h,000h	; 503A
	defb 0ffh,0ffh,0dah,011h,092h,017h,0a4h,017h,000h,000h,000h,0ffh,0ffh,05fh,011h,000h	; 504A
	defb 018h,015h,018h,000h,000h,000h,0ffh,0ffh,09fh,011h,000h,018h,015h,018h,000h,000h	; 505A
	defb 000h,0ffh,0ffh,0dah,011h,000h,018h,015h,018h,000h,000h,000h,0ffh,0ffh,05fh,010h	; 506A
	defb 0a5h,017h,0d6h,017h,000h,000h,000h,0ffh,0ffh,09fh,010h,0a5h,017h,0d6h,017h,000h	; 507A
	defb 000h,000h,0ffh,0ffh,0dah,010h,0a5h,017h,0d6h,017h,000h,000h,000h,0ffh,0ffh,05fh	; 508A
; EffectSequenceTable [C] address of each small sequence
EffectSequenceTable:
	defb 020h,032h,0a8h,032h,0c4h,032h,0e9h,032h,00bh,033h,02dh,033h,047h,033h,063h,033h	; 509A
	defb 07fh,033h,019h,034h	; 50AA
; VoiceBank19Allowed [C] empty
VoiceBank19Allowed:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 50AE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 50BE
; VoiceBank1BAllowed [C] empty
VoiceBank1BAllowed:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 50CE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 50DE
; VoiceBank19 [C] records of 26 bytes for ADPCM-B
VoiceBank19:
	defb 001h,000h,028h,0e0h,028h,000h,000h,024h,0ffh,023h,0b3h,06eh,080h,000h,030h,000h	; 50EE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,0e1h,028h,0b6h,029h,000h	; 50FE
	defb 000h,024h,0ffh,023h,0b3h,06eh,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h	; 510E
	defb 000h,000h,000h,000h,001h,0b7h,029h,0c9h,029h,000h,000h,024h,0ffh,023h,0e7h,024h	; 511E
	defb 080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,0cah	; 512E
	defb 029h,0e3h,029h,000h,000h,024h,0ffh,023h,0b3h,06eh,080h,000h,030h,000h,000h,000h	; 513E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,0e4h,029h,0ffh,029h,000h,000h,024h	; 514E
	defb 0ffh,023h,0e7h,024h,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 515E
	defb 000h,000h,001h,000h,02ah,0d3h,02ah,000h,000h,024h,0ffh,023h,0b3h,06eh,080h,000h	; 516E
	defb 030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,0d4h,02ah,09fh	; 517E
	defb 02bh,000h,000h,024h,0ffh,023h,0b3h,06eh,080h,000h,030h,000h,000h,000h,000h,000h	; 518E
	defb 000h,000h,000h,000h,000h,000h,001h,0a0h,02bh,0b9h,02bh,000h,000h,024h,0ffh,023h	; 519E
	defb 0e7h,024h,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 51AE
	defb 001h,0bah,02bh,0d9h,02bh,000h,000h,024h,0ffh,023h,0e7h,024h,080h,000h,030h,000h	; 51BE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,0dah,02bh,0ffh,02bh,000h	; 51CE
	defb 000h,024h,0ffh,023h,0e7h,024h,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h	; 51DE
	defb 000h,000h,000h,000h,001h,000h,02ch,0aah,02ch,000h,000h,024h,0ffh,023h,0b3h,06eh	; 51EE
	defb 080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,0abh	; 51FE
	defb 02ch,00ah,02dh,000h,000h,024h,0ffh,023h,0b3h,06eh,080h,000h,030h,000h,000h,000h	; 520E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,00bh,02dh,065h,02dh,000h,000h,024h	; 521E
	defb 0ffh,023h,0e7h,024h,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 522E
	defb 000h,000h,001h,066h,02dh,095h,02dh,000h,000h,024h,0ffh,023h,0b3h,06eh,080h,000h	; 523E
	defb 030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,096h,02dh,0b9h	; 524E
	defb 02dh,000h,000h,024h,0ffh,023h,0e7h,024h,080h,000h,030h,000h,000h,000h,000h,000h	; 525E
	defb 000h,000h,000h,000h,000h,000h,001h,0bah,02dh,0dch,02dh,000h,000h,024h,0ffh,023h	; 526E
	defb 0e7h,024h,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 527E
	defb 001h,0ddh,02dh,0fah,02dh,000h,000h,024h,0ffh,023h,0e7h,024h,080h,000h,030h,000h	; 528E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,02eh,01ch,02eh,000h	; 529E
	defb 000h,024h,0ffh,023h,0e7h,024h,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h	; 52AE
	defb 000h,000h,000h,000h,001h,01dh,02eh,00fh,02fh,000h,000h,024h,0ffh,023h,0b3h,06eh	; 52BE
	defb 080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,010h	; 52CE
	defb 02fh,0ffh,02fh,000h,000h,024h,0ffh,023h,0b3h,06eh,080h,000h,030h,000h,000h,000h	; 52DE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,06ah,02ah,0cch,02ah,000h,000h,024h	; 52EE
	defb 0ffh,023h,0b3h,06eh,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 52FE
	defb 000h,000h,001h,0cdh,02ah,07bh,02bh,000h,000h,024h,0ffh,023h,0b3h,06eh,080h,000h	; 530E
	defb 030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,024h,0ffh	; 531E
	defb 023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h,030h,000h,000h,000h,000h,000h	; 532E
	defb 000h,000h,000h,000h,000h,000h,001h,000h,02eh,0ffh,02fh,000h,000h,024h,0ffh,023h	; 533E
	defb 0b3h,06eh,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 534E
	defb 001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h,030h,000h	; 535E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,026h,07bh,026h,000h	; 536E
	defb 000h,024h,0ffh,023h,055h,055h,0d0h,000h,030h,000h,000h,000h,000h,000h,000h,000h	; 537E
	defb 000h,000h,000h,000h,001h,07ch,026h,0ach,026h,000h,000h,024h,0ffh,023h,055h,055h	; 538E
	defb 0d0h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h	; 539E
	defb 024h,0ffh,023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h,030h,000h,000h,000h	; 53AE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,08eh,027h,0cch,027h,000h,000h,024h	; 53BE
	defb 0ffh,023h,05ah,037h,0f0h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 53CE
	defb 000h,000h,001h,05ah,024h,078h,024h,000h,000h,024h,0ffh,023h,05ah,037h,0f0h,000h	; 53DE
	defb 030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,0cdh,027h,0ffh	; 53EE
	defb 027h,000h,000h,024h,0ffh,023h,05ah,037h,0e0h,000h,030h,000h,000h,000h,000h,000h	; 53FE
	defb 000h,000h,000h,000h,000h,000h,001h,079h,024h,093h,024h,000h,000h,024h,0ffh,023h	; 540E
	defb 05ah,037h,0e0h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 541E
	defb 001h,071h,026h,09fh,026h,000h,000h,024h,0ffh,023h,05ah,037h,0e0h,000h,030h,000h	; 542E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,024h,05fh,024h,000h	; 543E
	defb 000h,024h,0ffh,023h,055h,055h,0b0h,000h,030h,000h,000h,000h,000h,000h,000h,000h	; 544E
	defb 000h,000h,000h,000h,001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h,05ah,037h	; 545E
	defb 000h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,060h	; 546E
	defb 024h,05bh,025h,000h,000h,024h,0ffh,023h,055h,055h,0e0h,000h,030h,000h,000h,000h	; 547E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,028h,027h,05fh,027h,000h,000h,024h	; 548E
	defb 0ffh,023h,05ah,037h,0b0h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 549E
	defb 000h,000h,001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h	; 54AE
	defb 030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,024h,0ffh	; 54BE
	defb 023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h,030h,000h,000h,000h,000h,000h	; 54CE
	defb 000h,000h,000h,000h,000h,000h,001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h	; 54DE
	defb 05ah,037h,000h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 54EE
	defb 001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h,030h,000h	; 54FE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,024h,0ffh,023h,000h	; 550E
	defb 000h,024h,0ffh,023h,05ah,037h,000h,000h,030h,000h,000h,000h,000h,000h,000h,000h	; 551E
	defb 000h,000h,000h,000h,001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h,05ah,037h	; 552E
	defb 000h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,05ch	; 553E
	defb 025h,0a9h,025h,000h,000h,024h,0ffh,023h,055h,055h,080h,000h,030h,000h,000h,000h	; 554E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,0aah,025h,0ffh,025h,000h,000h,024h	; 555E
	defb 0ffh,023h,055h,055h,080h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 556E
	defb 000h,000h,001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h	; 557E
	defb 030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,024h,0ffh	; 558E
	defb 023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h,030h,000h,000h,000h,000h,000h	; 559E
	defb 000h,000h,000h,000h,000h,000h,001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h	; 55AE
	defb 05ah,037h,000h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 55BE
	defb 001h,000h,024h,0ffh,023h,000h,000h,024h,0ffh,023h,05ah,037h,000h,000h,030h,000h	; 55CE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,0adh,026h,0d8h,026h,000h	; 55DE
	defb 000h,024h,0ffh,023h,05ah,037h,0ffh,000h,030h,000h,000h,000h,000h,000h,000h,000h	; 55EE
	defb 000h,000h,000h,000h,001h,0d9h,026h,056h,027h,000h,000h,024h,0ffh,023h,05ah,037h	; 55FE
	defb 0ffh,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,057h	; 560E
	defb 027h,08dh,027h,000h,000h,024h,0ffh,023h,05ah,037h,0ffh,000h,030h,000h,000h,000h	; 561E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,081h,027h,0c9h,027h,000h,000h,024h	; 562E
	defb 0ffh,023h,05ah,037h,0a0h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 563E
	defb 000h,000h,001h,000h,024h,0ffh,025h,000h,000h,024h,0ffh,023h,05ah,037h,0a0h,000h	; 564E
	defb 030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,026h,0ffh	; 565E
	defb 027h,000h,000h,024h,0ffh,023h,05ah,037h,0a0h,000h,030h,000h,000h,000h,000h,000h	; 566E
	defb 000h,000h,000h,000h,000h,000h,001h,000h,028h,0ffh,029h,000h,000h,024h,0ffh,023h	; 567E
	defb 05ah,037h,0a0h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 568E
	defb 001h,000h,02ah,0ffh,02bh,000h,000h,024h,0ffh,023h,05ah,037h,0a0h,000h,030h,000h	; 569E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,02ch,0ffh,02dh,000h	; 56AE
	defb 000h,024h,0ffh,023h,05ah,037h,0a0h,000h,030h,000h,000h,000h,000h,000h,000h,000h	; 56BE
	defb 000h,000h,000h,000h,001h,000h,02eh,0ffh,02fh,000h,000h,024h,0ffh,023h,05ah,037h	; 56CE
	defb 0a0h,000h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 56DE
dat_56EC:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0b3h,034h	; 56EC
	defb 000h,000h	; 56FC
dat_56FE:
	defb 000h,001h,002h,003h,004h,005h,006h,007h,008h,009h,00ah,00bh,00ch,00dh,00eh,00fh	; 56FE
	defb 010h,011h,012h,013h,014h,015h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 570E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 571E
	defb 013h,014h,015h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 572E
dat_573E:
	defb 08dh,029h,069h,01dh,0fch,020h,000h,000h,035h,027h,0f2h,02bh,069h,031h,000h,000h	; 573E
	defb 000h,000h,000h,000h,0b5h,02eh,02eh,034h,0b5h,01bh,025h,01fh,0f0h,022h,000h,025h	; 574E
	defb 0e5h,052h,0bch,03ah,0d8h,041h,000h,000h,065h,04eh,0c5h,057h,076h,062h,000h,000h	; 575E
	defb 000h,000h,000h,000h,000h,05dh,065h,068h,05ah,037h,030h,03eh,0b7h,045h,0ech,049h	; 576E
	defb 0d8h,0a5h,035h,075h,068h,083h,000h,000h,060h,09ch,0c4h,0aeh,065h,0c4h,000h,000h	; 577E
	defb 000h,000h,000h,000h,0eah,0b9h,00fh,0d0h,089h,06eh,020h,07ch,0cch,08bh,0dah,093h	; 578E
	defb 000h,000h,0e1h,0e9h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 579E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0fch,0dch,0b9h,0f7h,000h,000h,000h,000h	; 57AE
dat_57BE:
	defb 001h,001h,001h,001h,000h,000h,000h,000h,003h,003h,003h,003h,004h,004h,004h,004h	; 57BE
	defb 004h,004h,004h,004h,005h,005h,005h,005h,006h,006h,006h,006h,007h,008h,008h,008h	; 57CE
	defb 00ah,00ah,00ah,00ah,009h,009h,009h,009h,00ch,00ch,00ch,00ch,00bh,00bh,00bh,00bh	; 57DE
	defb 00eh,00eh,00eh,00eh,00dh,00dh,00dh,00dh,036h,036h,036h,036h,036h,036h,036h,036h	; 57EE
	defb 037h,037h,037h,037h,037h,037h,037h,037h,038h,038h,038h,038h,038h,038h,038h,038h	; 57FE
	defb 039h,039h,039h,039h,039h,039h,039h,039h,03ah,03ah,03ah,03ah,03ah,03ah,03ah,03ah	; 580E
	defb 03bh,03bh,03bh,03bh,03bh,03bh,03bh,03bh,03ch,03ch,03ch,03ch,03ch,03ch,03ch,03ch	; 581E
	defb 03dh,03dh,03dh,03dh,03dh,03dh,03dh,03dh,03eh,03eh,03eh,03eh,03eh,03eh,03eh,03eh	; 582E
	defb 045h,045h,045h,045h,045h,045h,045h,045h,040h,040h,040h,041h,041h,041h,041h,041h	; 583E
	defb 042h,042h,042h,043h,043h,043h,043h,043h,044h,044h,044h,044h,044h,044h,044h,044h	; 584E
	defb 045h,045h,045h,045h,045h,045h,045h,045h,046h,046h,046h,046h,046h,046h,046h,046h	; 585E
dat_586E:
	defb 090h,028h,070h,01ch,028h,020h,000h,000h,028h,01eh,02ah,022h,02dh,018h,000h,000h	; 586E
	defb 000h,000h,000h,000h,02ah,017h,090h,028h,02ah,01bh,02dh,018h,02ah,01bh,02ah,024h	; 587E
	defb 0b5h,014h,0b0h,00eh,06ch,010h,000h,000h,085h,013h,0f0h,015h,0b4h,018h,000h,000h	; 588E
	defb 000h,000h,000h,000h,04bh,017h,02ch,01ah,0d7h,00dh,08ch,00fh,067h,011h,078h,012h	; 589E
	defb 08dh,029h,069h,01dh,0fch,020h,000h,000h,035h,027h,0f2h,02bh,069h,031h,000h,000h	; 58AE
	defb 000h,000h,000h,000h,0b5h,02eh,02eh,034h,0b5h,01bh,025h,01fh,0f0h,022h,000h,025h	; 58BE
	defb 0e5h,052h,0bch,03ah,0d8h,041h,000h,000h,065h,04eh,0c5h,057h,076h,062h,000h,000h	; 58CE
	defb 000h,000h,000h,000h,000h,05dh,065h,068h,05ah,037h,030h,03eh,0b7h,045h,0ech,049h	; 58DE
	defb 0e5h,052h,0bch,03ah,0d8h,041h,000h,000h,065h,04eh,0c5h,057h,076h,062h,000h,000h	; 58EE
	defb 000h,000h,000h,000h,000h,05dh,065h,068h,05ah,037h,030h,03eh,0b7h,045h,0ech,049h	; 58FE
	defb 0e5h,052h,0bch,03ah,0d8h,041h,000h,000h,065h,04eh,0c5h,057h,076h,062h,000h,000h	; 590E
	defb 000h,000h,000h,000h,000h,05dh,065h,068h,05ah,037h,030h,03eh,0b7h,045h,0ech,049h	; 591E
	defb 0d8h,0a5h,035h,075h,068h,083h,000h,000h,060h,09ch,0c4h,0aeh,065h,0c4h,000h,000h	; 592E
	defb 000h,000h,000h,000h,0eah,0b9h,00fh,0d0h,089h,06eh,020h,07ch,0cch,08bh,0dah,093h	; 593E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 594E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 595E
; CommandKinds [C] kind of each code: 1 system, 2 music, 3 effect, 4 voice, 5 SSG, 0 ignored
CommandKinds:
	defb 001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h	; 596E
	defb 001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,001h,000h	; 597E
	defb 002h,002h,002h,002h,000h,000h,002h,002h,000h,000h,002h,002h,002h,002h,002h,002h	; 598E
	defb 002h,002h,002h,002h,002h,002h,002h,000h,002h,002h,002h,002h,002h,002h,002h,002h	; 599E
	defb 002h,002h,002h,002h,002h,000h,000h,002h,000h,000h,000h,000h,000h,000h,000h,000h	; 59AE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,002h	; 59BE
	defb 005h,005h,005h,005h,005h,005h,005h,005h,005h,000h,000h,000h,000h,000h,000h,000h	; 59CE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,005h	; 59DE
	defb 000h,000h,000h,000h,000h,000h,000h,004h,004h,000h,004h,004h,004h,004h,000h,004h	; 59EE
	defb 000h,000h,004h,000h,000h,004h,004h,004h,004h,000h,000h,000h,000h,000h,000h,000h	; 59FE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5A0E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5A1E
	defb 003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h	; 5A2E
	defb 003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h	; 5A3E
	defb 003h,003h,003h,003h,000h,003h,003h,003h,003h,000h,000h,000h,000h,000h,000h,000h	; 5A4E
	defb 003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,003h,000h,000h,000h,003h	; 5A5E
; VoiceNumbers [C] number of codes $80 to $BF
VoiceNumbers:
	defb 000h,000h,000h,000h,000h,000h,000h,019h,01ah,000h,01ch,01eh,000h,021h,000h,023h	; 5A6E
	defb 000h,000h,0f7h,000h,000h,031h,032h,033h,034h,000h,000h,000h,000h,000h,000h,000h	; 5A7E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5A8E
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5A9E
; EffectNumbers [C] number of codes $C0 to $FF
EffectNumbers:
	defb 077h,078h,079h,07ah,07bh,07ch,07dh,090h,091h,098h,099h,09ah,09bh,09ch,09dh,09bh	; 5AAE
	defb 09ch,09dh,09bh,09ch,09dh,0a0h,0a1h,0a2h,0a6h,0a7h,0a8h,0a3h,0a4h,0a5h,0a9h,0aah	; 5ABE
	defb 0abh,0f5h,0f6h,0f0h,0ach,0b3h,0b4h,0b5h,0f7h,000h,000h,000h,000h,000h,000h,000h	; 5ACE
	defb 0c3h,0c4h,0c7h,0cch,0cdh,0f2h,0f3h,0f4h,0dah,0c5h,0c6h,06ch,000h,000h,000h,0b6h	; 5ADE
; OverrideCode [C] the one code that plays even when effects are off
OverrideCode:
	defb 07fh	; 5AEE
dat_5AEF:
	defb 09eh,003h,08fh,002h,0dfh,002h,000h,000h,06ah,003h,0d5h,003h,04eh,004h,000h,000h	; 5AEF
	defb 000h,000h,000h,000h,010h,004h,08fh,004h,06ah,002h,0b6h,002h,00bh,003h,039h,003h	; 5AFF
	defb 0b8h,003h,0a2h,002h,0f4h,002h,000h,000h,082h,003h,0f0h,003h,06ch,004h,000h,000h	; 5B0F
	defb 000h,000h,000h,000h,02ch,004h,0b0h,004h,07ch,002h,0cah,002h,020h,003h,050h,003h	; 5B1F
dat_5B2F:
	defb 0f3h,009h,012h,00eh,089h,00ch,000h,000h,08ah,00ah,064h,009h,05eh,008h,000h,000h	; 5B2F
	defb 000h,000h,000h,000h,0ddh,008h,0e6h,007h,0e8h,00eh,048h,00dh,0d5h,00bh,02bh,00bh	; 5B3F
	defb 0beh,009h,0ddh,00dh,054h,00ch,0cbh,0ffh,055h,00ah,02fh,009h,029h,008h,0cbh,0ffh	; 5B4F
	defb 0cbh,0ffh,0cbh,0ffh,0a8h,008h,0b1h,007h,0b3h,00eh,013h,00dh,0a0h,00bh,0f6h,00ah	; 5B5F
; MusicData [C] music data from here on, to the end of the ROM
; the bytes come from the dump (build/m1_music.bin)
	incbin "build/m1_music.bin"
