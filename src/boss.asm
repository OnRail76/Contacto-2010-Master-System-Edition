; =====================================================================
;  boss.asm - the five guardians
;  Bosses are background tiles in their own scroll bands (they can sway
;  horizontally without moving the scenery). Weak points / glows are sprites.
; =====================================================================

; per boss: body rect (x,y,w,h relative), total hp, number of weak points
boss_data:
 db 6,0,56,128, 120,1     ; 1 MOAI
 db 4,14,128,60, 160,3    ; 2 ODISEA II
 db 56,16,32,44, 140,1    ; 3 MURCIELAGO
 db 12,16,84,92, 120,1    ; 4 HIJO DE LAS ESTRELLAS
 db 8,0,72,88, 180,3      ; 5 FANTASMA DE JUPITER
; weak point positions (x,y) x4 per boss
boss_wp:
 db 24,8, 0,0, 0,0, 0,0
 db 86,3, 66,36, 116,36, 8,38
 db 64,40, 0,0, 0,0, 0,0
 db 36,34, 0,0, 0,0, 0,0
 db 22,6, 56,30, 66,62, 24,34
boss_wphp:
 db 60,0,0,0
 db 20,20,20,40
 db 70,0,0,0
 db 60,0,0,0
 db 15,15,15,45

; ---------------------------------------------------------------------
boss_init:
 ; clear enemies, waves, bullets
 ld hl,enemies
 ld de,enemies+1
 ld bc,ENT_SIZE*MAX_ENEMY-1
 ld (hl),0
 ldir
 ld hl,waves
 ld b,WV_SIZE*MAX_WAVE
 xor a
.cw:
 ld (hl),a
 inc hl
 djnz .cw
 call clear_ebul
 ; geometry
 ld a,(PH_BW)
 ld (b_w),a
 ld a,(PH_BH)
 ld (b_h),a
 ld a,(PH_BROW)
 ld (b_row0),a
 add a,a
 add a,a
 add a,a
 ld (b_y),a
 ; base scroll = current value of band 2 (always a boss band, stars there)
 ld a,(band_sx+2)
 ld (b_regbase),a
 ld (b_reg),a
 ld c,a
 ld a,(PH_BX)
 sub c
 and $F8
 ld b,a
 rrca
 rrca
 rrca
 ld (b_col0),a
 ld a,b
 add a,c
 add a,8
 ld (b_xbase),a
 ld (b_x),a
 xor a
 ld (b_sway),a
 ; boss bands switch to the boss scroll
 ld a,(boss_bands)
 ld hl,band_mode
 ld b,6
.bm:
 rrca
 jr nc,.nb
 ld (hl),4
.nb:
 inc hl
 djnz .bm
 ; boss palette: keep targets, start black
 ld hl,pal_buf+8
 ld de,b_pal
 ld bc,8
 ldir
 xor a
 ld (b_fade),a
 call boss_pal_apply
 ; stats
 ld a,(phase)
 ld e,a
 add a,a
 add a,e
 add a,a                 ; *6
 ld e,a
 ld d,0
 ld hl,boss_data+4
 add hl,de
 ld a,(hl)
 ld (b_hp),a
 ld (b_maxhp),a
 inc hl
 ld a,(hl)
 ld (b_wpn),a
 ld a,(phase)
 add a,a
 add a,a
 ld e,a
 ld d,0
 ld hl,boss_wp
 add hl,de
 add hl,de
 ld de,b_wpx
 ld b,4
.wp:
 ld a,(hl)
 ld (de),a
 inc hl
 ld a,(hl)
 push hl
 ld hl,4
 add hl,de
 ld (hl),a
 pop hl
 inc hl
 inc de
 djnz .wp
 ld a,(phase)
 add a,a
 add a,a
 ld e,a
 ld d,0
 ld hl,boss_wphp
 add hl,de
 ld de,b_wphp
 ld bc,4
 ldir
 xor a
 ld (b_state),a
 ld (b_sub),a
 ld (b_open),a
 ld (b_flash),a
 ld (b_count),a
 ld (b_waves),a
 ld (b_dead),a
 ld (b_t2),a
 ld (b_lit),a
 ld a,1
 ld (b_vis),a
 ld hl,0
 ld (b_timer),hl
 ; draw the boss into the name table over the next frames
 ld a,1
 ld (vjob),a
 xor a
 ld (vjob_row),a
 ld hl,hud_dirty
 set 3,(hl)
 ret

; write b_pal faded by b_fade into pal_buf[8..15]
boss_pal_apply:
 ld a,(fade_level)
 push af
 ld a,(b_fade)
 ld (fade_level),a
 ld hl,b_pal
 ld de,pal_buf+8
 ld b,8
.l:
 ld a,(hl)
 call fade_col
 ld (de),a
 inc hl
 inc de
 djnz .l
 pop af
 ld (fade_level),a
 ld a,1
 ld (pal_dirty),a
 ret

; ---------------------------------------------------------------------
; VRAM job (in vblank): draw (1) / erase (2) the boss, 4 rows per frame
; ---------------------------------------------------------------------
vjob_run:
 ld a,(vjob)
 or a
 ret z
 ld b,4
.r:
 push bc
 call vjob_row1
 pop bc
 ld a,(vjob)
 or a
 ret z
 djnz .r
 ret

vjob_row1:
 ld a,(vjob_row)
 ld c,a
 ld a,(b_h)
 cp c
 jr nz,.go
 xor a
 ld (vjob),a
 ret
.go:
 ; source: bmap + row*w*2
 ld a,(b_w)
 ld e,a
 ld d,0
 ld hl,0
 ld b,c
 inc b
 jr .m1
.m:
 add hl,de
.m1:
 djnz .m
 add hl,hl
 ld de,(PH_BMAP)
 add hl,de
 ld (tmp_src),hl
 ; screen row
 ld a,(b_row0)
 add a,c
 ld (tmp2),a
 ld a,(b_col0)
 ld (tmp3),a
 ld a,(b_w)
 ld (tmp4),a
.cell:
 ; vram address of (row, col)
 ld a,(tmp2)
 ld b,a
 ld a,(tmp3)
 and 31
 ld c,a
 call name_addr
 call vdp_waddr
 ld hl,(tmp_src)
 ld e,(hl)
 inc hl
 ld d,(hl)
 inc hl
 ld (tmp_src),hl
 ld a,(vjob)
 cp 2
 jr z,.erase
 ld a,d
 and e
 inc a
 jr nz,.put
.erase:
 ld a,d
 and e
 inc a
 jr z,.skipw            ; erase only boss cells
 ; backdrop word for (row-2, col)
 ld a,(tmp2)
 sub 2
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 ld a,(tmp3)
 and 31
 ld e,a
 ld d,0
 add hl,de
 add hl,hl
 ld de,(PH_BACKDROP)
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
.put:
 ld a,e
 out (VDP_DATA),a
 ld a,d
 out (VDP_DATA),a
.skipw:
 ld hl,tmp3
 inc (hl)
 ld hl,tmp4
 dec (hl)
 jr nz,.cell
 ld hl,vjob_row
 inc (hl)
 ret

tmp_src equ title_t

; ---------------------------------------------------------------------
boss_update:
 ld a,(stage_state)
 cp 2
 jr z,boss_fight
 cp 3
 jp z,boss_dying
 ret

boss_fight:
 ld hl,(b_timer)
 inc hl
 ld (b_timer),hl
 ld a,(b_flash)
 or a
 jr z,.nf
 dec a
 ld (b_flash),a
.nf:
 ; position from sway
 ld a,(b_sway)
 ld b,a
 ld a,(b_regbase)
 add a,b
 ld (b_reg),a
 ld a,(b_xbase)
 add a,b
 ld (b_x),a
 ; appearing?
 ld a,(b_state)
 or a
 jr nz,.fight
 ld a,(vjob)
 or a
 ret nz                  ; still drawing
 ld a,(b_timer)
 and 7
 ret nz
 ld a,(b_fade)
 inc a
 ld (b_fade),a
 call boss_pal_apply
 ld a,(b_fade)
 cp 3
 ret c
 ld a,1
 ld (b_state),a
 ld hl,0
 ld (b_timer),hl
 ld a,MUS_BOSS
 ld b,a
 ld a,(phase)
 cp 4
 ld a,b
 jr c,.m
 ld a,MUS_FINAL
.m:
 jp snd_play_music
.fight:
 ; every 128 frames, a rotating burst from the boss centre
 ld a,(b_timer)
 and 127
 jr nz,.nb
 ld a,(phase)
 ld e,a
 ld d,0
 ld hl,spiral_step
 add hl,de
 ld a,(hl)
 ld (tmp5),a
 ld hl,spiral_cnt
 add hl,de
 ld d,(hl)
 ld a,(tmp5)
 ld e,a
 ld a,(b_x)
 add a,28
 ld b,a
 ld a,(b_y)
 add a,60
 ld c,a
 call boss_spiral
.nb:
 ld a,(phase)
 ld hl,boss_handlers
 call jump_table
 ; contact with the body
 ld a,(b_vis)
 or a
 ret z
 ld a,(p_state)
 or a
 ret nz
 call body_rect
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
 call hit_test
 ret nc
 jp player_hit

boss_handlers:
 dw boss_moai, boss_odisea, boss_bat, boss_baby, boss_ghost

; body rect -> b,c,d,e (sprite coords)
body_rect:
 ld a,(phase)
 ld e,a
 add a,a
 add a,e
 add a,a
 ld e,a
 ld d,0
 ld hl,boss_data
 add hl,de
 ld a,(b_x)
 add a,(hl)
 ld b,a
 inc hl
 ld a,(b_y)
 add a,(hl)
 ld c,a
 inc hl
 ld d,(hl)
 inc hl
 ld e,(hl)
 ret

; weak point i (a) -> b,c = sprite position
wp_pos:
 ld e,a
 ld d,0
 ld hl,b_wpx
 add hl,de
 ld a,(b_x)
 add a,(hl)
 ld b,a
 ld hl,b_wpy
 add hl,de
 ld a,(b_y)
 add a,(hl)
 ld c,a
 ret

; ---------------------------------------------------------------------
; player shot vs boss (hb_* = shot box, ix = shot) -> carry if consumed
; ---------------------------------------------------------------------
shot_vs_boss:
 ld a,(stage_state)
 cp 2
 jr nz,.no
 ld a,(b_state)
 or a
 jr z,.no
 ld a,(b_vis)
 or a
 jr z,.no
 ; the whole body is hittable: any shot that touches it hurts the boss
 call body_rect
 call hit_test
 jr nc,.no
 ld a,(ix+SH_X)
 ld b,a
 ld a,(ix+SH_Y)
 ld c,a
 call spawn_spark
 ld a,(ix+SH_DMG)
 ld (ix+SH_TYPE),0
 call boss_hurt
 scf
 ret
.no:
 or a
 ret

; a = damage -> b_hp (resistance: every boss has a large pool and no weak windows)
boss_hurt:
 ld c,a
 ld a,(b_hp)
 sub c
 jr nc,.q
 xor a
.q:
 ld (b_hp),a
 ld a,4
 ld (b_flash),a
 ld hl,hud_dirty
 set 3,(hl)
 ld a,SFX_BOSSHIT
 call snd_sfx
 ld a,(b_hp)
 or a
 ret nz
 jp boss_die

boss_die:
 ld a,3
 ld (stage_state),a
 ld hl,240
 ld (stage_timer),hl
 xor a
 ld (b_open),a
 call clear_ebul
 ld hl,enemies
 ld de,enemies+1
 ld bc,ENT_SIZE*MAX_ENEMY-1
 ld (hl),0
 ldir
 call snd_stop_music
 ld a,SFX_BIGBOOM
 call snd_sfx
 ld de,$2000             ; 20000 points
 call add_score
 ld a,(dead_count)
 or a
 ret nz
 ld de,$1000             ; flawless bonus 10000
 jp add_score

boss_dying:
 ld hl,(stage_timer)
 ld a,l
 cp 40
 jr c,.fade
 ; explosions all over the body
 and 3
 ret nz
 ld a,l
 and 15
 jr nz,.nb
 ld a,SFX_BIGBOOM
 call snd_sfx
.nb:
 ; flash
 ld a,(stage_timer)
 and 4
 ld a,3
 jr z,.fl
 ld a,2
.fl:
 ld (b_fade),a
 call boss_pal_apply
 call body_rect
 call rand
 and 63
 cp d
 jr c,.x
 srl a
.x:
 add a,b
 sub 8
 ld b,a
 call rand
 and 127
.y:
 cp e
 jr c,.y2
 srl a
 jr .y
.y2:
 add a,c
 sub 8
 ld c,a
 jp spawn_expl
.fade:
 cp 39
 jr nz,.f2
 ld a,2
 ld (b_fade),a
 call boss_pal_apply
 ret
.f2:
 cp 30
 jr nz,.f3
 ld a,1
 ld (b_fade),a
 jp boss_pal_apply
.f3:
 cp 20
 jr nz,.f4
 xor a
 ld (b_fade),a
 call boss_pal_apply
 ld a,2                  ; erase the tiles (now invisible)
 ld (vjob),a
 xor a
 ld (vjob_row),a
 ret
.f4:
 ret

; ---------------------------------------------------------------------
; helpers for patterns
; ---------------------------------------------------------------------
; fire from weak point / point (b,c) aimed at player, hl = vel table
boss_aimed:
 push hl
 push bc
 call aim_from
 pop bc
 pop hl
 jp fire_from

; ring of 8 / 12 bullets: b,c origin, a = start angle, d = count, e = step
boss_ring:
 ld (tmp2),a
.l:
 push de
 push bc
 ld a,(tmp2)
 ld hl,vel_slow
 call fire_from
 pop bc
 pop de
 ld a,(tmp2)
 add a,e
 ld (tmp2),a
 dec d
 jr nz,.l
 ret

; rotating burst (new pattern for every boss): b,c origin, d = count, e = step,
; the start angle turns with b_timer so each volley is rotated relative to the last
boss_spiral:
 ld a,(b_timer)
 add a,a
 ld (tmp2),a
.l:
 push de
 push bc
 ld a,(phase)
 cp 2
 ld hl,vel_slow
 jr c,.v
 cp 4
 ld hl,vel_med
 jr c,.v
 ld hl,vel_fast
.v:
 ld a,(tmp2)
 call fire_from
 pop bc
 pop de
 ld a,(tmp2)
 add a,e
 ld (tmp2),a
 dec d
 jr nz,.l
 ret

; cadence 128 frames; bullets per burst and angle step by phase (step*count = 64)
spiral_cnt:  db 6, 8, 5, 6, 8
spiral_step: db 10, 8, 12, 10, 8

; sway = (sin(t*k) >> s) - offset ; a = angle, (tmp1) shift, (tmp3) offset
sway_set:
 ; phases 2..4 (bat, boss 4, boss 5) stay still: no sway
 ld a,(phase)
 cp 2
 jr c,.sw
 xor a
 ld (b_sway),a
 ret
.sw:
 rrca
 rrca
 and 63
 ld e,a
 ld d,0
 ld hl,sin64
 add hl,de
 ld a,(hl)
 ld b,a
 ld a,(tmp1)
 ld c,a
 ld a,b
.s:
 sra a
 dec c
 jr nz,.s
 ld b,a
 ld a,(tmp3)
 neg
 add a,b
 ld (b_sway),a
 ret

; spawn minion: a = type, b = x, c = y
boss_minion:
 push bc
 ld e,a
 ld a,c
 ld (tmp4),a
 xor a
 ld (spawn_cap),a
 ld a,20
 ld (spawn_par),a
 ld a,e
 call spawn_enemy
 pop bc
 ret c
 ld (ix+E_X),b
 ret

; ---------------------------------------------------------------------
; 1 - MONOLITO MOAI: eyes -> mouth wave (x3) -> cracks exposed
; ---------------------------------------------------------------------
boss_moai:
 ; lava cracks light up as the stone weakens
 ld a,(b_hp)
 cp 80
 jr nc,.c2
 ld hl,b_pal+6
 ld b,$07
 cp 40
 jr nc,.c1
 inc hl
 ld b,$03
.c1:
 ld a,(hl)
 cp b
 jr z,.c2
 ld (hl),b
 ld a,SFX_CRACK
 call snd_sfx
 call boss_pal_apply
.c2:
 ld a,(b_timer)
 ld (tmp4),a
 ld a,3
 ld (tmp1),a
 ld a,16
 ld (tmp3),a
 ld a,(tmp4)
 call sway_set
 ld hl,b_t2
 inc (hl)
 ld a,(b_sub)
 or a
 jr z,.idle
 dec a
 jr z,.eyes
 dec a
 jr z,.mouth
 ; open
 ld a,1
 ld (b_open),a
 ld a,(hl)
 cp 170
 ret c
 xor a
 ld (b_open),a
 ld (b_waves),a
 ld (hl),a
 ld a,1
 ld (b_sub),a
 ret
.idle:
 ld a,(hl)
 cp 60
 ret c
 ld (hl),0
 ld a,1
 ld (b_sub),a
 ld a,SFX_WARN
 jp snd_sfx
.eyes:
 ld a,(hl)
 cp 40
 ret c
 cp 70
 jr nc,.enext
 and 7
 ret nz
 ld a,(b_x)
 add a,22
 ld b,a
 ld a,(b_y)
 add a,40
 ld c,a
 ld hl,vel_med
 call boss_aimed
 ld a,(b_x)
 add a,42
 ld b,a
 ld a,(b_y)
 add a,40
 ld c,a
 ld hl,vel_med
 jp boss_aimed
.enext:
 ld (hl),0
 ld a,2
 ld (b_sub),a
 ld a,SFX_WARN
 jp snd_sfx
.mouth:
 ld a,(hl)
 cp 36
 ret nz
 ld (hl),0
 ld a,(b_x)
 add a,30
 ld b,a
 ld a,(b_y)
 add a,88
 ld c,a
 ld a,(b_waves)
 and 1
 add a,a
 add a,20
 ld de,$0904
 call boss_ring
 ld hl,b_waves
 inc (hl)
 ld a,(hl)
 cp 3
 ld a,1
 jr c,.mm
 ld a,3
 ld (b_sub),a
 ld a,SFX_OPEN
 jp snd_sfx
.mm:
 ld (b_sub),a
 ret

; ---------------------------------------------------------------------
; 2 - ODISEA II ASIMILADA: three infected nodes, then the reactor
; ---------------------------------------------------------------------
boss_odisea:
 ld a,(b_sub)
 or a
 jr nz,.core
 ld a,7
 ld (b_open),a           ; nodes 0,1,2
 ; all nodes gone?
 ld a,(b_wphp)
 ld b,a
 ld a,(b_wphp+1)
 or b
 ld b,a
 ld a,(b_wphp+2)
 or b
 jr nz,.nodes
 ld a,1
 ld (b_sub),a
 ld a,8
 ld (b_open),a
 ld a,SFX_OPEN
 jp snd_sfx
.nodes:
 ld a,(b_timer)
 and 63
 ld b,a
 xor a
.nl:
 push af
 ld e,a
 ld d,0
 ld hl,b_wphp
 add hl,de
 ld a,(hl)
 or a
 jr z,.nn
 pop af
 push af
 add a,a
 add a,a
 add a,a
 add a,a
 add a,a                 ; stagger 0/32/64
 and 63
 cp b
 jr nz,.nn
 pop af
 push af
 push bc
 call wp_pos
 ld a,b
 add a,4
 ld b,a
 ld a,c
 add a,4
 ld c,a
 ld hl,vel_med
 call boss_aimed
 pop bc
.nn:
 pop af
 inc a
 cp 3
 jr c,.nl
 ; antenna sweep every 256 frames
 ld a,(b_timer)
 or a
 ret nz
 ld a,(b_x)
 add a,64
 ld b,a
 ld a,(b_y)
 ld c,a
 ld a,20
 ld de,$0603
 jp boss_ring
.core:
 ; reactor: rotating double spiral + parasites
 ld a,(b_timer)
 and 7
 jr nz,.np
 ld a,3
 call wp_pos
 ld a,b
 add a,4
 ld b,a
 ld a,c
 add a,4
 ld c,a
 ld hl,b_angle
 ld a,(hl)
 add a,5
 ld (hl),a
 push bc
 ld hl,vel_slow
 call fire_from
 pop bc
 ld a,(b_angle)
 add a,32
 ld hl,vel_slow
 call fire_from
.np:
 ld a,(b_timer)
 cp 128
 ret nz
 ld a,(b_x)
 add a,40
 ld b,a
 ld a,(b_y)
 add a,20
 ld c,a
 ld a,ET_PARA
 jp boss_minion

; ---------------------------------------------------------------------
; 3 - MURCIELAGO ESPACIAL: swoops, wing fans, brood, red pulse
; ---------------------------------------------------------------------
boss_bat:
 ld a,1
 ld (b_open),a
 ld a,(b_timer)
 add a,a
 ld (tmp4),a
 ld a,2
 ld (tmp1),a
 ld a,32
 ld (tmp3),a
 ld a,(tmp4)
 call sway_set
 ld hl,b_t2
 inc (hl)
 ld a,(b_sub)
 or a
 jr z,.hover
 dec a
 jr z,.wings
 dec a
 jr z,.brood
 ; red pulse: two rings
 ld a,(hl)
 cp 20
 jr z,.ring
 cp 50
 jr z,.ring
 cp 90
 ret c
 ld (hl),0
 xor a
 ld (b_sub),a
 ret
.ring:
 xor a
 call wp_pos
 ld a,b
 add a,4
 ld b,a
 ld a,c
 add a,4
 ld c,a
 ld a,(b_t2)
 ld de,$0C05
 jp boss_ring
.hover:
 ld a,(hl)
 and 31
 cp 16
 jr nz,.h2
 xor a
 call wp_pos
 ld hl,vel_med
 call boss_aimed
.h2:
 ld a,(b_t2)
 cp 120
 ret c
 ld (hl),0
 ld a,1
 ld (b_sub),a
 ld a,SFX_WARN
 jp snd_sfx
.wings:
 ld a,(hl)
 cp 30
 ret nz
 ld (hl),0
 ld a,2
 ld (b_sub),a
 ld a,(b_x)
 add a,10
 ld b,a
 ld a,(b_y)
 add a,30
 ld c,a
 ld a,8
 ld de,$0505
 push bc
 call boss_ring
 pop bc
 ld a,(b_x)
 add a,124
 ld b,a
 ld a,24
 ld de,$0505
 jp boss_ring
.brood:
 ld a,(hl)
 and 15
 ret nz
 ld a,(hl)
 cp 64
 jr nc,.bend
 ld a,(b_x)
 add a,60
 ld b,a
 ld a,(b_y)
 add a,24
 ld c,a
 ld a,ET_VAMP
 jp boss_minion
.bend:
 ld (hl),0
 ld a,3
 ld (b_sub),a
 ld a,SFX_WARN
 jp snd_sfx

; ---------------------------------------------------------------------
; 4 - HIJO DE LAS ESTRELLAS: hands, pupils, silence, the eye opens
; ---------------------------------------------------------------------
boss_baby:
 ld a,(b_timer)
 ld (tmp4),a
 ld a,4
 ld (tmp1),a
 ld a,8
 ld (tmp3),a
 ld a,(tmp4)
 call sway_set
 ld hl,b_t2
 inc (hl)
 ld a,(b_sub)
 or a
 jp z,.hands
 dec a
 jp z,.pupils
 dec a
 jp z,.silence
 ; eye open
 ld a,1
 ld (b_open),a
 ld a,(hl)
 cp 130
 ret c
 xor a
 ld (b_open),a
 ld (hl),a
 ld (b_sub),a
 ld a,1
 ld (snd_mus_on),a
 ret
.hands:
 ld a,(hl)
 cp 20
 jr nz,.h1
 ld a,(b_x)
 add a,4
 ld b,a
 ld a,(b_y)
 add a,30
 ld c,a
 ld a,ET_HIJO
 call boss_minion
 ld a,(b_x)
 add a,60
 ld b,a
 ld a,(b_y)
 add a,90
 ld c,a
 ld a,ET_HIJO
 jp boss_minion
.h1:
 cp 50
 jr nz,.h2
 ld a,(b_x)
 add a,45
 ld b,a
 ld a,(b_y)
 add a,58
 ld c,a
 ld a,2
 ld de,$0A06
 jp boss_ring
.h2:
 cp 90
 ret c
 ld (hl),0
 ld a,1
 ld (b_sub),a
 ret
.pupils:
 ld a,(hl)
 and 15
 ret nz
 ld a,(hl)
 cp 96
 jr nc,.pend
 ld a,(b_x)
 add a,30
 ld b,a
 ld a,(b_y)
 add a,42
 ld c,a
 ld hl,vel_fast
 call boss_aimed
 ld a,(b_x)
 add a,62
 ld b,a
 ld a,(b_y)
 add a,42
 ld c,a
 ld hl,vel_fast
 jp boss_aimed
.pend:
 ld (hl),0
 ld a,2
 ld (b_sub),a            ; the music keeps playing through the eye phase
 ret
.silence:
 ld a,(hl)
 cp 50
 ret c
 ld (hl),0
 ld a,3
 ld (b_sub),a
 ld a,SFX_OPEN
 jp snd_sfx

; ---------------------------------------------------------------------
; 5 - FANTASMA DE JUPITER: presence/intangible, three anchors, the heart
; ---------------------------------------------------------------------
boss_ghost:
 ld a,(b_timer)
 ld (tmp4),a
 ld a,3
 ld (tmp1),a
 ld a,20
 ld (tmp3),a
 ld a,(tmp4)
 call sway_set
 ; presence cycle: 256 frames, intangible during 192..255
 ld a,(b_timer)
 cp 192
 jr c,.present
 ld a,(b_vis)
 or a
 jr z,.int
 xor a
 ld (b_vis),a
 ld a,1
 ld (b_fade),a
 call boss_pal_apply
 ld a,SFX_STATIC
 call snd_sfx
.int:
 ld a,(b_timer)
 cp 224
 ret nz
 ; lightning while intangible
 call rand
 and 127
 add a,40
 ld (spawn_par),a
 ld a,16
 ld (tmp4),a
 xor a
 ld (spawn_cap),a
 ld a,ET_RAYO
 jp spawn_enemy
.present:
 ld a,(b_vis)
 or a
 jr nz,.p1
 inc a
 ld (b_vis),a
 ld a,3
 ld (b_fade),a
 call boss_pal_apply
.p1:
 ; anchors lit one at a time; when all gone, the heart (wp 3)
 ld a,(b_wphp)
 ld b,a
 ld a,(b_wphp+1)
 or b
 ld b,a
 ld a,(b_wphp+2)
 or b
 jr nz,.anch
 ld a,8
 ld (b_open),a
 jr .att
.anch:
 ld a,(b_timer)
 and 63
 jr nz,.keep
 ld hl,b_lit
.nx:
 ld a,(hl)
 inc a
 cp 3
 jr c,.n3
 xor a
.n3:
 ld (hl),a
 ld e,a
 ld d,0
 push hl
 ld hl,b_wphp
 add hl,de
 ld a,(hl)
 pop hl
 or a
 jr z,.nx
.keep:
 ld a,(b_lit)
 ld b,a
 inc b
 ld a,$80
.sh:
 rlca
 djnz .sh
 ld (b_open),a
.att:
 ; attacks: spiral from the eye + mist clouds
 ld a,(b_timer)
 and 31
 jr nz,.mist
 ld a,(b_x)
 add a,36
 ld b,a
 ld a,(b_y)
 add a,14
 ld c,a
 ld hl,b_angle
 ld a,(hl)
 add a,7
 ld (hl),a
 ld hl,vel_slow
 call fire_from
.mist:
 ld a,(b_timer)
 cp 100
 ret nz
 ld a,(b_x)
 add a,20
 ld b,a
 ld a,(b_y)
 add a,40
 ld c,a
 ld a,ET_NUBE
 jp boss_minion

; ---------------------------------------------------------------------
; boss sprites: weak points (blinking cores), Moai eye / mouth glows
; ---------------------------------------------------------------------
draw_boss_sprites:
 ld a,(stage_state)
 cp 2
 ret nz
 ld a,(b_state)
 or a
 ret z
 ; telegraph glows for the Moai
 ld a,(phase)
 or a
 jr nz,.wps
 ld a,(b_sub)
 cp 1
 jr nz,.mo
 ld a,(b_t2)
 cp 40
 jr nc,.wps
 ld a,(frame_cnt)
 and 4
 jr z,.wps
 ld a,(b_x)
 add a,22
 ld b,a
 ld a,(b_y)
 add a,40
 ld c,a
 ld a,SPR_EYE1
 push bc
 call add_spr8
 pop bc
 ld a,b
 add a,20
 ld b,a
 ld a,SPR_EYE1
 call add_spr8
 jr .wps
.mo:
 cp 2
 jr nz,.wps
 ld a,(frame_cnt)
 and 4
 jr z,.wps
 ld a,(b_x)
 add a,26
 ld b,a
 ld a,(b_y)
 add a,88
 ld c,a
 ld a,SPR_EYE2
 ld de,$0201
 push bc
 call add_spr8
 pop bc
 ld a,b
 add a,8
 ld b,a
 ld a,SPR_EYE2
 call add_spr8
.wps:
 ret                     ; no weak-point markers: the whole body is the target
