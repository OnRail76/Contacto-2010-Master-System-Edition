; =====================================================================
;  CONTACTO 2010  -  Sega Master System
;  (c) 2026 Tony C. Ware
;  defs.inc - constants and RAM layout
; =====================================================================

; ---- ports ----
VDP_DATA    equ $BE
VDP_CTRL    equ $BF
VDP_VCNT    equ $7E
PSG_PORT    equ $7F
PAD_PORT    equ $DC

; ---- pad bits (after cpl: 1 = pressed) ----
PAD_UP      equ 0
PAD_DOWN    equ 1
PAD_LEFT    equ 2
PAD_RIGHT   equ 3
PAD_B1      equ 4
PAD_B2      equ 5

; ---- VRAM ----
VRAM_NAME   equ $3800
VRAM_SAT    equ $3F00
VRAM_SPR    equ $2000
R0_GAME     equ $7E        ; mode4, sprite shift, line irq, mask col0, lock hud rows
R0_TEXT     equ $26        ; mode4, mask col0
LINE_STEP   equ 31         ; line interrupt every 32 lines -> 6 scroll bands

; ---- phase bank header offsets (bank mapped at $8000) ----
PH          equ $8000
PH_TILES    equ PH+0
PH_TSEG     equ PH+2
PH_BTILES   equ PH+10
PH_BSEG     equ PH+12
PH_PAL      equ PH+20
PH_BACKDROP equ PH+22
PH_SPR      equ PH+24
PH_SPRLEN   equ PH+26
PH_SPRTAB   equ PH+28
PH_TERR0    equ PH+30
PH_TERR1    equ PH+32
PH_TOPH     equ PH+34
PH_BOTH     equ PH+35
PH_MAP      equ PH+36
PH_SCRIPT   equ PH+38
PH_BMAP     equ PH+40
PH_BW       equ PH+42
PH_BH       equ PH+43
PH_BROW     equ PH+44
PH_BX       equ PH+45
PH_BANDS    equ PH+46
PH_SOLID    equ PH+52
PH_SPEED    equ PH+53
PH_BOSSBANDS equ PH+55
PH_TERRAIN  equ PH+56
PH_BOLT     equ PH+57
PH_TELE     equ PH+59

; ---- game states ----
GS_TITLE    equ 0
GS_GAME     equ 1

; ---- weapons ----
W_PULSO     equ 0
W_VECTOR    equ 1
W_LASER     equ 2
W_ORBITAL   equ 3

; ---- player states ----
PS_PLAY     equ 0
PS_DEAD     equ 1
PS_GONE     equ 2
PS_WARP     equ 3       ; flying off at phase end

; ---- entity (enemy) struct, 32 bytes, IX ----
ENT_SIZE    equ 32
E_TYPE      equ 0
E_STATE     equ 1
E_XF        equ 2
E_X         equ 3       ; sprite x (screen x + 8)
E_YF        equ 4
E_Y         equ 5
E_VXF       equ 6
E_VX        equ 7
E_VYF       equ 8
E_VY        equ 9
E_HP        equ 10
E_T         equ 11
E_ANIM      equ 12
E_FLASH     equ 13
E_W         equ 14
E_H         equ 15
E_P0        equ 16
E_P1        equ 17
E_P2        equ 18
E_P3        equ 19
E_TILE      equ 20
E_SHAPE     equ 21      ; 0 16x16, 1 16x32, 2 8x8
E_FLAGS     equ 22      ; bit0 ground-locked, bit1 invisible/intangible, bit2 entered, bit3 no-player-hit
E_CAP       equ 23
E_YB        equ 24
E_SCORE     equ 25      ; score index
E_FRAME     equ 26      ; current frame (0/1)
E_NT        equ 27      ; tiles per frame
MAX_ENEMY   equ 12

EF_GROUND   equ 0
EF_HIDE     equ 1
EF_ENTER    equ 2
EF_SAFE     equ 3

; ---- player shots, 8 bytes ----
SH_SIZE     equ 8
SH_TYPE     equ 0
SH_X        equ 1
SH_Y        equ 2
SH_DX       equ 3
SH_DY       equ 4
SH_DMG      equ 5
SH_TILE     equ 6
SH_FL       equ 7       ; bit0 pierce, bit1 two tiles wide
MAX_SHOT    equ 8

; ---- enemy bullets, 8 bytes ----
EB_SIZE     equ 8
EB_TILE     equ 0
EB_XF       equ 1
EB_X        equ 2
EB_YF       equ 3
EB_Y        equ 4
EB_VX       equ 5       ; signed 4.4 px/frame
EB_VY       equ 6
EB_FL       equ 7
MAX_EB      equ 16

; ---- explosions, 4 bytes ----
EX_SIZE     equ 4
MAX_EXP     equ 12

; ---- capsules, 6 bytes ----
CP_SIZE     equ 6
CP_TYPE     equ 0
CP_X        equ 1
CP_Y        equ 2
CP_T        equ 3
CP_XF       equ 4
MAX_CAP     equ 3

; ---- waves, 8 bytes ----
WV_SIZE     equ 8
WV_TYPE     equ 0
WV_Y        equ 1
WV_CNT      equ 2
WV_GAP      equ 3
WV_T        equ 4
WV_PAR      equ 5
WV_CAP      equ 6
MAX_WAVE    equ 6

T_BOSS      equ 100

; ---- RAM ----
            rsset $C000
frame_cnt       rb 1
vblank_flag     rb 1
pad_now         rb 1
pad_old         rb 1
pad_new         rb 1
paused          rb 1
rnd_seed        rw 1
game_state      rb 1
band_sx         rb 6
band_idx        rb 1
line_on         rb 1
camx_f          rb 1
camx            rw 1
cam_spd         rw 1        ; 8.8
cam_target      rw 1
cam_col         rw 1        ; last streamed world column
cam_dx          rb 1        ; pixels the camera moved this frame
col_pending     rb 1
col_slot        rb 1
col_words       rb 28
map_ptr         rw 1
map_left        rb 1
map_top         rb 1
map_bot         rb 1
scr_ptr         rw 1
phase           rb 1        ; 0..4
lives           rb 1
score           rb 3        ; BCD, low byte first (x10 on screen)
hiscore         rb 3
next_extend     rb 3
cheat           rb 1
weapon          rb 1
wlevel          rb 1        ; 1..3
shield          rb 1
speed_lvl       rb 1        ; 0..2
p_x             rb 1        ; sprite x (screen+8)
p_xf            rb 1
p_y             rb 1
p_yf            rb 1
p_state         rb 1
p_inv           rb 1
p_timer         rb 1
p_cool          rb 1
p_tilt          rb 1
spr_count       rb 1
flick           rb 1
hud_dirty       rb 1        ; bit0 score bit1 lives bit2 weapon bit3 right panel bit4 hiscore
msg_timer       rb 1
phase_solid     rb 1
phase_terrain   rb 1
band_mode       rb 6
boss_bands      rb 1
top_h           rb 1
bot_h           rb 1
terr0           rw 1
terr1           rw 1
sprtab_ptr      rw 1
bolt_tile       rb 1
tele_tile       rb 1
stage_state     rb 1        ; 0 scrolling 1 boss warning 2 boss fight 3 boss dying 4 clear
stage_timer     rw 1
pal_buf         rb 16       ; BG palette working copy
pal_dirty       rb 1
fade_level      rb 1
tmp0            rb 1
tmp1            rb 1
tmp2            rb 1
tmp3            rb 1
tmp4            rb 1
tmp5            rb 1
kills           rb 1
seq_cheat       rb 1
cheat_phase     rb 1        ; start phase chosen with the cheat (0..4)
title_t         rw 1
vjob            rb 1        ; vram job: 0 none 1 draw boss 2 erase boss
vjob_row        rb 1
dead_count      rb 1
silence         rb 1
hb_x            rb 1
hb_y            rb 1
hb_w            rb 1
hb_h            rb 1
spawn_par       rb 1
spawn_cap       rb 1
next_action     rb 1
shot_alt        rb 1

; boss block
b_state         rb 1
b_sub           rb 1
b_timer         rw 1
b_hp            rb 1
b_maxhp         rb 1
b_x             rb 1        ; screen x of boss left edge (+8 sprite coords)
b_y             rb 1        ; screen y of boss top
b_xbase         rb 1
b_sway          rb 1        ; signed
b_reg           rb 1        ; base reg8 value for boss bands
b_col0          rb 1
b_w             rb 1
b_h             rb 1
b_row0          rb 1
b_open          rb 1        ; weak point exposed
b_wpx           rb 4        ; weak point positions (relative)
b_wpy           rb 4
b_wphp          rb 4
b_wpn           rb 1
b_flash         rb 1
b_count         rb 1
b_angle         rb 1
b_anim          rb 1
b_vis           rb 1        ; ghost visibility
b_dead          rb 1
b_bar           rb 1
b_regbase       rb 1
b_pal           rb 8
b_fade          rb 1
b_waves         rb 1
b_t2            rb 1
b_lit           rb 1

            rsset $C200
colbuf          rb 768      ; 24 rows x 32 cols solidity
            rsset $C500
sat_y           rb 64
            rsset $C540
sat_xn          rb 128
            rsset $C600
enemies         rb ENT_SIZE*MAX_ENEMY    ; $C600-$C77F
shots           rb SH_SIZE*MAX_SHOT      ; $C780-$C7BF
ebul            rb EB_SIZE*MAX_EB        ; $C7C0-$C83F
expl            rb EX_SIZE*MAX_EXP       ; $C840-$C86F
caps            rb CP_SIZE*MAX_CAP
waves           rb WV_SIZE*MAX_WAVE
hud_buf         rb 64
            rsset $C900
snd_ch          rb 64
snd_mus_on      rb 1
snd_tempo       rb 1
snd_tick        rb 1
snd_sfx_ptr     rw 1
snd_sfx_pri     rb 1
snd_sfx_fl      rb 1
snd_cur_song    rb 1
snd_duck        rb 1
ram_end         rb 1
