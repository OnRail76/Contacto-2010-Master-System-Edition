; =====================================================================
;  game.asm - game start, phase setup, main loop, camera & terrain stream
; =====================================================================

start_game:
 ld a,(cheat_phase)
 ld (phase),a
 xor a
 ld hl,score
 ld (hl),a
 inc hl
 ld (hl),a
 inc hl
 ld (hl),a
 ld (next_extend),a
 ld (next_extend+2),a
 ld a,$50
 ld (next_extend+1),a
 ld a,3
 ld (lives),a
 call reset_weapons
 ld a,1
 ld (speed_lvl),a
 ld a,GS_GAME
 ld (game_state),a
 ; fall through
phase_start:
 call phase_intro
 call phase_setup
 jp game_loop

reset_weapons:
 xor a
 ld (weapon),a
 ld (shield),a
 inc a
 ld (wlevel),a
 ret

; ---------------------------------------------------------------------
; load everything for the current phase (display off)
; ---------------------------------------------------------------------
phase_setup:
 di
 call display_off
 call bands_off
 call snd_stop_music
 ld a,(phase)
 add a,2
 call set_bank
 call clear_names
 call sprites_off
 call load_common
 ; BG tiles (two segments each)
 ld hl,(PH_TILES)
 ld ix,PH_TSEG
 call load_segs
 ld hl,(PH_BTILES)
 ld ix,PH_BSEG
 call load_segs
 ; phase sprites after the common ones
 ld hl,VRAM_SPR+SPR_COMMON_N*32
 call vdp_waddr
 ld hl,(PH_SPR)
 ld de,(PH_SPRLEN)
 call vram_copy
 ; palette
 ld hl,(PH_PAL)
 ld de,pal_buf
 ld bc,16
 ldir
 ; config copies
 ld hl,PH_BANDS
 ld de,band_mode
 ld bc,6
 ldir
 ld a,(PH_SOLID)
 ld (phase_solid),a
 ld a,(PH_TERRAIN)
 ld (phase_terrain),a
 ld a,(PH_BOSSBANDS)
 ld (boss_bands),a
 ld a,(PH_TOPH)
 ld (top_h),a
 ld a,(PH_BOTH)
 ld (bot_h),a
 ld hl,(PH_TERR0)
 ld (terr0),hl
 ld hl,(PH_TERR1)
 ld (terr1),hl
 ld hl,(PH_SPRTAB)
 ld (sprtab_ptr),hl
 ld a,(PH_BOLT)
 ld (bolt_tile),a
 ld a,(PH_TELE)
 ld (tele_tile),a
 ld hl,(PH_SPEED)
 ld (cam_spd),hl
 ld (cam_target),hl
 ; backdrop rows 2..23
 ld hl,VRAM_NAME+128
 call vdp_waddr
 ld hl,(PH_BACKDROP)
 ld de,22*64
 call vram_copy
 ; clear RAM state
 ld hl,colbuf
 ld de,colbuf+1
 ld bc,767
 ld (hl),0
 ldir
 ld hl,enemies
 ld de,enemies+1
 ld bc,hud_buf-enemies-1
 ld (hl),0
 ldir
 xor a
 ld (camx_f),a
 ld (stage_state),a
 ld (col_pending),a
 ld (map_left),a
 ld (vjob),a
 ld (b_state),a
 ld (b_open),a
 ld (dead_count),a
 ld (silence),a
 ld (msg_timer),a
 ld hl,0
 ld (camx),hl
 ld hl,(PH_MAP)
 ld (map_ptr),hl
 ld hl,(PH_SCRIPT)
 ld (scr_ptr),hl
 ; initial 32 terrain columns
 ld a,(phase_terrain)
 or a
 jr z,.noterr
 ld hl,0
.ic:
 ld (cam_col),hl
 push hl
 call prepare_column
 call write_column
 pop hl
 inc hl
 ld a,l
 cp 32
 jr nz,.ic
.noterr:
 ld hl,31
 ld (cam_col),hl
 call player_init
 call compute_bands
 call hud_full
 xor a
 ld (fade_level),a
 call upload_pal_buf
 call display_on
 call bands_on
 ei
 ld a,(phase)
 add a,MUS_STAGE1
 call snd_play_music
 call fade_in
 ret

; hl = source, ix -> 4 words (vram addr, bytes) x2
load_segs:
 ld e,(ix+0)
 ld d,(ix+1)
 ld c,(ix+2)
 ld b,(ix+3)
 push hl
 ex de,hl
 call vdp_waddr
 pop hl
 ld e,c
 ld d,b
 push de
 call vram_copy          ; advances hl
 pop de
 ld e,(ix+4)
 ld d,(ix+5)
 ld c,(ix+6)
 ld b,(ix+7)
 ld a,b
 or c
 ret z
 push hl
 ex de,hl
 call vdp_waddr
 pop hl
 ld e,c
 ld d,b
 jp vram_copy

; ---------------------------------------------------------------------
; MAIN LOOP
; ---------------------------------------------------------------------
game_loop:
 call wait_vblank
 di
 call upload_sat
 ld a,(col_pending)
 or a
 call nz,write_column
 call hud_vram
 call vjob_run
 ld a,(pal_dirty)
 or a
 call nz,upload_pal_buf
 ei
 call read_pad
 ld a,(paused)
 or a
 jp nz,do_pause
 call update_camera
 call script_update
 call player_update
 call shots_update
 call enemies_update
 call ebul_update
 call boss_update
 call caps_update
 call expl_update
 call build_sprites
 call stage_update        ; may leave the loop
 jp game_loop

do_pause:
 ld a,(snd_mus_on)
 push af
 xor a
 ld (snd_mus_on),a
 call snd_silence
 ld hl,hud_dirty
 set 5,(hl)
.w:
 call wait_vblank
 di
 call hud_vram
 ei
 ld a,(paused)
 or a
 jr nz,.w
 pop af
 ld (snd_mus_on),a
 ld hl,hud_dirty
 set 3,(hl)
 jp game_loop

; ---------------------------------------------------------------------
; stage flow
; ---------------------------------------------------------------------
stage_update:
 ld a,(p_state)
 cp PS_GONE
 jr nz,.alive
 ; player has finished dying
 ld a,(lives)
 or a
 jr nz,.respawn
 pop hl                   ; leave the game loop
 jp game_over
.respawn:
 call player_respawn
.alive:
 ld a,(stage_state)
 or a
 ret z
 cp 1
 jr z,.warning
 cp 3
 jr z,.dying
 cp 4
 jr z,.clear
 ret
.warning:
 ; decelerate camera
 ld hl,(cam_spd)
 ld a,h
 or l
 jr z,.stopped
 ld de,4
 or a
 sbc hl,de
 jr nc,.sp
 ld hl,0
.sp:
 ld (cam_spd),hl
 ret
.stopped:
 ld hl,(stage_timer)
 dec hl
 ld (stage_timer),hl
 ld a,h
 or l
 ret nz
 call boss_init
 ld a,2
 ld (stage_state),a
 ret
.dying:
 ld hl,(stage_timer)
 dec hl
 ld (stage_timer),hl
 ld a,h
 or l
 ret nz
 ld a,4
 ld (stage_state),a
 ld hl,260
 ld (stage_timer),hl
 ld a,MUS_CLEAR
 call snd_play_music
 ld a,PS_WARP
 ld (p_state),a
 ret
.clear:
 ld hl,(stage_timer)
 dec hl
 ld (stage_timer),hl
 ld a,h
 or l
 ret nz
 pop hl                   ; leave loop
 call fade_out
 call phase_clear_screen
 ld a,(phase)
 inc a
 ld (phase),a
 cp 5
 jp nc,ending
 jp phase_start

; called by script when the boss record is reached
boss_warning:
 ld a,1
 ld (stage_state),a
 ld hl,150
 ld (stage_timer),hl
 call snd_stop_music
 ld a,SFX_ALARM
 call snd_sfx
 ld a,180
 ld (msg_timer),a
 ld hl,hud_dirty
 set 3,(hl)
 ret

; ---------------------------------------------------------------------
; camera, scroll bands, terrain streaming
; ---------------------------------------------------------------------
update_camera:
 ld hl,(cam_spd)
 ld a,(camx_f)
 add a,l
 ld (camx_f),a
 ld a,h
 adc a,0
 ld (cam_dx),a
 ld hl,(camx)
 add a,l
 ld l,a
 jr nc,.nc
 inc h
.nc:
 ld (camx),hl
 call compute_bands
 ld a,(phase_terrain)
 or a
 ret z
 ; new column = camx/8 + 31
 ld hl,(camx)
 srl h
 rr l
 srl h
 rr l
 srl h
 rr l
 ld de,31
 add hl,de
 ld de,(cam_col)
 or a
 sbc hl,de
 ret z
 add hl,de
 ld (cam_col),hl
 call prepare_column
 ld a,1
 ld (col_pending),a
 ret

compute_bands:
 ld ix,band_mode
 ld iy,band_sx
 ld b,6
.l:
 ld a,(ix+0)
 or a
 jr nz,.m1
 ld a,(camx)
 jr .set
.m1:
 cp 4
 jr nz,.m2
 ld a,(b_reg)
 neg
 jr .set
.m2:
 ld hl,(camx)
 ld c,a
 cp 3
 jr nz,.sh
 ld c,4
.sh:
 srl h
 rr l
 dec c
 jr nz,.sh
 ld a,l
.set:
 neg
 ld (iy+0),a
 inc ix
 inc iy
 djnz .l
 ret

; prepare the column (cam_col) into col_words + colbuf
prepare_column:
 ; --- map RLE
 ld a,(map_left)
 or a
 jr nz,.dec
 ld hl,(map_ptr)
 ld a,(hl)
 or a
 jr z,.hold
 ld (map_left),a
 inc hl
 ld a,(hl)
 ld (map_top),a
 inc hl
 ld a,(hl)
 ld (map_bot),a
 inc hl
 ld (map_ptr),hl
 jr .dec
.hold:
 inc hl
 ld a,(hl)
 ld (map_top),a
 inc hl
 ld a,(hl)
 ld (map_bot),a
 ld a,1
 ld (map_left),a
.dec:
 ld hl,map_left
 dec (hl)
 ; --- slot / strip column
 ld a,(cam_col)
 and 31
 ld (col_slot),a
 ld a,(cam_col)
 and 31
 add a,a
 ld (tmp0),a              ; stripcol*2 (0..62): terrain period is 256 px
 ; --- top rows (6)
 ld iy,col_words
 ld c,0                   ; i
.top:
 ld a,(map_top)
 ld b,a
 ld a,c
 cp b
 jr nc,.tblank
 ; srow = top_h - top + i
 ld a,(top_h)
 sub b
 add a,c
 bit 7,a
 jr nz,.tfill
 ld hl,(terr0)
 call cell_word
 jr .tput
.tfill:
 ld a,(top_h)
 ld hl,(terr0)
 call fill_word
 jr .tput
.tblank:
 ld de,0
.tput:
 ld (iy+0),e
 ld (iy+1),d
 inc iy
 inc iy
 inc c
 ld a,c
 cp 6
 jr nz,.top
 ; --- bottom rows (8): k = i - 8 + bot
 ld c,0
.bot:
 ld a,(map_bot)
 add a,c
 sub 8
 jr c,.bblank
 ld b,a
 ld a,(bot_h)
 dec a
 cp b
 jr c,.bfill              ; k > bot_h-1
 ld a,b
 ld hl,(terr1)
 call cell_word
 jr .bput
.bfill:
 ld a,(bot_h)
 ld hl,(terr1)
 call fill_word
 jr .bput
.bblank:
 ld de,0
.bput:
 ld (iy+0),e
 ld (iy+1),d
 inc iy
 inc iy
 inc c
 ld a,c
 cp 8
 jr nz,.bot
 ; --- solidity into colbuf
 ld ix,col_words
 ld a,(col_slot)
 ld e,a
 ld d,0
 ld hl,colbuf+2*32
 add hl,de
 ld de,32
 ld b,6
.st:
 ld a,(ix+1)
 rlca
 and 1
 ld (hl),a
 add hl,de
 inc ix
 inc ix
 djnz .st
 ld a,(col_slot)
 ld e,a
 ld d,0
 ld hl,colbuf+16*32
 add hl,de
 ld de,32
 ld b,8
.sb:
 ld a,(ix+1)
 rlca
 and 1
 ld (hl),a
 add hl,de
 inc ix
 inc ix
 djnz .sb
 ret

; a = strip row, hl = cells -> de = word (row*32 + stripcol*2)
cell_word:
 push hl
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 ld a,(tmp0)
 ld e,a
 ld d,0
 add hl,de
 pop de
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
 ret
; a = rows, hl = cells -> de = fill word at rows*32
fill_word:
 push hl
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 pop de
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
 ret

; write col_words to the name table (in vblank)
write_column:
 xor a
 ld (col_pending),a
 ld a,(col_slot)
 add a,a
 ld e,a
 ld d,0
 ld hl,VRAM_NAME+2*64
 add hl,de
 ld ix,col_words
 ld b,6
 call .rows
 ld a,(col_slot)
 add a,a
 ld e,a
 ld d,0
 ld hl,VRAM_NAME+16*64
 add hl,de
 ld b,8
.rows:
 ld a,l
 out (VDP_CTRL),a
 ld a,h
 or $40
 out (VDP_CTRL),a
 ld a,(ix+0)
 out (VDP_DATA),a
 ld a,(ix+1)
 and $1F
 out (VDP_DATA),a
 inc ix
 inc ix
 ld de,64
 add hl,de
 djnz .rows
 ret

; ---------------------------------------------------------------------
; terrain query: b = sprite x (screen+8), c = screen y -> nz if solid
; ---------------------------------------------------------------------
solid_at:
 ld a,(phase_solid)
 or a
 ret z
 ld a,c
 cp 192
 jr nc,.no
 ld a,(camx)
 add a,b
 sub 8
 rrca
 rrca
 rrca
 and 31
 ld e,a
 ld a,c
 and $F8
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl               ; row*32
 ld d,0
 add hl,de
 ld de,colbuf
 add hl,de
 ld a,(hl)
 or a
 ret
.no:
 xor a
 ret
