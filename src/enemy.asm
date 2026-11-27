; =====================================================================
;  enemy.asm - attack script, waves, enemy behaviours, enemy bullets
; =====================================================================

; ---------------------------------------------------------------------
; script: records trigger when the streamed column reaches them
; ---------------------------------------------------------------------
script_update:
 ld a,(stage_state)
 or a
 jr nz,.waves
 ld hl,(scr_ptr)
 ld e,(hl)
 inc hl
 ld d,(hl)               ; de = record column
 ld a,d
 and e
 inc a
 jr z,.waves             ; $FFFF end
 push hl
 ld hl,(camx)            ; current column = camx/8 + 31
 srl h
 rr l
 srl h
 rr l
 srl h
 rr l
 ld bc,31
 add hl,bc
 or a
 sbc hl,de
 pop hl
 jr c,.waves             ; not yet
 inc hl
 ld a,(hl)               ; type
 cp T_BOSS
 jr nz,.wave
 inc hl
 inc hl
 inc hl
 inc hl
 inc hl
 inc hl
 ld (scr_ptr),hl
 call boss_warning
 jr .waves
.wave:
 ; find free wave slot
 ld ix,waves
 ld b,MAX_WAVE
 ld de,WV_SIZE
.f:
 ld a,(ix+WV_CNT)
 or a
 jr z,.got
 add ix,de
 djnz .f
 jr .waves               ; no slot: retry next frame
.got:
 ld a,(hl)
 ld (ix+WV_TYPE),a
 inc hl
 ld a,(hl)
 ld (ix+WV_Y),a
 inc hl
 ld a,(hl)
 ld (ix+WV_CNT),a
 inc hl
 ld a,(hl)
 ld (ix+WV_GAP),a
 inc hl
 ld a,(hl)
 ld (ix+WV_PAR),a
 inc hl
 ld a,(hl)
 ld (ix+WV_CAP),a
 inc hl
 ld (scr_ptr),hl
 ld (ix+WV_T),0
.waves:
 ld ix,waves
 ld b,MAX_WAVE
.wl:
 push bc
 ld a,(ix+WV_CNT)
 or a
 jr z,.wn
 ld a,(ix+WV_T)
 or a
 jr z,.spawn
 dec (ix+WV_T)
 jr .wn
.spawn:
 ld a,(ix+WV_Y)
 ld (tmp4),a
 ld a,(ix+WV_PAR)
 ld (spawn_par),a
 ld a,(ix+WV_CAP)
 ld (spawn_cap),a
 ld a,(ix+WV_TYPE)
 push ix
 call spawn_enemy
 pop ix
 jr c,.wn                ; no room, try again next frame
 ld a,(ix+WV_GAP)
 ld (ix+WV_T),a
 dec (ix+WV_CNT)
.wn:
 ld de,WV_SIZE
 add ix,de
 pop bc
 djnz .wl
 ret

; ---------------------------------------------------------------------
; a = type, (tmp4) = y, (spawn_par), (spawn_cap) -> ix = new enemy, carry if none
; ---------------------------------------------------------------------
spawn_enemy:
 ld c,a
 ld ix,enemies
 ld de,ENT_SIZE
 ld b,MAX_ENEMY
.f:
 ld a,(ix+E_TYPE)
 or a
 jr z,.got
 add ix,de
 djnz .f
 scf
 ret
.got:
 push ix
 pop hl
 ld b,ENT_SIZE
 xor a
.clr:
 ld (hl),a
 inc hl
 djnz .clr
 ld (ix+E_TYPE),c
 ld (ix+E_X),255
 ld a,(tmp4)
 ld (ix+E_Y),a
 ld (ix+E_YB),a
 ld a,(spawn_par)
 ld (ix+E_P0),a
 ld a,(spawn_cap)
 ld (ix+E_CAP),a
 ; static data
 ld a,c
 add a,a
 add a,a
 add a,a
 ld e,a
 ld d,0
 ld hl,etype_tab
 add hl,de
 ld a,(hl)
 ld (ix+E_HP),a
 inc hl
 ld a,(hl)
 ld (ix+E_W),a
 inc hl
 ld a,(hl)
 ld (ix+E_H),a
 inc hl
 ld a,(hl)
 ld (ix+E_SHAPE),a
 inc hl
 ld a,(hl)
 ld (ix+E_FLAGS),a
 inc hl
 ld a,(hl)
 ld (ix+E_SCORE),a       ; score low (BCD)
 inc hl
 ld a,(hl)
 ld (ix+E_P3),a          ; score high (BCD)
 inc hl
 ld a,(hl)
 ld (ix+E_NT),a
 ; tile from the phase table (or common for PORTA)
 ld e,c
 ld d,0
 ld hl,(sprtab_ptr)
 add hl,de
 ld a,(hl)
 ld (ix+E_TILE),a
 ; per-type init
 ld a,c
 ld hl,einit_tab
 call jump_table
 or a
 ret

; a = index, hl = table of dw -> jump
jump_table:
 add a,a
 ld e,a
 ld d,0
 add hl,de
 ld a,(hl)
 inc hl
 ld h,(hl)
 ld l,a
 jp (hl)

; hp, w, h, shape, flags, score lo, score hi, tiles/frame
; score in BCD units of 10 points
etype_tab:
 db 0,0,0,0,0,0,0,0
 db 2,14,14,0,0,$10,$00,4        ; FRAG     100
 db 16,12,30,1,1,$00,$01,8       ; MONO    1000
 db 2,14,12,0,0,$15,$00,4        ; DRON     150
 db 4,14,12,0,0,$30,$00,4        ; SONDA    300
 db 6,14,14,0,1,$50,$00,4        ; RELE     500
 db 4,12,14,0,0,$40,$00,4        ; ESPEC    400
 db 6,14,14,0,0,$50,$00,4        ; PORTA    500
 db 3,10,10,0,0,$20,$00,4        ; PARA     200
 db 6,14,12,0,1,$40,$00,4        ; MAND     400
 db 6,14,12,0,1,$40,$00,4        ; MANDC    400
 db 1,14,10,0,0,$15,$00,4        ; VAMP     150
 db 3,14,8,0,1,$30,$00,4         ; LARVA    300
 db 3,14,8,0,1,$30,$00,4         ; LARVAC   300
 db 2,10,12,0,1,$20,$00,4        ; STALA    200
 db 7,14,14,0,0,$60,$00,4        ; OVULO    600
 db 2,12,12,0,0,$20,$00,4        ; HIJO     200
 db 6,12,12,0,1,$50,$00,4        ; CAPU     500
 db 6,12,12,0,1,$50,$00,4        ; CAPUC    500
 db 3,12,12,0,0,$30,$00,4        ; NUBE     300
 db 2,12,12,0,0,$25,$00,4        ; SOMBRA   250
 db 99,8,176,2,8,$00,$00,0       ; RAYO (hazard)

einit_tab:
 dw ei_none, ei_frag, ei_mono, ei_dron, ei_sonda, ei_rele, ei_espec, ei_porta, ei_para
 dw ei_mand, ei_mand, ei_vamp, ei_larva, ei_larva, ei_stala, ei_ovulo, ei_hijo, ei_capu, ei_capu
 dw ei_nube, ei_sombra, ei_rayo
eupd_tab:
 dw eu_none, eu_frag, eu_mono, eu_dron, eu_sonda, eu_rele, eu_espec, eu_porta, eu_para
 dw eu_mand, eu_mand, eu_vamp, eu_larva, eu_larva, eu_stala, eu_ovulo, eu_hijo, eu_capu, eu_capu
 dw eu_nube, eu_sombra, eu_rayo

; set velocity: hl = 8.8 vx
set_vx:
 ld (ix+E_VXF),l
 ld (ix+E_VX),h
 ret
set_vy:
 ld (ix+E_VYF),l
 ld (ix+E_VY),h
 ret

ei_none:
 ret
ei_frag:
 ld hl,$FEC0
 call set_vx
 ld a,(ix+E_P0)          ; signed 1/16 px
 ld l,a
 add a,a
 sbc a,a
 ld h,a                  ; sign extend
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 jp set_vy
ei_mono:
 ld (ix+E_T),60
 ret
ei_dron:
 ld hl,$FE80
 jp set_vx
ei_sonda:
 ld hl,$FF40
 jp set_vx
ei_rele:
 ld a,(ix+E_P0)
 or a
 jr nz,.d
 ld a,50
.d:
 ld (ix+E_T),a
 ld (ix+E_ANIM),$80
 ret
ei_espec:
 ld hl,$FF40
 jp set_vx
ei_porta:
 ld hl,$FF00
 jp set_vx
ei_para:
 ld hl,$FF00
 jp set_vx
ei_mand:
 ld (ix+E_ANIM),$80
 ret
ei_vamp:
 ld hl,$FE80
 call set_vx
 ld a,(ix+E_P0)
 or a
 ret nz
 ld (ix+E_P0),24
 ret
ei_larva:
 ld (ix+E_ANIM),$80
 ret
ei_stala:
 ld (ix+E_ANIM),$80
 ret
ei_ovulo:
 ld hl,$FF60
 jp set_vx
ei_hijo:
 ld hl,$FE80
 call set_vx
 ld a,(ix+E_P0)
 ld l,a
 add a,a
 sbc a,a
 ld h,a
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 jp set_vy
ei_capu:
 ld (ix+E_ANIM),$80
 call rand
 and 31
 ld (ix+E_T),a
 ret
ei_nube:
 ld hl,$FE00
 jp set_vx
ei_sombra:
 ld hl,$FE00
 call set_vx
 jp ei_frag+3            ; vy from param
ei_rayo:
 ld a,(ix+E_P0)
 ld (ix+E_X),a
 ld (ix+E_Y),16
 ld (ix+E_ANIM),$80
 ret

; ---------------------------------------------------------------------
; update all enemies
; ---------------------------------------------------------------------
enemies_update:
 ld ix,enemies
 ld b,MAX_ENEMY
.l:
 push bc
 ld a,(ix+E_TYPE)
 or a
 call nz,enemy_one
 pop bc
 ld de,ENT_SIZE
 add ix,de
 djnz .l
 ret

enemy_one:
 inc (ix+E_T)
 ld a,(ix+E_FLASH)
 or a
 jr z,.nf
 dec (ix+E_FLASH)
.nf:
 ; automatic 2-frame animation
 bit 7,(ix+E_ANIM)
 jr nz,.man
 ld a,(frame_cnt)
 rrca
 rrca
 rrca
 and 1
 ld (ix+E_FRAME),a
.man:
 ; ground-locked: move with the scenery
 bit EF_GROUND,(ix+E_FLAGS)
 jr z,.ng
 ld a,(cam_dx)
 ld b,a
 ld a,(ix+E_X)
 sub b
 jr c,.kill
 ld (ix+E_X),a
.ng:
 ; behaviour
 ld a,(ix+E_TYPE)
 ld hl,eupd_tab
 call jump_table
 ld a,(ix+E_TYPE)
 or a
 ret z                   ; behaviour removed it
 ; integrate velocity
 ld a,(ix+E_XF)
 add a,(ix+E_VXF)
 ld (ix+E_XF),a
 ld a,(ix+E_VX)
 ld b,a
 ld a,(ix+E_X)
 adc a,b
 ; leaving the screen?
 bit 7,b
 jr z,.right
 jr nc,.kill              ; moving left and wrapped below 0
 cp 4
 jr c,.kill
 jr .sx
.right:
 jr c,.kill
.sx:
 ld (ix+E_X),a
 cp 240
 jr nc,.yy
 set EF_ENTER,(ix+E_FLAGS)
.yy:
 ld a,(ix+E_YF)
 add a,(ix+E_VYF)
 ld (ix+E_YF),a
 ld a,(ix+E_Y)
 adc a,(ix+E_VY)
 ld (ix+E_Y),a
 cp 4
 jr c,.kill
 cp 200
 jr nc,.kill
 ; contact with the player
 bit EF_HIDE,(ix+E_FLAGS)
 ret nz
 bit EF_SAFE,(ix+E_FLAGS)
 ret nz
 jp enemy_touch
.kill:
 ld (ix+E_TYPE),0
 ret

; player overlap test against enemy ix
enemy_touch:
 ld a,(p_state)
 or a
 ret nz
 ld a,(p_x)
 add a,6
 ld (hb_x),a
 ld a,(p_y)
 add a,5
 ld (hb_y),a
 ld a,12
 ld (hb_w),a
 ld a,6
 ld (hb_h),a
 ld b,(ix+E_X)
 ld c,(ix+E_Y)
 ld d,(ix+E_W)
 ld e,(ix+E_H)
 call hit_test
 ret nc
 ld a,(ix+E_TYPE)
 cp ET_PARA
 jr nz,.std
 ; plasma parasite drains the shield instead of killing
 ld a,(shield)
 or a
 jr z,.std
 xor a
 ld (shield),a
 ld hl,hud_dirty
 set 2,(hl)
 ld a,SFX_SHIELD
 call snd_sfx
 jp enemy_explode
.std:
 call player_hit
 ld a,(ix+E_TYPE)
 cp ET_MONO
 ret z
 cp ET_RAYO
 ret z
 ld a,(ix+E_HP)
 cp 8
 ret nc
 jp enemy_explode

; ---------------------------------------------------------------------
; damage: ix = enemy, a = damage
; ---------------------------------------------------------------------
enemy_damage:
 ld b,a
 ld a,(ix+E_TYPE)
 cp ET_RAYO
 ret z
 ld a,(ix+E_HP)
 sub b
 jr c,enemy_kill
 jr z,enemy_kill
 ld (ix+E_HP),a
 ld (ix+E_FLASH),6
 ld a,SFX_HIT
 jp snd_sfx

enemy_kill:
 ld e,(ix+E_SCORE)
 ld d,(ix+E_P3)
 call add_score
 ; capsule
 ld a,(ix+E_CAP)
 or a
 call nz,spawn_capsule
 ; ovule releases two children
 ld a,(ix+E_TYPE)
 cp ET_OVULO
 call z,ovulo_burst
enemy_explode:
 ld a,SFX_EXPL
 call snd_sfx
 ld a,(ix+E_X)
 ld b,a
 ld a,(ix+E_Y)
 ld c,a
 call spawn_expl
 ld a,(ix+E_SHAPE)
 cp 1
 jr nz,.one
 ld a,(ix+E_X)
 ld b,a
 ld a,(ix+E_Y)
 add a,16
 ld c,a
 call spawn_expl
.one:
 ld (ix+E_TYPE),0
 ret

ovulo_burst:
 push ix
 ld a,(ix+E_Y)
 ld (tmp4),a
 ld a,(ix+E_X)
 push af
 ld a,-30
 ld (spawn_par),a
 xor a
 ld (spawn_cap),a
 ld a,ET_HIJO
 call spawn_enemy
 jr c,.n1
 pop af
 push af
 ld (ix+E_X),a
.n1:
 ld a,20
 ld (spawn_par),a
 ld a,ET_HIJO
 call spawn_enemy
 jr c,.n2
 pop af
 push af
 ld (ix+E_X),a
.n2:
 pop af
 pop ix
 ret

; ---------------------------------------------------------------------
; behaviours  (ix = enemy, E_T already incremented)
; ---------------------------------------------------------------------
eu_none:
 ret

eu_frag:
 ld a,(ix+E_T)
 cp 40
 jr c,.n
 ld (ix+E_ANIM),$80
 ld (ix+E_FRAME),1
 cp 70
 ret nz
 ; burst toward the player's height
 ld hl,$FC80
 call set_vx
 ld a,(p_y)
 cp (ix+E_Y)
 ld hl,$00A0
 jr nc,.d
 ld hl,$FF60
.d:
 jp set_vy
.n:
 ret

eu_mono:
 ld a,(ix+E_T)
 cp 150
 jr c,.idle
 ld (ix+E_ANIM),$80
 ld (ix+E_FRAME),1
 cp 150
 jr nz,.tw
 ld a,SFX_WARN
 call snd_sfx
 ld a,(ix+E_T)
.tw:
 cp 184
 ret c
 ; ring wave from the centre
 ld a,(ix+E_X)
 add a,4
 ld b,a
 ld a,(ix+E_Y)
 add a,12
 ld c,a
 ld a,(frame_cnt)
 and 7
 ld e,a
 ld d,8
.ring:
 push de
 push bc
 ld a,e
 call fire_angle_slow
 pop bc
 pop de
 ld a,e
 add a,8
 ld e,a
 dec d
 jr nz,.ring
 ; leap to a new height
 call rand
 and 63
 add a,40
 ld (ix+E_YB),a
 ld (ix+E_T),0
 ld (ix+E_FRAME),0
 ret
.idle:
 ; ease toward target height
 ld a,(ix+E_YB)
 sub (ix+E_Y)
 ret z
 jr c,.up
 inc (ix+E_Y)
 ret
.up:
 dec (ix+E_Y)
 ret

eu_dron:
 ; y = yb + sin(t*4) * amp / 128
 ld a,(ix+E_T)
 add a,a
 add a,a
 call sin_amp
 add a,(ix+E_YB)
 ld (ix+E_Y),a
 ; later phases: one aimed shot
 ld a,(phase)
 cp 1
 ret c
 ld a,(ix+E_T)
 cp 50
 ret nz
 jp enemy_fire_aimed

; a = angle (0..255 maps to 64 entries) -> a = sin*P0/128 (signed)
sin_amp:
 rrca
 rrca
 and 63
 ld e,a
 ld d,0
 ld hl,sin64
 add hl,de
 ld a,(hl)
 ld b,(ix+E_P0)
 jp muls8

; signed a * unsigned b / 128 -> a (signed)
muls8:
 ld c,0
 bit 7,a
 jr z,.p
 neg
 inc c
.p:
 ld e,a
 ld d,0
 ld hl,0
 ld a,b
 ld b,8
.m:
 add hl,hl
 rla
 jr nc,.n
 add hl,de
.n:
 djnz .m
 add hl,hl               ; /128 = *2 >> 8
 ld a,h
 dec c
 ret nz
 neg
 ret

eu_sonda:
 ; steer vertically toward the player
 ld a,(p_y)
 cp (ix+E_Y)
 ld l,(ix+E_VYF)
 ld h,(ix+E_VY)
 ld de,8
 jr c,.up
 add hl,de
 jr .cl
.up:
 or a
 sbc hl,de
.cl:
 ; clamp to +-1.0
 ld a,h
 cp 1
 jr nz,.c2
 ld hl,$0100
 jr .st
.c2:
 cp $FE
 jr nz,.st
 ld hl,$FF00
.st:
 jp set_vy

eu_rele:
 ld a,(ix+E_T)
 cp (ix+E_P0)
 jr c,.idle
 ld (ix+E_FRAME),1
 ld b,a
 ld a,(ix+E_P0)
 add a,30
 cp b
 ret nz
 ; fan of three aimed shots
 call enemy_aim
 sub 4
 call fire_angle_ph
 call enemy_aim
 call fire_angle_ph
 call enemy_aim
 add a,4
 call fire_angle_ph
 ld (ix+E_T),0
 ld (ix+E_P0),90
 ret
.idle:
 ld (ix+E_FRAME),0
 ret

eu_espec:
 ; visibility cycle of 96 frames
 ld a,(ix+E_T)
 cp 96
 jr c,.c
 ld (ix+E_T),0
 ld a,SFX_STATIC
 call snd_sfx
 xor a
.c:
 res EF_HIDE,(ix+E_FLAGS)
 cp 56
 jr c,.vis
 set EF_HIDE,(ix+E_FLAGS)
 ret
.vis:
 cp 30
 jr nz,.drift
 call enemy_fire_aimed
.drift:
 ld a,(frame_cnt)
 and 3
 ret nz
 ld a,(p_y)
 cp (ix+E_Y)
 ret z
 jr c,.u
 inc (ix+E_Y)
 ret
.u:
 dec (ix+E_Y)
 ret

eu_porta:
 ld a,(ix+E_T)
 add a,a
 add a,a
 ld (ix+E_P0),10
 call sin_amp
 add a,(ix+E_YB)
 ld (ix+E_Y),a
 ret

eu_para:
 ; home in on both axes
 ld a,(p_x)
 add a,8
 cp (ix+E_X)
 ld l,(ix+E_VXF)
 ld h,(ix+E_VX)
 ld de,6
 jr c,.l
 add hl,de
 jr .cx
.l:
 or a
 sbc hl,de
.cx:
 call clamp1
 call set_vx
 jp eu_sonda

; clamp hl to -1.25..+1.25
clamp1:
 ld a,h
 bit 7,a
 jr nz,.neg
 cp 1
 ret c
 ld a,l
 cp $41
 ret c
 ld hl,$0140
 ret
.neg:
 cp $FF
 ret z
 ld a,l
 cp $C0
 ret nc
 ld hl,$FEC0
 ret

eu_mand:
 ld a,(ix+E_T)
 cp 60
 jr c,.shut
 cp 100
 jr nc,.reset
 ld (ix+E_FRAME),1
 cp 80
 ret nz
 ; spit three shots away from the wall
 ld a,(ix+E_TYPE)
 cp ET_MANDC
 ld a,48                 ; up
 jr nz,.f
 ld a,16                 ; down
.f:
 ld (tmp4),a
 sub 6
 call fire_angle_ph
 ld a,(tmp4)
 call fire_angle_ph
 ld a,(tmp4)
 add a,6
 jp fire_angle_ph
.reset:
 ld (ix+E_T),0
.shut:
 ld (ix+E_FRAME),0
 ret

eu_vamp:
 ld a,(ix+E_T)
 add a,a
 add a,a
 add a,a
 call sin_amp
 add a,(ix+E_YB)
 ld (ix+E_Y),a
 ret

eu_larva:
 ld a,(ix+E_STATE)
 or a
 jr nz,.jump
 ld (ix+E_FRAME),0
 ld a,(ix+E_X)
 sub 40
 jr c,.go
 ld b,a
 ld a,(p_x)
 add a,24
 cp b
 ret c
.go:
 ; leap out
 ld (ix+E_STATE),1
 res EF_GROUND,(ix+E_FLAGS)
 ld hl,$FE80
 call set_vx
 ld hl,$FD00
 ld a,(ix+E_TYPE)
 cp ET_LARVAC
 jr nz,.v
 ld hl,$0300
.v:
 call set_vy
 ld a,SFX_WARN
 jp snd_sfx
.jump:
 ld a,(frame_cnt)
 rrca
 rrca
 and 1
 ld (ix+E_FRAME),a
 ld l,(ix+E_VYF)
 ld h,(ix+E_VY)
 ld de,$0014
 ld a,(ix+E_TYPE)
 cp ET_LARVAC
 jr nz,.g
 ld de,$FFEC
.g:
 add hl,de
 jp set_vy

eu_stala:
 ld a,(ix+E_STATE)
 or a
 jr z,.wait
 dec a
 jr z,.shake
 ; falling
 ld l,(ix+E_VYF)
 ld h,(ix+E_VY)
 ld de,$0018
 add hl,de
 ld a,h
 cp 4
 jr c,.ok
 ld hl,$0400
.ok:
 jp set_vy
.wait:
 ld a,(p_x)
 add a,28
 sub (ix+E_X)
 jr nc,.p
 neg
.p:
 cp 30
 ret nc
 ld (ix+E_STATE),1
 ld (ix+E_T),0
 ld (ix+E_FRAME),1
 ld a,SFX_WARN
 jp snd_sfx
.shake:
 ld a,(ix+E_T)
 and 2
 ld a,(ix+E_X)
 jr z,.s1
 inc a
 inc a
 jr .s2
.s1:
 dec a
 dec a
.s2:
 ld (ix+E_X),a
 ld a,(ix+E_T)
 cp 24
 ret c
 ld (ix+E_STATE),2
 res EF_GROUND,(ix+E_FLAGS)
 ret

eu_ovulo:
 ld a,(ix+E_T)
 add a,a
 add a,a
 ld (ix+E_P0),6
 call sin_amp
 add a,(ix+E_YB)
 ld (ix+E_Y),a
 ld a,(ix+E_T)
 cp 90
 ret nz
 jp enemy_fire_aimed

eu_hijo:
 ld l,(ix+E_VYF)
 ld h,(ix+E_VY)
 ld de,$000C
 add hl,de
 jp set_vy

eu_capu:
 ld a,(ix+E_T)
 cp 70
 jr c,.shut
 cp 120
 jr nc,.reset
 ld (ix+E_FRAME),1
 cp 90
 jr z,.spit
 cp 100
 ret nz
.spit:
 call enemy_aim
 ld e,a
 ld a,(phase)
 cp 4
 ld a,e
 jp nc,fire_angle_fast
 jp fire_angle_slow
.reset:
 ld (ix+E_T),0
.shut:
 ld (ix+E_FRAME),0
 ret

eu_nube:
 ld a,(ix+E_STATE)
 or a
 jr nz,.back
 ld a,(p_x)
 sub 8
 jr c,.turn
 cp (ix+E_X)
 ret c
.turn:
 ld (ix+E_STATE),1
 ret
.back:
 ; curve back toward the ship from behind
 ld l,(ix+E_VXF)
 ld h,(ix+E_VX)
 ld de,$0008
 add hl,de
 ld a,h
 cp 2
 jr c,.ok
 bit 7,a
 jr nz,.ok
 ld hl,$0200
.ok:
 call set_vx
 jp eu_sonda

eu_sombra:
 ret

eu_rayo:
 ld a,(ix+E_T)
 cp 1
 jr nz,.n1
 ld a,SFX_WARN
 call snd_sfx
 ld a,(ix+E_T)
.n1:
 cp 64
 jr c,.tele
 jr nz,.n2
 ld a,SFX_THUNDER
 call snd_sfx
 ld a,(ix+E_T)
.n2:
 cp 88
 jr nc,.end
 ; strike: lethal column
 ld (ix+E_STATE),1
 ld a,(p_state)
 or a
 ret nz
 ld a,(p_x)
 add a,12
 sub (ix+E_X)
 jr nc,.p
 neg
.p:
 cp 7
 ret nc
 jp player_hit
.tele:
 ld (ix+E_STATE),0
 ret
.end:
 ld (ix+E_TYPE),0
 ret

; ---------------------------------------------------------------------
; enemy fire
; ---------------------------------------------------------------------
; angle (0..63) from enemy ix centre to the player -> a
enemy_aim:
 ld a,(ix+E_X)
 add a,6
 ld b,a
 ld a,(ix+E_Y)
 add a,6
 ld c,a
; b = x, c = y -> a = angle to the player
aim_from:
 ld a,(p_x)
 add a,12
 srl a
 ld l,a
 ld a,b
 srl a
 ld h,a
 ld a,l
 sub h
 ld d,a                  ; dx/2 signed
 ld a,(p_y)
 add a,8
 srl a
 ld l,a
 ld a,c
 srl a
 ld h,a
 ld a,l
 sub h
 ld e,a                  ; dy/2 signed
 ; quadrant flags in c: bit0 dx<0, bit1 dy<0
 ld c,0
 ld a,d
 bit 7,a
 jr z,.ax
 neg
 set 0,c
.ax:
 ld d,a                  ; |dx|
 ld a,e
 bit 7,a
 jr z,.ay
 neg
 set 1,c
.ay:
 ld e,a                  ; |dy|
 ; t = 0..16 inside the quadrant
 ld a,d
 cp e
 jr c,.steep
 ; |dy|*8 / |dx|
 ld a,d
 or a
 jr z,.zero
 ld l,e
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 ld e,d
 call div_small
 jr .quad
.zero:
 xor a
 jr .quad
.steep:
 ld l,d
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 call div_small          ; |dx|*8/|dy| (e = |dy|)
 neg
 add a,16
.quad:
 ld b,a
 ld a,c
 or a
 ld a,b
 jr z,.q
 ld a,c
 cp 1
 jr nz,.q2
 ld a,32
 sub b
 jr .q
.q2:
 cp 3
 jr nz,.q3
 ld a,32
 add a,b
 jr .q
.q3:
 ld a,64
 sub b
.q:
 and 63
 ret

; hl / e (small quotient, max ~16) -> a
div_small:
 ld d,0
 xor a
.l:
 or a
 sbc hl,de
 ret c
 inc a
 cp 16
 ret z
 jr .l

enemy_fire_aimed:
 call enemy_aim
fire_angle_ph:           ; speed by phase
 ld e,a
 ld a,(phase)
 cp 2
 ld a,e
 jr nc,fire_angle_med
; a = angle, origin enemy ix (or b,c preset via fire_at_*)
fire_angle_slow:
 ld hl,vel_slow
 jr fire_angle
fire_angle_med:
 ld hl,vel_med
 jr fire_angle
fire_angle_fast:
 ld hl,vel_fast
fire_angle:
 and 63
 add a,a
 ld e,a
 ld d,0
 add hl,de
 ld d,(hl)               ; vx
 inc hl
 ld e,(hl)               ; vy
 ld a,(ix+E_X)
 add a,4
 ld b,a
 ld a,(ix+E_Y)
 add a,4
 ld c,a
 ld a,(ix+E_SHAPE)
 cp 1
 jr nz,spawn_ebul
 ld a,c
 add a,8
 ld c,a
; b = x, c = y, d = vx, e = vy (4.4) ; uses EB_A tile
spawn_ebul:
 ld a,(p_state)
 cp PS_WARP
 ret z
 push ix
 ld ix,ebul
 ld a,MAX_EB
.f:
 ex af,af'
 ld a,(ix+EB_TILE)
 or a
 jr z,.got
 push de
 ld de,EB_SIZE
 add ix,de
 pop de
 ex af,af'
 dec a
 jr nz,.f
 pop ix
 ret
.got:
 ld a,(phase)
 and 1
 ld a,SPR_EB_A
 jr z,.t
 ld a,SPR_EB_B
.t:
 ld (ix+EB_TILE),a
 ld (ix+EB_X),b
 ld (ix+EB_Y),c
 ld (ix+EB_XF),0
 ld (ix+EB_YF),0
 ld (ix+EB_VX),d
 ld (ix+EB_VY),e
 ld (ix+EB_FL),0
 pop ix
 ret

; boss / generic: b = x, c = y, a = angle, hl = velocity table
fire_from:
 and 63
 add a,a
 ld e,a
 ld d,0
 add hl,de
 ld d,(hl)
 inc hl
 ld e,(hl)
 call spawn_ebul
 ret

; ---------------------------------------------------------------------
ebul_update:
 ld ix,ebul
 ld b,MAX_EB
.l:
 push bc
 ld a,(ix+EB_TILE)
 or a
 call nz,ebul_one
 pop bc
 ld de,EB_SIZE
 add ix,de
 djnz .l
 ret

ebul_one:
 ; x += vx (4.4)
 ld a,(ix+EB_VX)
 ld e,a
 add a,a
 add a,a
 add a,a
 add a,a
 ld b,a
 ld a,e
 sra a
 sra a
 sra a
 sra a
 ld d,a
 ld a,(ix+EB_XF)
 add a,b
 ld (ix+EB_XF),a
 ld a,(ix+EB_X)
 adc a,d
 cp 4
 jr c,.kill
 cp 251
 jr nc,.kill
 ld (ix+EB_X),a
 ld a,(ix+EB_VY)
 ld e,a
 add a,a
 add a,a
 add a,a
 add a,a
 ld b,a
 ld a,e
 sra a
 sra a
 sra a
 sra a
 ld d,a
 ld a,(ix+EB_YF)
 add a,b
 ld (ix+EB_YF),a
 ld a,(ix+EB_Y)
 adc a,d
 cp 14
 jr c,.kill
 cp 190
 jr nc,.kill
 ld (ix+EB_Y),a
 ; walls stop bullets
 ld a,(frame_cnt)
 and 1
 jr nz,.np
 ld a,(ix+EB_X)
 add a,4
 ld b,a
 ld a,(ix+EB_Y)
 add a,4
 ld c,a
 call solid_at
 jr nz,.kill
.np:
 ; player
 ld a,(p_state)
 or a
 ret nz
 ld a,(p_x)
 add a,12
 sub (ix+EB_X)
 sub 4
 jr nc,.dx
 neg
.dx:
 cp 6
 ret nc
 ld a,(p_y)
 add a,8
 sub (ix+EB_Y)
 sub 4
 jr nc,.dy
 neg
.dy:
 cp 5
 ret nc
 ld (ix+EB_TILE),0
 jp player_hit
.kill:
 ld (ix+EB_TILE),0
 ret

clear_ebul:
 ld hl,ebul
 ld b,MAX_EB*EB_SIZE
 xor a
.l:
 ld (hl),a
 inc hl
 djnz .l
 ret
