; =====================================================================
;  hud.asm - two fixed rows at the top (rows 0-1 ignore h-scroll)
; =====================================================================
hud_full:
 ld b,0
 call clear_row
 ld b,1
 call clear_row
 ld a,$08
 ld (tmp5),a
 ld bc,$0001
 ld hl,s_1p
 call print_at
 ld bc,$000C
 ld hl,s_hi
 call print_at
 ld a,$3F
 ld (hud_dirty),a
 jp hud_vram

s_1p:  db "1P",0
s_hi:  db "HI",0
s_vel: db "VEL",0

hud_vram:
 ld a,(hud_dirty)
 or a
 jr nz,.go
 ; flashing warning
 ld a,(msg_timer)
 or a
 ret z
 dec a
 ld (msg_timer),a
 jr z,.redo
 and 15
 ret nz
.redo:
 ld hl,hud_dirty
 set 3,(hl)
 ld a,(hl)
.go:
 ld a,$08                ; HUD text uses the fixed sprite palette 1 (same as its labels), not the phase palette
 ld (tmp5),a
 ld hl,hud_dirty
 bit 0,(hl)
 jr z,.n0
 res 0,(hl)
 ld bc,$0004
 call name_addr
 call vdp_waddr
 ld hl,score
 call print_score
 ret
.n0:
 bit 4,(hl)
 jr z,.n4
 res 4,(hl)
 ld bc,$000F
 call name_addr
 call vdp_waddr
 ld hl,hiscore
 call print_score
 ret
.n4:
 bit 1,(hl)
 jr z,.n1
 res 1,(hl)
 ld bc,$001D
 call name_addr
 call vdp_waddr
 ld a,T_LIFE
 out (VDP_DATA),a
 ld a,$08
 out (VDP_DATA),a
 ld a,(font_map+'X')
 out (VDP_DATA),a
 ld a,$08
 out (VDP_DATA),a
 ld a,(lives)
 call print_digit
 ret
.n1:
 bit 2,(hl)
 jr z,.n2
 res 2,(hl)
 ld bc,$0101
 call name_addr
 call vdp_waddr
 ld a,(weapon)
 add a,a
 add a,a
 add a,a
 ld e,a
 ld d,0
 ld hl,weapon_names
 add hl,de
 call print_cont
 ld a,(wlevel)
 call print_digit
 ; shield icon
 ld a,(shield)
 or a
 ld a,0
 ld b,0
 jr z,.ns
 ld a,T_SHIELD
 ld b,$08
.ns:
 push af
 xor a
 out (VDP_DATA),a
 out (VDP_DATA),a
 pop af
 out (VDP_DATA),a
 ld a,b
 out (VDP_DATA),a
 ret                     ; speed is fixed: no VEL indicator
.n2:
 bit 5,(hl)
 jr z,.n5
 res 5,(hl)
 ld bc,$0112
 call name_addr
 call vdp_waddr
 ld hl,s_pausa
 jp print_cont
.n5:
 bit 3,(hl)
 ret z
 res 3,(hl)
 ld bc,$0112
 call name_addr
 call vdp_waddr
 ld a,(msg_timer)
 or a
 jr z,.nomsg
 and 16
 ld hl,s_aviso
 jr z,.pm
 ld hl,s_blank
.pm:
 jp print_cont
.nomsg:
 ld a,(stage_state)
 cp 2
 jr z,.bar
 cp 3
 jr z,.bar
 ld hl,s_fase
 call print_cont
 ld a,(phase)
 inc a
 jp print_digit
.bar:
 ; boss energy bar: fill = hp*80/maxhp pixels
 ld a,(b_hp)
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl              ; *16
 ld d,h
 ld e,l
 add hl,hl
 add hl,hl              ; *64
 add hl,de              ; *80
 ld a,(b_maxhp)
 ld e,a
 ld d,0
 ld b,0
.dv:
 or a
 sbc hl,de
 jr c,.dd
 inc b
 jr .dv
.dd:
 ld a,T_BARL
 out (VDP_DATA),a
 ld a,$08
 out (VDP_DATA),a
 ld c,10
.bl:
 ld a,b
 cp 8
 jr c,.part
 sub 8
 ld b,a
 ld a,T_BAR8
 jr .out
.part:
 add a,T_BAR0
 ld b,0
.out:
 out (VDP_DATA),a
 ld a,$08
 out (VDP_DATA),a
 dec c
 jr nz,.bl
 ld a,T_BARR
 out (VDP_DATA),a
 ld a,$08
 out (VDP_DATA),a
 xor a
 out (VDP_DATA),a
 out (VDP_DATA),a
 ret

weapon_names:
 db "PULSO  ",0
 db "VECTOR ",0
 db "LASER  ",0
 db "ORBITAL",0
s_fase:  db "       FASE ",0
s_aviso: db "¡ A V I S O !",0
s_blank: db "             ",0
s_pausa: db "   P A U S A ",0
