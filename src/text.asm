; =====================================================================
;  text.asm - phase cards, results, game over, prologue, ending
; =====================================================================
text_pal:
 db $00,$00,$00,$00,$00,$3F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00

text_setup:
 di
 call display_off
 call bands_off
 call clear_names
 call sprites_off
 ld hl,text_pal
 ld de,pal_buf
 ld bc,16
 ldir
 xor a
 ld (fade_level),a
 call upload_pal_buf
 ld hl,sprite_palette
 ld a,16
 call load_palette16
 call display_on
 ei
 ret

; hl -> list of (row, attr, string) terminated by row $FF
print_page:
.l:
 ld a,(hl)
 cp $FF
 ret z
 ld b,a
 inc hl
 ld a,(hl)
 ld (tmp5),a
 inc hl
 push bc
 call print_center
 pop bc
 ; skip past the string terminator (print_center leaves hl at the 0)
 inc hl
 jr .l

; ---------------------------------------------------------------------
phase_intro:
 call text_setup
 ld a,(phase)
 add a,a
 ld e,a
 ld d,0
 ld hl,intro_pages
 add hl,de
 ld a,(hl)
 inc hl
 ld h,(hl)
 ld l,a
 call print_page
 call fade_in
 ld a,MUS_READY
 call snd_play_music
 ld a,240
 call wait_button
 call fade_out
 ret

intro_pages:
 dw intro1, intro2, intro3, intro4, intro5

intro1:
 db 6,$08,"FASE 1",0
 db 8,$00,"LA SEÑAL IMPOSIBLE",0
 db 12,$08,"DÍA 27: DESPEGA LA FIREBIRD 01",0
 db 14,$00,"SATÉLITES PULVERIZADOS.",0
 db 15,$00,"NINGUNA VOZ EN LA RADIO,",0
 db 16,$00,"SOLO TRES PULSOS Y SILENCIO.",0
 db 20,$08,"PREPARADO, FIREBIRD 01",0
 db $FF
intro2:
 db 6,$08,"FASE 2",0
 db 8,$00,"LA NAVE DEL SILENCIO",0
 db 12,$08,"LA ODISEA II NO RESPONDE.",0
 db 14,$00,"SUS LUCES SIGUEN ENCENDIDAS.",0
 db 15,$00,"LOS REGISTROS REPITEN VOCES DE",0
 db 16,$00,"TRIPULANTES QUE YA NO EXISTEN.",0
 db 20,$08,"PREPARADO, FIREBIRD 01",0
 db $FF
intro3:
 db 6,$08,"FASE 3",0
 db 8,$00,"LAS CRIPTAS DE EUROPA",0
 db 12,$08,"BAJO EL HIELO DE EUROPA...",0
 db 14,$00,"CAVIDADES EXCAVADAS POR ALGO",0
 db 15,$00,"QUE NO TIENE ALAS Y, SIN",0
 db 16,$00,"EMBARGO, VUELA.",0
 db 20,$08,"PREPARADO, FIREBIRD 01",0
 db $FF
intro4:
 db 6,$08,"FASE 4",0
 db 8,$00,"LA CUNA DE LAS ESTRELLAS",0
 db 12,$08,"EL OCÉANO INTERIOR LATE.",0
 db 14,$00,"LAS SEÑALES DE 2010 NO ERAN",0
 db 15,$00,"UNA LLAMADA.",0
 db 16,$00,"ERAN UN NACIMIENTO.",0
 db 20,$08,"PREPARADO, FIREBIRD 01",0
 db $FF
intro5:
 db 6,$08,"FASE 5",0
 db 8,$00,"EL CORAZÓN DE JÚPITER",0
 db 12,$08,"LA GRAN MANCHA TE ESPERA.",0
 db 14,$00,"LA PRESENCIA SE ALIMENTA DE",0
 db 15,$00,"LA VIDA ROBADA. DESTRUYE SUS",0
 db 16,$00,"ANCLAS. APAGA EL PATRÓN.",0
 db 20,$08,"PREPARADO, FIREBIRD 01",0
 db $FF

; ---------------------------------------------------------------------
phase_clear_screen:
 call text_setup
 ; row 8: title of the phase, centred
 ld a,(phase)
 ld e,a
 ld d,0
 ld hl,s_clear_tab
 add hl,de
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
 ex de,hl
 ld a,$08
 ld (tmp5),a
 ld b,8
 call print_center
 ; fixed grid: labels at col 4, values right-aligned to col 27
 xor a
 ld (tmp5),a
 ld bc,$0A04              ; row 10 rule
 ld hl,s_rule
 call print_at
 ld bc,$0C04              ; PUNTOS
 ld hl,s_punt
 call print_at
 ld bc,$0C16              ; score, 6 digits at cols 22..27
 call name_addr
 call vdp_waddr
 ld hl,score
 call print_score
 ld a,(dead_count)
 or a
 jr nz,.nb
 ld bc,$0F04              ; flawless bonus
 ld hl,s_sinb
 call print_at
 ld bc,$0F16
 ld hl,s_v10
 call print_at
.nb:
 ld bc,$1204              ; boss bonus
 ld hl,s_bonif
 call print_at
 ld bc,$1216
 ld hl,s_v20
 call print_at
 ld bc,$1404              ; row 20 rule
 ld hl,s_rule
 call print_at
 call fade_in
 ld a,200
 call wait_button
 jp fade_out

s_rule:  db "------------------------",0
s_punt:  db "PUNTOS",0
s_sinb:  db "¡SIN BAJAS!",0
s_v10:   db "+10000",0
s_bonif: db "BONIFICACIÓN JEFE",0
s_v20:   db "+20000",0
s_clear_tab: dw s_cl1, s_cl2, s_cl3, s_cl4, s_cl5
s_cl1: db "FASE 1 SUPERADA",0
s_cl2: db "FASE 2 SUPERADA",0
s_cl3: db "FASE 3 SUPERADA",0
s_cl4: db "FASE 4 SUPERADA",0
s_cl5: db "FASE 5 SUPERADA",0

; ---------------------------------------------------------------------
game_over:
 call snd_stop_music
 call fade_out
 call text_setup
 ld hl,over_page
 call print_page
 xor a
 ld (tmp5),a
 ld bc,$0E0C
 call name_addr
 call vdp_waddr
 ld hl,score
 call print_score
 call fade_in
 ld a,MUS_OVER
 call snd_play_music
 ld a,255
 call wait_button
 ld a,60
 call wait_frames
 call fade_out
 jp title_screen

over_page:
 db 10,$08,"G A M E   O V E R",0
 db 13,$00,"PUNTUACIÓN FINAL",0
 db $FF

; ---------------------------------------------------------------------
prologue:
 call text_setup
 ld hl,prologue_page
 call print_page
 call fade_in
 ld a,MUS_READY
 call snd_play_music
 ld a,255
 call wait_button
 jp fade_out

prologue_page:
 db 2,$08,"AÑO 2010",0
 db 5,$00,"JÚPITER EMITE SEÑALES QUE",0
 db 6,$00,"NADIE CONSIGUE INTERPRETAR.",0
 db 8,$00,"SE PIERDEN SATÉLITES, SONDAS",0
 db 9,$00,"Y LA NAVE CIENTÍFICA ODISEA II",0
 db 11,$00,"LA NUEVA FUERZA ESPACIAL ENVÍA",0
 db 12,$00,"UN ÚNICO INTERCEPTOR",0
 db 13,$00,"EXPERIMENTAL A EUROPA:",0
 db 15,$08,"LA FIREBIRD 01",0
 db 19,$00,"A VECES EL MÁS ALLÁ",0
 db 20,$00,"PROVIENE DEL VACÍO SIDERAL...",0
 db $FF

; ---------------------------------------------------------------------
ending:
 call snd_stop_music
 call text_setup
 ld hl,ending_page
 call print_page
 call fade_in
 ld a,MUS_ENDING
 call snd_play_music
 ld a,255
 call wait_button
 call fade_out
 ; credits on the same black screen
 call text_setup
 ld hl,credits_page
 call print_page
 ld bc,$0F0C
 call name_addr
 call vdp_waddr
 ld hl,score
 call print_score
 call fade_in
 ld a,255
 call wait_button
 call fade_out
 ; the finished picture, no text on it: 3 s, then button 1 -> title
 call final_show
 call fade_in
 ld a,180
 call wait_frames
 call wait_key1
 call fade_out
 jp title_screen

; waits until button 1 is pressed
wait_key1:
.key:
 call wait_vblank
 call read_pad
 ld a,(pad_new)
 and $10
 jr z,.key
 ret

; loads the final art (bank 7) and its palette; the fade is left to fade_in
final_show:
 di
 call display_off
 call bands_off
 call clear_names
 call sprites_off
 call load_common
 ld a,7
 call set_bank
 ld hl,BG_COMMON_N*32
 call vdp_waddr
 ld hl,final_tiles
 ld de,FINAL_SPLIT*32
 call vram_copy
 push hl
 ld hl,(256+36)*32
 call vdp_waddr
 pop hl
 ld de,(FINAL_NTILES-FINAL_SPLIT)*32
 call vram_copy
 ld hl,VRAM_NAME
 call vdp_waddr
 ld hl,final_map
 ld de,FINAL_ROWS*64
 call vram_copy
 ld hl,final_pal
 ld de,pal_buf
 ld bc,16
 ldir
 ld hl,sprite_palette
 ld a,16
 call load_palette16
 xor a
 ld (fade_level),a
 call upload_pal_buf
 call display_on
 ei
 ret

ending_page:
 db 7,$00,"LA SEÑAL SE HA APAGADO.",0
 db 10,$00,"LA GALAXIA VUELVE",0
 db 11,$00,"A ESTAR EN PAZ...",0
 db 14,$00,"DE MOMENTO...",0
 db 18,$08,"FIN.",0
 db $FF

credits_page:
 db 4,$08,"CONTACTO 2010",0
 db 7,$00,"IDEA, GUION Y DIRECCIÓN",0
 db 8,$08,"TONY C. WARE",0
 db 11,$00,"MISIÓN CUMPLIDA",0
 db 13,$00,"PUNTUACIÓN FINAL",0
 db 19,$00,"GRACIAS POR JUGAR",0
 db 21,$00,"@ 2026 TONY C. WARE",0
 db $FF
