; =====================================================================
;  objects.asm - explosions, sparks, capsules
; =====================================================================

; b = x, c = y : 16x16 explosion
spawn_expl:
 ld a,1
 jr spawn_ex
; b = x, c = y : small spark
spawn_spark:
 ld a,2
spawn_ex:
 push hl
 push de
 ld e,a
 ld hl,expl
 ld d,MAX_EXP
.f:
 ld a,(hl)
 or a
 jr z,.got
 inc hl
 inc hl
 inc hl
 inc hl
 dec d
 jr nz,.f
 pop de
 pop hl
 ret
.got:
 ld (hl),e
 inc hl
 ld (hl),b
 inc hl
 ld (hl),c
 inc hl
 ld (hl),0
 pop de
 pop hl
 ret

expl_update:
 ld hl,expl
 ld b,MAX_EXP
.l:
 ld a,(hl)
 or a
 jr z,.n
 ld c,a
 inc hl
 inc hl
 inc hl
 inc (hl)
 ld a,(hl)
 dec hl
 dec hl
 dec hl
 ld d,20
 dec c
 jr z,.big
 ld d,8
.big:
 cp d
 jr c,.n
 ld (hl),0
.n:
 inc hl
 inc hl
 inc hl
 inc hl
 djnz .l
 ret

; ---------------------------------------------------------------------
; capsules
; ---------------------------------------------------------------------
; a = capsule type (1..5), from enemy ix position
spawn_capsule:
 ld e,a
 ld hl,caps
 ld b,MAX_CAP
.f:
 ld a,(hl)
 or a
 jr z,.got
 ld a,l
 add a,CP_SIZE
 ld l,a
 djnz .f
 ret
.got:
 ld (hl),e
 inc hl
 ; x: never behind or on top of the ship
 ld a,(p_x)
 add a,40
 jr c,.xr
 ld b,a
 ld a,(ix+E_X)
 cp b
 jr nc,.xok
 ld a,b
.xok:
 cp 224
 jr c,.xs
.xr:
 ld a,224
.xs:
 ld (hl),a
 inc hl
 ; y: keep well away from walls
 ld a,(ix+E_Y)
 cp 48
 jr nc,.y1
 ld a,48
.y1:
 cp 136
 jr c,.y2
 ld a,136
.y2:
 ld (hl),a
 inc hl
 ld (hl),0
 inc hl
 ld (hl),0
 ret

caps_update:
 ld ix,caps
 ld b,MAX_CAP
.l:
 push bc
 ld a,(ix+CP_TYPE)
 or a
 call nz,cap_one
 pop bc
 ld de,CP_SIZE
 add ix,de
 djnz .l
 ret

cap_one:
 inc (ix+CP_T)
 ld a,(ix+CP_XF)
 add a,$90
 ld (ix+CP_XF),a
 jr nc,.nm
 dec (ix+CP_X)
 ld a,(ix+CP_X)
 cp 6
 jr nc,.nm
 ld (ix+CP_TYPE),0
 ret
.nm:
 ld a,(p_state)
 or a
 ret nz
 ld a,(p_x)
 ld (hb_x),a
 ld a,(p_y)
 add a,2
 ld (hb_y),a
 ld a,24
 ld (hb_w),a
 ld a,12
 ld (hb_h),a
 ld b,(ix+CP_X)
 ld c,(ix+CP_Y)
 ld d,16
 ld e,8
 call hit_test
 ret nc
 ; collect
 ld a,(ix+CP_TYPE)
 ld (ix+CP_TYPE),0
 cp 1
 jr z,.pow
 cp 5
 jr z,.shield
 ; D/L/O: weapon change (same weapon = level up)
 dec a
 ld b,a                   ; 1 vector, 2 laser, 3 orbital
 ld a,(weapon)
 cp b
 jr z,.pow
 ld a,b
 ld (weapon),a
 jr .done
.pow:
 ld a,(wlevel)
 cp 3
 jr nc,.done
 inc a
 ld (wlevel),a
 jr .done
.shield:
 ld a,1
 ld (shield),a
.done:
 ld hl,hud_dirty
 set 2,(hl)
 ld de,$0050
 call add_score
 ld a,SFX_POWER
 jp snd_sfx
