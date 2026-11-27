; =====================================================================
;  CONTACTO 2010  -  Sega Master System
;  (c) 2026 Tony C. Ware
;  main.asm - vectors, boot, interrupt bands, core helpers
; =====================================================================
 include "defs.inc"
 include "../build/gfx.inc"

 org $0000
 di
 im 1
 ld sp,$DFF0
 jp boot

 org $0038
; frame interrupt: music, band 0 scroll, vblank flag
; line interrupt (every 32 lines): next band's horizontal scroll
irq_handler:
 push af
 in a,(VDP_CTRL)
 rlca
 jr c,irq_frame
 push hl
 ld hl,band_idx
 ld a,(hl)
 cp 6
 jr nc,.lx
 inc (hl)
 add a,lo(band_sx)
 ld l,a
 ld h,hi(band_sx)
 ld a,(hl)
 out (VDP_CTRL),a
 ld a,$88
 out (VDP_CTRL),a
.lx:
 pop hl
 pop af
 ei
 reti

 org $0066
nmi_handler:                  ; PAUSE button
 push af
 ld a,(game_state)
 cp GS_GAME
 jr nz,.np
 ld a,(paused)
 xor 1
 ld (paused),a
.np:
 pop af
 retn

irq_frame:
 ld a,(line_on)
 or a
 jr z,.nol
 ld a,1
 ld (band_idx),a
 ld a,(band_sx)
 out (VDP_CTRL),a
 ld a,$88
 out (VDP_CTRL),a
.nol:
 ld a,1
 ld (vblank_flag),a
 push bc
 push de
 push hl
 push ix
 call snd_update
 ld hl,frame_cnt
 inc (hl)
 pop ix
 pop hl
 pop de
 pop bc
 pop af
 ei
 reti

; ---------------------------------------------------------------------
boot:
 xor a
 ld ($FFFC),a
 ld ($FFFD),a
 inc a
 ld ($FFFE),a
 inc a
 ld ($FFFF),a
 ld hl,$C000
 ld de,$C001
 ld bc,$1FEE
 ld (hl),0
 ldir
 ld sp,$DFF0
 call snd_init
 call vdp_init
 call vram_clear
 call load_common
 ld hl,$7A31
 ld (rnd_seed),hl
 ld a,$50              ; default hiscore 50000 (BCD x10: 005000)
 ld (hiscore+1),a
 ei
 jp title_screen

; common BG tiles (font, HUD) + all common sprites + sprite palette
load_common:
 ld hl,0
 call vdp_waddr
 ld hl,bg_common_tiles
 ld de,BG_COMMON_N*32
 call vram_copy
 ld hl,VRAM_SPR
 call vdp_waddr
 ld hl,spr_common_tiles
 ld de,SPR_COMMON_N*32
 call vram_copy
 ld hl,sprite_palette
 ld a,16
 jp load_palette16

; ---------------------------------------------------------------------
; VDP helpers
; ---------------------------------------------------------------------
vdp_init:
 ld hl,vdp_regs
 ld b,11
 ld c,$80
.l:
 ld a,(hl)
 out (VDP_CTRL),a
 ld a,c
 out (VDP_CTRL),a
 inc hl
 inc c
 djnz .l
 ret
vdp_regs:
 db R0_TEXT,$A0,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$FF

; a = value, b = register
vdp_reg:
 out (VDP_CTRL),a
 ld a,b
 or $80
 out (VDP_CTRL),a
 ret

display_on:
 ld a,$E0
 ld b,1
 jr vdp_reg
display_off:
 ld a,$A0
 ld b,1
 jr vdp_reg

; enable / disable the scroll band machinery (line interrupts)
bands_on:
 ld a,1
 ld (line_on),a
 ld a,LINE_STEP
 ld b,10
 call vdp_reg
 ld a,R0_GAME
 ld b,0
 jr vdp_reg
bands_off:
 xor a
 ld (line_on),a
 ld a,R0_TEXT
 ld b,0
 call vdp_reg
 ld a,$FF
 ld b,10
 call vdp_reg
 xor a
 ld b,8
 call vdp_reg
 xor a
 ld b,9
 jr vdp_reg

; hl = vram address (write)
vdp_waddr:
 ld a,l
 out (VDP_CTRL),a
 ld a,h
 or $40
 out (VDP_CTRL),a
 ret

; hl = src, de = length
vram_copy:
 ld a,d
 or e
 ret z
.l:
 ld a,(hl)
 out (VDP_DATA),a
 inc hl
 dec de
 ld a,d
 or e
 jr nz,.l
 ret

vram_clear:
 ld hl,0
 call vdp_waddr
 ld de,$4000
.l:
 xor a
 out (VDP_DATA),a
 dec de
 ld a,d
 or e
 jr nz,.l
 ret

; clear name table (32x28)
clear_names:
 ld hl,VRAM_NAME
 call vdp_waddr
 ld bc,32*28*2
.l:
 xor a
 out (VDP_DATA),a
 dec bc
 ld a,b
 or c
 jr nz,.l
 ret

; hide all sprites
sprites_off:
 ld hl,VRAM_SAT
 call vdp_waddr
 ld a,$D0
 out (VDP_DATA),a
 ld a,$D0
 ld (sat_y),a
 xor a
 ld (spr_count),a
 ret

; hl = 16 colour palette, a = first cram index (0 or 16)
load_palette16:
 out (VDP_CTRL),a
 ld a,$C0
 out (VDP_CTRL),a
 ld b,16
.l:
 ld a,(hl)
 out (VDP_DATA),a
 inc hl
 djnz .l
 ret

; write pal_buf (BG) scaled by fade_level (0 black .. 3 full)
upload_pal_buf:
 xor a
 out (VDP_CTRL),a
 ld a,$C0
 out (VDP_CTRL),a
 ld hl,pal_buf
 ld b,16
.l:
 ld a,(hl)
 call fade_col
 out (VDP_DATA),a
 inc hl
 djnz .l
 xor a
 ld (pal_dirty),a
 ret

; a = sms colour -> faded by (3 - fade_level) per channel
fade_col:
 push bc
 push de            ; uses e as scratch: keep the caller's de
 ld c,a
 ld a,(fade_level)
 cp 3
 jr nc,.full
 neg
 add a,3
 ld b,a            ; subtract amount
 ld a,c
 and 3
 sub b
 jr nc,.r
 xor a
.r:
 ld e,a
 ld a,c
 rrca
 rrca
 and 3
 sub b
 jr nc,.g
 xor a
.g:
 add a,a
 add a,a
 or e
 ld e,a
 ld a,c
 rrca
 rrca
 rrca
 rrca
 and 3
 sub b
 jr nc,.bb
 xor a
.bb:
 rlca
 rlca
 rlca
 rlca
 or e
 pop de
 pop bc
 ret
.full:
 ld a,c
 pop de
 pop bc
 ret

; fade BG palette in (a=0) / out (a=1) over ~16 frames
fade_in:
 xor a
 ld (fade_level),a
.l:
 call upload_pal_buf
 ld a,5
 call wait_frames
 ld a,(fade_level)
 inc a
 ld (fade_level),a
 cp 4
 jr c,.l
 ld a,3
 ld (fade_level),a
 ret
fade_out:
 ld a,3
 ld (fade_level),a
.l:
 call upload_pal_buf
 ld a,5
 call wait_frames
 ld a,(fade_level)
 or a
 ret z
 dec a
 ld (fade_level),a
 jr .l

; b = row, c = col -> hl = name table vram address
name_addr:
 ld l,b
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 ld a,c
 add a,l
 ld l,a
 add hl,hl
 ld de,VRAM_NAME
 add hl,de
 ret

; print zero-terminated string at row b col c, hl = string, text_attr in (tmp5)
print_at:
 push hl
 call name_addr
 call vdp_waddr
 pop hl
print_cont:
.l:
 ld a,(hl)
 or a
 ret z
 push hl
 ld e,a
 ld d,0
 ld hl,font_map
 add hl,de
 ld a,(hl)
 out (VDP_DATA),a
 ld a,(tmp5)
 out (VDP_DATA),a
 pop hl
 inc hl
 jr .l

; print centered on row b: hl = string
print_center:
 push hl
 ld c,0
.len:
 ld a,(hl)
 or a
 jr z,.got
 inc c
 inc hl
 jr .len
.got:
 ld a,32
 sub c
 srl a
 ld c,a
 pop hl
 jr print_at

; clear row b
clear_row:
 ld c,0
 call name_addr
 call vdp_waddr
 ld b,64
 xor a
.l:
 out (VDP_DATA),a
 djnz .l
 ret

; print BCD byte a as two digits (VRAM pointer set), attr (tmp5)
print_bcd:
 push af
 rrca
 rrca
 rrca
 rrca
 call print_digit
 pop af
print_digit:
 and 15
 push hl
 push de
 add a,'0'
 ld e,a
 ld d,0
 ld hl,font_map
 add hl,de
 ld a,(hl)
 out (VDP_DATA),a
 ld a,(tmp5)
 out (VDP_DATA),a
 pop de
 pop hl
 ret

; print 3-byte BCD score at (hl) as 6 digits (5 stored digits + trailing 0), no separators
print_score:
 inc hl
 inc hl
 ld a,(hl)
 call print_digit        ; d1
 dec hl
 ld a,(hl)
 rrca
 rrca
 rrca
 rrca
 call print_digit        ; d2
 ld a,(hl)
 call print_digit        ; d3
 dec hl
 ld a,(hl)
 rrca
 rrca
 rrca
 rrca
 call print_digit        ; d4
 ld a,(hl)
 call print_digit        ; d5
 xor a
 jp print_digit          ; d6 = 0

; ---------------------------------------------------------------------
; frame sync / input / random
; ---------------------------------------------------------------------
wait_vblank:
 xor a
 ld (vblank_flag),a
.w:
 halt
 ld a,(vblank_flag)
 or a
 jr z,.w
 ret

wait_frames:
 push af
 call wait_vblank
 pop af
 dec a
 jr nz,wait_frames
 ret

read_pad:
 in a,(PAD_PORT)
 cpl
 and $3F
 ld b,a
 ld a,(pad_now)
 ld (pad_old),a
 cpl
 and b
 ld (pad_new),a
 ld a,b
 ld (pad_now),a
 ret

; a = random byte
rand:
 push hl
 ld hl,(rnd_seed)
 ld a,h
 rra
 ld a,l
 rra
 xor h
 ld h,a
 ld a,l
 rra
 ld a,h
 rra
 xor l
 ld l,a
 xor h
 ld h,a
 ld (rnd_seed),hl
 pop hl
 ret

; wait until no button, then button 1/2 or timeout a frames (0 = forever). nz if pressed
wait_button:
 ld (tmp3),a
.rel:
 call wait_vblank
 call read_pad
 ld a,(pad_now)
 and $30
 jr nz,.rel
.w:
 call wait_vblank
 call read_pad
 ld a,(pad_new)
 and $30
 ret nz
 ld a,(tmp3)
 or a
 jr z,.w
 dec a
 ld (tmp3),a
 jr nz,.w
 xor a
 ret

; a = bank for slot 2
set_bank:
 ld ($FFFF),a
 ret

; ---------------------------------------------------------------------
; BCD score: add de (BCD, x10 units: e = low two digits, d = next) to score
; ---------------------------------------------------------------------
add_score:
 ld hl,score
 ld a,(hl)
 add a,e
 daa
 ld (hl),a
 inc hl
 ld a,(hl)
 adc a,d
 daa
 ld (hl),a
 inc hl
 ld a,(hl)
 adc a,0
 daa
 ld (hl),a
 jr nc,.nov
 ld a,$99            ; clamp
 ld (hl),a
 dec hl
 ld (hl),a
 dec hl
 ld (hl),a
.nov:
 ld hl,hud_dirty
 set 0,(hl)
 ; extend?
 ld hl,score+2
 ld de,next_extend+2
 ld b,3
.cmp:
 ld a,(de)
 cp (hl)
 jr c,.ext            ; extend < score
 jr nz,.noext
 dec hl
 dec de
 djnz .cmp
 jr .ext              ; equal
.noext:
 jr .hi
.ext:
 ld a,(lives)
 cp 9
 jr nc,.nl
 inc a
 ld (lives),a
.nl:
 ld hl,hud_dirty
 set 1,(hl)
 ld a,SFX_EXTEND
 call snd_sfx
 ld a,(next_extend+1)    ; +50000 (BCD x10 -> +$0500 in bytes 1..2)
 add a,$50
 daa
 ld (next_extend+1),a
 ld a,(next_extend+2)
 adc a,0
 daa
 ld (next_extend+2),a
.hi:
 ld hl,score+2
 ld de,hiscore+2
 ld b,3
.c2:
 ld a,(de)
 cp (hl)
 jr c,.newhi
 ret nz
 dec hl
 dec de
 djnz .c2
 ret
.newhi:
 ld hl,score
 ld de,hiscore
 ld bc,3
 ldir
 ld hl,hud_dirty
 set 4,(hl)
 ret

 include "title.asm"
 include "game.asm"
 include "player.asm"
 include "enemy.asm"
 include "boss.asm"
 include "objects.asm"
 include "sprites.asm"
 include "hud.asm"
 include "sound.asm"
 include "text.asm"

code_end:

; =====================================================================
;  COMMON DATA (banks 0-1)
; =====================================================================
spr_common_tiles:
 incbin "../build/spr_common.bin"
bg_common_tiles:
 incbin "../build/bg_common.bin"
sprite_palette:
 incbin "../build/spal.bin"
font_map:
 incbin "../build/fontmap.bin"
 include "../build/sound.inc"
 include "../build/tables.inc"
data_end:
 assert data_end <= $7FF0, "fixed banks full"

; =====================================================================
;  PHASE BANKS (slot 2 = $8000)
; =====================================================================
 bank 2
 include "../build/phase1.inc"
 bank 3
 include "../build/phase2.inc"
 bank 4
 include "../build/phase3.inc"
 bank 5
 include "../build/phase4.inc"
 bank 6
 include "../build/phase5.inc"
 bank 7
title_tiles:
 incbin "../build/title_tiles.bin"
title_map:
 incbin "../build/title_map.bin"
title_pal:
 incbin "../build/title_pal.bin"
title_end:
 assert title_end <= $C000, "title bank overflow"
final_tiles:
 incbin "../build/final_tiles.bin"
final_map:
 incbin "../build/final_map.bin"
final_pal:
 incbin "../build/final_pal.bin"
final_end:
 assert final_end <= $C000, "final art bank overflow"
