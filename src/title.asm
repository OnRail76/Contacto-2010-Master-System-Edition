; =====================================================================
;  title.asm - title screen (cover art), prologue attract, cheat
; =====================================================================
title_screen:
 di
 ld sp,$DFF0
 call display_off
 call bands_off
 call snd_stop_music
 xor a
 ld (game_state),a
 ld (cheat),a
 ld (seq_cheat),a
 ld (cheat_phase),a
 ld (paused),a
 call clear_names
 call sprites_off
 call load_common
 ld a,7
 call set_bank
 ; title tiles: logical BG_COMMON_N.. ; split around the sprite area
 ld hl,BG_COMMON_N*32
 call vdp_waddr
 ld hl,title_tiles
 ld de,TITLE_SPLIT*32
 call vram_copy
 push hl
 ld hl,(256+36)*32
 call vdp_waddr
 pop hl
 ld de,(TITLE_NTILES-TITLE_SPLIT)*32
 call vram_copy
 ld hl,VRAM_NAME
 call vdp_waddr
 ld hl,title_map
 ld de,TITLE_ROWS*64
 call vram_copy
 ld hl,title_pal
 ld de,pal_buf
 ld bc,16
 ldir
 ld a,3
 ld (fade_level),a
 call upload_pal_buf
 ld hl,sprite_palette
 ld a,16
 call load_palette16
 ; texts
 xor a
 ld (tmp5),a
 ld b,22
 ld hl,s_copy
 call print_center
 ld a,$08
 ld (tmp5),a
 ld b,13
 ld hl,s_tag
 call print_center
 ld bc,$140A
 ld hl,s_hi
 call print_at
 xor a
 ld (tmp5),a
 ld bc,$140D
 call name_addr
 call vdp_waddr
 ld hl,hiscore
 call print_score
 call display_on
 ei
 ld a,MUS_TITLE
 call snd_play_music
 ld hl,0
 ld (title_t),hl
 ld a,8
 ld (p_x),a
.loop:
 call wait_vblank
 di
 call upload_sat
 ; blinking prompt
 ld a,(frame_cnt)
 and 31
 jr nz,.nb
 xor a
 ld (tmp5),a
 ld a,(frame_cnt)
 and 32
 ld hl,s_start
 jr z,.pr
 ld hl,s_nostart
.pr:
 ld b,18
 call print_center
.nb:
 ei
 call read_pad
 ; Firebird crossing below the logo
 xor a
 ld (spr_count),a
 ld hl,p_x
 inc (hl)
 ld b,(hl)
 ld c,124
 ld a,(frame_cnt)
 rrca
 rrca
 and 1
 ld e,a
 add a,a
 add a,e
 add a,a
 add a,SPR_FB_MID0
 ld de,$0302
 call draw_meta
 ld a,(spr_count)
 ld l,a
 ld h,hi(sat_y)
 ld (hl),$D0
 ; cheat: down, down, fire
 ld a,(pad_new)
 bit PAD_DOWN,a
 jr z,.nd
 ld hl,seq_cheat
 inc (hl)
 jr .ck
.nd:
 and $0D
 jr z,.ck
 xor a
 ld (seq_cheat),a
.ck:
 ld a,(pad_new)
 and $30
 jr z,.idle
 ld a,(seq_cheat)
 cp 2
 jr c,.go
 ld a,1
 ld (cheat),a
 ld a,SFX_EXTEND
 call snd_sfx
 xor a
 ld (tmp5),a
 ld b,18
 ld hl,s_cheat
 call print_center
 ld a,40
 call wait_frames
.sel:                    ; phase selector: left/right change, button 1 starts
 call wait_vblank
 di
 xor a
 ld (tmp5),a
 ld bc,$1209
 ld hl,s_selph
 call print_at
 ld a,(cheat_phase)
 inc a
 call print_digit
 ei
 call read_pad
 ld a,(pad_new)
 bit PAD_LEFT,a
 jr z,.nl
 ld a,(cheat_phase)
 or a
 jr z,.nl
 dec a
 ld (cheat_phase),a
.nl:
 ld a,(pad_new)
 bit PAD_RIGHT,a
 jr z,.nr
 ld a,(cheat_phase)
 cp 4
 jr nc,.nr
 inc a
 ld (cheat_phase),a
.nr:
 ld a,(pad_new)
 and $30
 jr z,.sel
.go:
 ld a,SFX_SELECT
 call snd_sfx
 ld a,20
 call wait_frames
 call fade_out
 jp start_game
.idle:
 ld hl,(title_t)
 inc hl
 ld (title_t),hl
 ld a,h
 cp 4                    ; ~17 s -> prologue
 jp c,.loop
 call fade_out
 call prologue
 jp title_screen

s_start:   db "PULSA 1 PARA EMPEZAR",0
s_nostart: db "                    ",0
s_selph:   db "ELIGE FASE:  ",0
s_cheat:   db "  TRUCO ACTIVADO!   ",0
s_tag:     db "EUROSHOOTER EN 8 BITS",0
s_copy:    db "@ 2026 TONY C. WARE",0
