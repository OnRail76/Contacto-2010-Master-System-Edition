; =====================================================================
;  sprites.asm - SAT buffer build (priority order) and upload
; =====================================================================
upload_sat:
 ld hl,VRAM_SAT
 call vdp_waddr
 ld hl,sat_y
 ld bc,64*256+VDP_DATA
 otir
 ld hl,VRAM_SAT+128
 call vdp_waddr
 ld hl,sat_xn
 ld bc,128*256+VDP_DATA
 otir
 ret

; b = x, c = y, a = tile
add_spr8:
 ld e,a
 ld a,c
 cp 192
 ret nc
 ld a,(spr_count)
 cp 64
 ret nc
 push hl
 ld l,a                 ; l = spr_count (0..63)
 ld h,hi(sat_y)
 ld a,c
 dec a
 ld (hl),a               ; sat_y[n]
 ld a,(spr_count)        ; reload: do not trust l/h after the store
 add a,a                 ; 2n (0..126), never carries into the high byte
 add a,lo(sat_xn)        ; $40 + 2n (0..$BE)
 ld l,a
 ld h,hi(sat_xn)         ; explicit: sat_xn = $C540, H must be $C5 here
 ld (hl),b               ; sat_xn[2n] = x
 inc l
 ld (hl),e               ; sat_xn[2n+1] = tile
 ld hl,spr_count
 inc (hl)
 pop hl
 ret

; metasprite: b = x, c = y, a = first tile, d = columns, e = rows (row-major tiles)
draw_meta:
 ld (tmp0),a
 ld a,d
 ld (tmp1),a
.row:
 push bc
 ld a,(tmp1)
 ld d,a
.col:
 push de
 ld a,(tmp0)
 call add_spr8
 pop de
 ld a,(tmp0)
 inc a
 ld (tmp0),a
 ld a,b
 add a,8
 jr c,.clip
 ld b,a
 dec d
 jr nz,.col
 jr .nr
.clip:
 ; rest of this row is off the right edge: skip its tiles
 dec d
 ld a,(tmp0)
 add a,d
 ld (tmp0),a
.nr:
 pop bc
 ld a,c
 add a,8
 jr c,.done
 ld c,a
 dec e
 jr nz,.row
.done:
 ret

; ---------------------------------------------------------------------
build_sprites:
 xor a
 ld (spr_count),a
 call draw_ebul
 call draw_player
 call draw_caps
 call draw_boss_sprites
 call draw_enemies
 call draw_expl
 call draw_shots
 ld a,(spr_count)
 cp 64
 ret nc
 ld l,a
 ld h,hi(sat_y)
 ld (hl),$D0
 ret

draw_ebul:
 ld ix,ebul
 ld b,MAX_EB
.l:
 ld a,(ix+EB_TILE)
 or a
 jr z,.n
 push bc
 ld b,(ix+EB_X)
 ld c,(ix+EB_Y)
 call add_spr8
 pop bc
.n:
 ld de,EB_SIZE
 add ix,de
 djnz .l
 ret

draw_player:
 ld a,(p_state)
 or a
 jr z,.ok
 cp PS_WARP
 ret nz
 ld a,(p_x)             ; leaving the screen: once past the right edge nothing is drawn
 cp 240                 ; (ship and shield/option together)
 ret nc
.ok:
 ld a,(p_inv)
 or a
 jr z,.vis
 ld a,(frame_cnt)
 and 2
 ret nz
.vis:
 ld a,(p_tilt)
 add a,a
 ld b,a
 ld a,(frame_cnt)
 rrca
 rrca
 and 1
 add a,b
 ld b,a
 add a,a
 add a,b
 add a,a                 ; *6
 add a,SPR_FB_MID0
 ld hl,p_x
 ld b,(hl)
 ld hl,p_y
 ld c,(hl)
 ld de,$0302
 call draw_meta
 ; shield sparkle orbiting the ship
 ld a,(shield)
 or a
 ret z
 ld a,(frame_cnt)
 add a,a
 and 63
 ld e,a
 ld d,0
 ld hl,sin64
 add hl,de
 ld a,(hl)
 sra a
 sra a
 sra a
 ld b,a
 ld a,(p_x)
 add a,8
 add a,b
 ld b,a
 ld a,e
 add a,16
 and 63
 ld e,a
 ld hl,sin64
 add hl,de
 ld a,(hl)
 sra a
 sra a
 sra a
 sra a
 ld c,a
 ld a,(p_y)
 add a,4
 add a,c
 ld c,a
 ld a,(frame_cnt)
 and 8
 ld a,SPR_SHIELD1
 jr z,.s1
 ld a,SPR_SHIELD2
.s1:
 jp add_spr8

draw_caps:
 ld ix,caps
 ld b,MAX_CAP
.l:
 ld a,(ix+CP_TYPE)
 or a
 jr z,.n
 push bc
 dec a
 add a,a
 add a,SPR_CAP_P
 ld b,(ix+CP_X)
 ld c,(ix+CP_Y)
 ld de,$0201
 call draw_meta
 pop bc
.n:
 ld de,CP_SIZE
 add ix,de
 djnz .l
 ret

draw_enemies:
 ld a,(flick)
 inc a
 cp MAX_ENEMY
 jr c,.f
 xor a
.f:
 ld (flick),a
 ; ix = enemies + flick*32
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 ld de,enemies
 add hl,de
 push hl
 pop ix
 ld b,MAX_ENEMY
.l:
 push bc
 ld a,(ix+E_TYPE)
 or a
 call nz,draw_enemy
 pop bc
 ld de,ENT_SIZE
 add ix,de
 push ix
 pop hl
 ld de,enemies+ENT_SIZE*MAX_ENEMY
 or a
 sbc hl,de
 jr nz,.w
 ld ix,enemies
.w:
 djnz .l
 ret

draw_enemy:
 bit EF_HIDE,(ix+E_FLAGS)
 ret nz
 ld a,(ix+E_FLASH)
 or a
 jr z,.vis
 ld a,(frame_cnt)
 and 1
 ret nz
.vis:
 ld a,(ix+E_SHAPE)
 cp 2
 jr z,draw_rayo
 ld b,a
 ld a,(ix+E_FRAME)
 or a
 ld a,(ix+E_TILE)
 jr z,.f0
 add a,(ix+E_NT)
.f0:
 ld d,2
 ld e,2
 dec b
 jr nz,.s
 ld e,4
.s:
 ld b,(ix+E_X)
 ld c,(ix+E_Y)
 jp draw_meta

draw_rayo:
 ld a,(ix+E_STATE)
 or a
 jr nz,.bolt
 ld a,(frame_cnt)
 and 4
 ret nz
 ld b,(ix+E_X)
 ld c,16
.t:
 ld a,(tele_tile)
 push bc
 call add_spr8
 pop bc
 ld a,c
 add a,16
 ld c,a
 cp 184
 jr c,.t
 ret
.bolt:
 ld b,(ix+E_X)
 ld c,16
.b:
 ld a,(frame_cnt)
 add a,c
 and 8
 ld a,(bolt_tile)
 jr z,.b1
 inc a
.b1:
 push bc
 call add_spr8
 pop bc
 ld a,c
 add a,8
 ld c,a
 cp 184
 jr c,.b
 ret

draw_expl:
 ld hl,expl
 ld b,MAX_EXP
.l:
 ld a,(hl)
 or a
 jr z,.n
 push bc
 push hl
 ld e,a
 inc hl
 ld b,(hl)
 inc hl
 ld c,(hl)
 inc hl
 ld a,(hl)
 dec e
 jr nz,.spark
 ; big: frame = t/5
 ld d,0
.dv:
 sub 5
 jr c,.dd
 inc d
 jr .dv
.dd:
 ld a,d
 add a,a
 add a,a
 add a,SPR_EXP0
 ld de,$0202
 call draw_meta
 jr .x
.spark:
 rrca
 rrca
 and 1
 add a,SPR_SPARK1
 call add_spr8
.x:
 pop hl
 pop bc
.n:
 inc hl
 inc hl
 inc hl
 inc hl
 djnz .l
 ret

draw_shots:
 ld ix,shots
 ld b,MAX_SHOT
.l:
 ld a,(ix+SH_TYPE)
 or a
 jr z,.n
 push bc
 ld b,(ix+SH_X)
 ld c,(ix+SH_Y)
 ld a,(ix+SH_TILE)
 call add_spr8
 bit 1,(ix+SH_FL)
 jr z,.one
 ld a,(ix+SH_X)
 add a,8
 jr c,.one
 ld b,a
 ld c,(ix+SH_Y)
 ld a,(ix+SH_TILE)
 call add_spr8
.one:
 pop bc
.n:
 ld de,SH_SIZE
 add ix,de
 djnz .l
 ret
