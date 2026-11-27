; =====================================================================
;  player.asm - Firebird 01: movement, weapons, death, player shots
; =====================================================================

player_init:
 ld a,40
 ld (p_x),a
 ld a,88
 ld (p_y),a
 xor a
 ld (p_xf),a
 ld (p_yf),a
 ld (p_state),a
 ld (p_cool),a
 ld (p_tilt),a
 ld a,120
 ld (p_inv),a
 ret

player_respawn:
 call reset_weapons
 call player_init
 ld a,180
 ld (p_inv),a
 ld hl,hud_dirty
 ld a,(hl)
 or 6
 ld (hl),a
 ret

speed_tab:      ; 8.8 px/frame
 dw $0140, $01A0, $0220

player_update:
 ld a,(p_state)
 or a
 jr z,.play
 cp PS_DEAD
 jp z,player_dying
 cp PS_WARP
 jp z,player_warp
 ret
.play:
 ld a,(p_inv)
 or a
 jr z,.ni
 dec a
 ld (p_inv),a
.ni:
 ; speed is fixed at level 2 (speed_lvl = 1); button 2 is unused
 ld a,(speed_lvl)
 add a,a
 ld e,a
 ld d,0
 ld hl,speed_tab
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)               ; de = speed 8.8
 xor a
 ld (p_tilt),a
 ld a,(pad_now)
 ld c,a
 ; vertical
 bit PAD_UP,c
 jr z,.nup
 ld a,1
 ld (p_tilt),a
 ld a,(p_yf)
 sub e
 ld (p_yf),a
 ld a,(p_y)
 sbc a,d
 cp 17
 jr nc,.uy
 ld a,17
.uy:
 ld (p_y),a
 jr .h
.nup:
 bit PAD_DOWN,c
 jr z,.h
 ld a,2
 ld (p_tilt),a
 ld a,(p_yf)
 add a,e
 ld (p_yf),a
 ld a,(p_y)
 adc a,d
 cp 175
 jr c,.dy
 ld a,175
.dy:
 ld (p_y),a
.h:
 bit PAD_LEFT,c
 jr z,.nl
 ld a,(p_xf)
 sub e
 ld (p_xf),a
 ld a,(p_x)
 sbc a,d
 jr c,.lx0
 cp 16
 jr nc,.lx
.lx0:
 ld a,16
.lx:
 ld (p_x),a
 jr .fire
.nl:
 bit PAD_RIGHT,c
 jr z,.fire
 ld a,(p_xf)
 add a,e
 ld (p_xf),a
 ld a,(p_x)
 adc a,d
 cp 216
 jr c,.rx
 ld a,216
.rx:
 ld (p_x),a
.fire:
 ld a,(p_cool)
 or a
 jr z,.cf
 dec a
 ld (p_cool),a
 jr .terr
.cf:
 ld a,(pad_now)
 bit PAD_B1,a
 call nz,fire_weapon
.terr:
 ; terrain collision (4 probes)
 ld a,(p_x)
 add a,4
 ld b,a
 ld a,(p_y)
 add a,8
 ld c,a
 call solid_at
 jr nz,.crash
 ld a,(p_x)
 add a,21
 ld b,a
 ld a,(p_y)
 add a,8
 ld c,a
 call solid_at
 jr nz,.crash
 ld a,(p_x)
 add a,10
 ld b,a
 ld a,(p_y)
 add a,3
 ld c,a
 call solid_at
 jr nz,.crash
 ld a,(p_x)
 add a,10
 ld b,a
 ld a,(p_y)
 add a,12
 ld c,a
 call solid_at
 ret z
.crash:
 ld a,(p_inv)
 ld b,a
 ld a,(cheat)
 or b
 ret nz
 jp player_die

; enemy / bullet contact: shield absorbs one hit
player_hit:
 ld a,(p_state)
 or a
 ret nz
 ld a,(p_inv)
 ld b,a
 ld a,(cheat)
 or b
 ret nz
 ld a,(shield)
 or a
 jr z,player_die
 xor a
 ld (shield),a
 ld a,90
 ld (p_inv),a
 ld hl,hud_dirty
 set 2,(hl)
 ld a,SFX_SHIELD
 jp snd_sfx

player_die:
 ld a,PS_DEAD
 ld (p_state),a
 ld a,110
 ld (p_timer),a
 ld hl,dead_count
 inc (hl)
 ld a,SFX_DEATH
 call snd_sfx
 ld a,(p_x)
 add a,4
 ld b,a
 ld a,(p_y)
 ld c,a
 jp spawn_expl

player_dying:
 ld hl,p_timer
 dec (hl)
 jr z,.gone
 ld a,(hl)
 cp 80
 ret c
 and 7
 ret nz
 call rand
 and 15
 ld b,a
 ld a,(p_x)
 add a,b
 ld b,a
 call rand
 and 7
 ld c,a
 ld a,(p_y)
 add a,c
 sub 4
 ld c,a
 jp spawn_expl
.gone:
 ld a,PS_GONE
 ld (p_state),a
 ld a,(lives)
 dec a
 ld (lives),a
 ld hl,hud_dirty
 set 1,(hl)
 ret

player_warp:
 ld a,(p_x)
 cp 250
 ret nc
 add a,3
 ld (p_x),a
 ret

; ---------------------------------------------------------------------
; weapons
; ---------------------------------------------------------------------
; free shot slot -> ix, z flag clear if found (nc), carry if none
new_shot:
 ld ix,shots
 ld de,SH_SIZE
 ld b,MAX_SHOT
.l:
 ld a,(ix+SH_TYPE)
 or a
 ret z
 add ix,de
 djnz .l
 scf
 ret

; create shot: a=type, b=x, c=y, d=dx, e=dy, (tmp1)=dmg, (tmp2)=tile, (tmp3)=flags
make_shot:
 push af
 push de
 push bc
 call new_shot
 pop bc
 pop de
 jr c,.none
 pop af
 ld (ix+SH_TYPE),a
 ld (ix+SH_X),b
 ld (ix+SH_Y),c
 ld (ix+SH_DX),d
 ld (ix+SH_DY),e
 ld a,(tmp1)
 ld (ix+SH_DMG),a
 ld a,(tmp2)
 ld (ix+SH_TILE),a
 ld a,(tmp3)
 ld (ix+SH_FL),a
 ret
.none:
 pop af
 ret

fire_weapon:
 ld a,(weapon)
 or a
 jr z,fire_pulso
 dec a
 jr z,fire_vector
 dec a
 jp z,fire_laser
 jp fire_orbital

fire_pulso:
 ld a,(wlevel)
 dec a
 ld e,a
 ld d,0
 ld hl,.tile
 add hl,de
 ld a,(hl)
 ld (tmp2),a
 ld hl,.dmg
 add hl,de
 ld a,(hl)
 ld (tmp1),a
 ld hl,.cool
 add hl,de
 ld a,(hl)
 ld (p_cool),a
 xor a
 ld (tmp3),a
 ld a,(p_x)
 add a,18
 ld b,a
 ld a,(p_y)
 add a,4
 ld c,a
 ld de,$0900
 ld a,1
 call make_shot
 ld a,SFX_SHOT
 jp snd_sfx
.tile: db SPR_SHOT_P1, SPR_SHOT_P2, SPR_SHOT_P3
.dmg:  db 1, 2, 2
.cool: db 7, 6, 4

fire_vector:
 ld a,(wlevel)
 dec a
 ld e,a
 ld d,0
 ld hl,.cool
 add hl,de
 ld a,(hl)
 ld (p_cool),a
 ld a,1
 ld (tmp1),a
 ld a,SPR_SHOT_VEC
 ld (tmp2),a
 xor a
 ld (tmp3),a
 ld a,(wlevel)
 cp 3
 ld e,0
 jr c,.st
 ld e,1
.st:
 push de
 ld a,(p_x)
 add a,14
 ld b,a
 ld a,(p_y)
 sub 1
 ld c,a
 ld a,e
 neg
 ld e,a
 ld d,9
 ld a,2
 call make_shot
 pop de
 ld a,(p_x)
 add a,14
 ld b,a
 ld a,(p_y)
 add a,9
 ld c,a
 ld d,9
 ld a,2
 call make_shot
 ld a,SFX_SHOT
 jp snd_sfx
.cool: db 9, 7, 6

fire_laser:
 ld a,(wlevel)
 dec a
 ld e,a
 ld d,0
 ld hl,.cool
 add hl,de
 ld a,(hl)
 ld (p_cool),a
 ld hl,.dmg
 add hl,de
 ld a,(hl)
 ld (tmp1),a
 ld a,SPR_SHOT_LAS
 ld (tmp2),a
 ld a,3                    ; pierce + wide
 ld (tmp3),a
 ld a,(p_x)
 add a,16
 ld b,a
 ld a,(p_y)
 add a,4
 ld c,a
 ld de,$0C00
 ld a,3
 call make_shot
 ld a,SFX_LASER
 jp snd_sfx
.cool: db 14, 12, 10
.dmg:  db 3, 4, 5

fire_orbital:
 ld a,(wlevel)
 dec a
 ld e,a
 ld d,0
 ld hl,.cool
 add hl,de
 ld a,(hl)
 ld (p_cool),a
 ld hl,.dmg
 add hl,de
 ld a,(hl)
 ld (tmp1),a
 ld a,SPR_SHOT_ORB1
 ld (tmp2),a
 ld a,1
 ld (tmp3),a
 ld a,(p_x)
 add a,16
 ld b,a
 ld a,(p_y)
 add a,4
 ld c,a
 ld de,$0500
 ld a,4
 call make_shot
 ld a,SFX_ORB
 jp snd_sfx
.cool: db 20, 16, 13
.dmg:  db 4, 5, 7

; ---------------------------------------------------------------------
; shots update + collisions
; ---------------------------------------------------------------------
shots_update:
 ld ix,shots
 ld b,MAX_SHOT
.l:
 push bc
 ld a,(ix+SH_TYPE)
 or a
 call nz,shot_one
 pop bc
 ld de,SH_SIZE
 add ix,de
 djnz .l
 ret

shot_one:
 ld a,(ix+SH_X)
 add a,(ix+SH_DX)
 jr c,.kill
 cp 252
 jr nc,.kill
 ld (ix+SH_X),a
 ld a,(ix+SH_Y)
 add a,(ix+SH_DY)
 cp 16
 jr c,.kill
 cp 190
 jr nc,.kill
 ld (ix+SH_Y),a
 ; orbital animation
 ld a,(ix+SH_TYPE)
 cp 4
 jr nz,.na
 ld a,(frame_cnt)
 and 4
 ld a,SPR_SHOT_ORB1
 jr z,.o1
 ld a,SPR_SHOT_ORB2
.o1:
 ld (ix+SH_TILE),a
.na:
 ; terrain
 ld a,(ix+SH_X)
 add a,6
 ld b,a
 ld a,(ix+SH_Y)
 add a,4
 ld c,a
 call solid_at
 jr nz,.wall
 ; hit box of this shot
 ld a,(ix+SH_X)
 ld (hb_x),a
 ld a,(ix+SH_Y)
 add a,2
 ld (hb_y),a
 ld a,8
 bit 1,(ix+SH_FL)
 jr z,.w8
 ld a,16
.w8:
 ld (hb_w),a
 ld a,4
 ld (hb_h),a
 call shot_vs_boss
 ret c
 jp shot_vs_enemies
.wall:
 ld a,(ix+SH_X)
 ld b,a
 ld a,(ix+SH_Y)
 ld c,a
 call spawn_spark
.kill:
 ld (ix+SH_TYPE),0
 ret

; box A in hb_*, box B: b=x c=y d=w e=h -> carry if overlap
hit_test:
 ld a,(hb_x)
 sub b
 jr c,.x1
 cp d
 jr nc,.no
 jr .y
.x1:
 neg
 ld l,a
 ld a,(hb_w)
 cp l
 jr c,.no
 jr z,.no
.y:
 ld a,(hb_y)
 sub c
 jr c,.y1
 cp e
 jr nc,.no
 scf
 ret
.y1:
 neg
 ld l,a
 ld a,(hb_h)
 cp l
 jr c,.no
 jr z,.no
 scf
 ret
.no:
 or a
 ret

shot_vs_enemies:
 ld iy,enemies
 ld b,MAX_ENEMY
.l:
 ld a,(iy+E_TYPE)
 or a
 jr z,.next
 ld a,(iy+E_STATE)
 cp $FF                  ; dying
 jr z,.next
 bit EF_HIDE,(iy+E_FLAGS)
 jr nz,.next
 push bc
 ld b,(iy+E_X)
 ld c,(iy+E_Y)
 ld d,(iy+E_W)
 ld e,(iy+E_H)
 call hit_test
 pop bc
 jr nc,.next
 ; hit!
 bit 0,(ix+SH_FL)
 jr z,.normal
 ld a,(iy+E_FLASH)       ; piercing shots: one hit per flash window
 or a
 jr nz,.next
 ld a,(ix+SH_DMG)
 push bc
 push ix
 push iy
 pop ix
 call enemy_damage
 pop ix
 pop bc
 jr .next
.normal:
 ld a,(ix+SH_DMG)
 ld (ix+SH_TYPE),0
 push ix
 push iy
 pop ix
 call enemy_damage
 pop ix
 ret
.next:
 ld de,ENT_SIZE
 add iy,de
 djnz .l
 ret
