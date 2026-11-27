; =====================================================================
;  sound.asm - PSG music + SFX driver (runs in the frame interrupt)
;  music: ch0 lead, ch1 bass, ch2 arpeggio/pad, noise = drums
;  sfx:   header (priority, flags: bit0 uses tone 2, bit1 uses noise)
; =====================================================================
CH_PTR      equ 0
CH_START    equ 2
CH_DUR      equ 4
CH_VOL      equ 5
CH_ENV      equ 6
CH_ATT      equ 7
CH_PER      equ 8
CH_ARP      equ 10
CH_ARPI     equ 11
CH_ENVT     equ 12
CH_ON       equ 13
CH_NUM      equ 14
CH_NOTE     equ 15

snd_init:
 xor a
 ld (snd_mus_on),a
 ld (snd_sfx_pri),a
 ld (snd_sfx_fl),a
 ld hl,0
 ld (snd_sfx_ptr),hl
 ld a,6
 ld (snd_tempo),a
snd_silence:
 ld a,$9F
 out (PSG_PORT),a
 ld a,$BF
 out (PSG_PORT),a
 ld a,$DF
 out (PSG_PORT),a
 ld a,$FF
 out (PSG_PORT),a
 ret

; a = song number
snd_play_music:
 ld c,a
 ld a,i
 push af
 di
 ld a,c
 ld (snd_cur_song),a
 add a,a
 ld e,a
 ld d,0
 ld hl,song_table
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
 push ix
 ld ix,snd_ch
 ld b,4
 ld c,0
.ch:
 ld a,(de)
 ld (ix+CH_PTR),a
 ld (ix+CH_START),a
 inc de
 ld a,(de)
 ld (ix+CH_PTR+1),a
 ld (ix+CH_START+1),a
 inc de
 ld (ix+CH_DUR),1
 ld (ix+CH_ATT),15
 ld (ix+CH_ON),1
 ld (ix+CH_NUM),c
 ld (ix+CH_ARP),0
 ld (ix+CH_ARPI),0
 ld (ix+CH_VOL),2
 ld (ix+CH_ENV),1
 push de
 ld de,16
 add ix,de
 pop de
 inc c
 djnz .ch
 pop ix
 ld a,1
 ld (snd_mus_on),a
 ld (snd_tick),a
 ld a,(snd_cur_song)
 ld e,a
 ld d,0
 ld hl,song_tempo
 add hl,de
 ld a,(hl)
 ld (snd_tempo),a
 call snd_silence
 pop af
 ret po
 ei
 ret

snd_stop_music:
 xor a
 ld (snd_mus_on),a
 jp snd_silence

; a = sfx number (1..)
snd_sfx:
 push hl
 push de
 dec a
 add a,a
 ld e,a
 ld d,0
 ld hl,sfx_table
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
 ld a,i
 push af
 di
 ; priority check: only if nothing more important is playing
 ld hl,(snd_sfx_ptr)
 ld a,h
 or l
 jr z,.take
 ld a,(de)
 ld hl,snd_sfx_pri
 cp (hl)
 jr c,.skip
.take:
 ld a,(de)
 ld (snd_sfx_pri),a
 inc de
 ld a,(snd_sfx_fl)
 ld l,a
 ld a,(de)
 ld (snd_sfx_fl),a
 inc de
 ld (snd_sfx_ptr),de
 ; silence channels the previous effect owned but this one doesn't
 cpl
 and l
 bit 0,a
 jr z,.n0
 ld a,$DF
 out (PSG_PORT),a
.n0:
 bit 1,a
 jr z,.skip
 ld a,$FF
 out (PSG_PORT),a
.skip:
 pop af
 jp po,.noei
 ei
.noei:
 pop de
 pop hl
 ret

; ---------------------------------------------------------------------
snd_update:
 ld a,(snd_mus_on)
 or a
 jr z,.nomus
 ld hl,snd_tick
 dec (hl)
 jr nz,.noread
 ld a,(snd_tempo)
 ld (hl),a
 ld ix,snd_ch
 call ch_tick
 ld ix,snd_ch+16
 call ch_tick
 ld ix,snd_ch+32
 call ch_tick
 ld ix,snd_ch+48
 call drum_tick
.noread:
 ld ix,snd_ch
 call ch_frame
 ld ix,snd_ch+16
 call ch_frame
 ld hl,(snd_sfx_ptr)
 ld a,h
 or l
 ld a,0
 jr z,.own
 ld a,(snd_sfx_fl)
.own:
 ld (snd_duck),a
 bit 0,a
 jr nz,.n2
 ld ix,snd_ch+32
 call ch_frame
.n2:
 ld a,(snd_duck)
 bit 1,a
 call z,drum_frame
.nomus:
 ld hl,(snd_sfx_ptr)
 ld a,h
 or l
 ret z
 ld e,(hl)
 inc hl
 ld d,(hl)
 inc hl
 ld a,d
 cp $FF
 jr z,.sfxend
 ld a,(snd_sfx_fl)
 bit 0,a
 jr z,.notone
 ld a,e
 and 15
 or $C0
 out (PSG_PORT),a
 ld a,e
 srl d
 rra
 srl d
 rra
 srl d
 rra
 srl d
 rra
 and $3F
 out (PSG_PORT),a
 ld a,(hl)
 and 15
 or $D0
 out (PSG_PORT),a
.notone:
 inc hl
 ld a,(snd_sfx_fl)
 bit 1,a
 jr z,.nonoise
 ld a,(hl)
 cp $FF
 jr z,.nctl
 and 7
 or $E0
 out (PSG_PORT),a
.nctl:
 inc hl
 ld a,(hl)
 and 15
 or $F0
 out (PSG_PORT),a
 inc hl
 ld (snd_sfx_ptr),hl
 ret
.nonoise:
 inc hl
 inc hl
 ld (snd_sfx_ptr),hl
 ret
.sfxend:
 ld hl,0
 ld (snd_sfx_ptr),hl
 xor a
 ld (snd_sfx_pri),a
 ld a,(snd_sfx_fl)
 bit 0,a
 jr z,.e1
 push af
 ld a,$DF
 out (PSG_PORT),a
 pop af
.e1:
 bit 1,a
 ret z
 ld a,$FF
 out (PSG_PORT),a
 ret

; --- read events for a tone channel at tick boundary ---
ch_tick:
 ld a,(ix+CH_ON)
 or a
 ret z
 dec (ix+CH_DUR)
 ret nz
 ld l,(ix+CH_PTR)
 ld h,(ix+CH_PTR+1)
.ev:
 ld a,(hl)
 inc hl
 cp $F0
 jr c,.note
 cp $FF
 jr z,.loop
 cp $FE
 jr z,.end
 cp $F0
 jr z,.vol
 cp $F1
 jr z,.env
 ; $F3 arpeggio
 ld a,(hl)
 inc hl
 ld (ix+CH_ARP),a
 jr .ev
.vol:
 ld a,(hl)
 inc hl
 ld (ix+CH_VOL),a
 jr .ev
.env:
 ld a,(hl)
 inc hl
 ld (ix+CH_ENV),a
 jr .ev
.loop:
 ld l,(ix+CH_START)
 ld h,(ix+CH_START+1)
 jr .ev
.end:
 ld (ix+CH_ON),0
 ld (ix+CH_ATT),15
 dec hl
 ld (ix+CH_PTR),l
 ld (ix+CH_PTR+1),h
 ld a,(ix+CH_NUM)
 jp ch_mute
.note:
 ld b,a
 ld a,(hl)
 inc hl
 ld (ix+CH_DUR),a
 ld (ix+CH_PTR),l
 ld (ix+CH_PTR+1),h
 ld a,b
 or a
 jr z,.rest
 ld (ix+CH_NOTE),a
 ld a,(ix+CH_VOL)
 ld (ix+CH_ATT),a
 ld (ix+CH_ENVT),0
 ld (ix+CH_ARPI),0
 ret
.rest:
 ld (ix+CH_ATT),15
 ret

ch_mute:
 rrca
 rrca
 rrca
 or $9F
 out (PSG_PORT),a
 ret

; --- per-frame output for a tone channel ---
ch_frame:
 ld a,(ix+CH_ON)
 or a
 ret z
 inc (ix+CH_ENVT)
 ld a,(ix+CH_ENV)
 or a
 jr z,.envdone
 ld b,7               ; 1: slow decay every 8 frames (stops at vol+5)
 cp 1
 jr z,.e1
 ld b,1               ; 2: staccato every 2 frames
 cp 2
 jr z,.e1
 ld b,0               ; 3: pluck, every frame
.e1:
 ld a,(ix+CH_ENVT)
 and b
 jr nz,.envdone
 ld a,(ix+CH_ATT)
 cp 15
 jr z,.envdone
 ld c,a
 ld a,(ix+CH_ENV)
 cp 1
 ld a,c
 jr nz,.inc
 ld a,(ix+CH_VOL)
 add a,5
 cp c
 jr z,.envdone
 jr c,.envdone
.inc:
 inc (ix+CH_ATT)
.envdone:
 ; note (+ arpeggio offset)
 ld a,(ix+CH_NOTE)
 ld c,a
 ld a,(ix+CH_ARP)
 or a
 jr z,.noarp
 add a,a
 add a,(ix+CH_ARP)    ; *3
 ld e,a
 ld d,0
 ld hl,arp_tab-3
 add hl,de
 ld a,(ix+CH_ARPI)
 ld e,a
 add hl,de
 ld a,(hl)
 add a,c
 ld c,a
 ld a,(ix+CH_ARPI)
 inc a
 cp 3
 jr c,.ai
 xor a
.ai:
 ld (ix+CH_ARPI),a
.noarp:
 ld a,c
 cp 64
 jr c,.ok
 ld a,63
.ok:
 add a,a
 ld e,a
 ld d,0
 ld hl,note_periods
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
 ex de,hl
 ld a,(ix+CH_NUM)
 rrca
 rrca
 rrca
 ld c,a
 ld a,l
 and 15
 or c
 or $80
 out (PSG_PORT),a
 ld a,l
 srl h
 rra
 srl h
 rra
 srl h
 rra
 srl h
 rra
 and $3F
 out (PSG_PORT),a
 ld a,(ix+CH_ATT)
 or c
 or $90
 out (PSG_PORT),a
 ret

; arpeggio chords (semitone offsets, 3 steps per cycle)
arp_tab:
 db 0,3,7       ; 1 minor
 db 0,4,7       ; 2 major
 db 0,7,12      ; 3 power / octave
 db 0,3,10      ; 4 minor 7
 db 0,1,7       ; 5 phrygian cluster
 db 0,12,24     ; 6 octaves
 db 0,5,7       ; 7 sus4
 db 0,3,6       ; 8 diminished

; --- drums ---
drum_tick:
 ld a,(ix+CH_ON)
 or a
 ret z
 dec (ix+CH_DUR)
 ret nz
 ld l,(ix+CH_PTR)
 ld h,(ix+CH_PTR+1)
.ev:
 ld a,(hl)
 inc hl
 cp $FF
 jr nz,.n1
 ld l,(ix+CH_START)
 ld h,(ix+CH_START+1)
 jr .ev
.n1:
 cp $FE
 jr nz,.n2
 ld (ix+CH_ON),0
 ld (ix+CH_ATT),15
 ret
.n2:
 ld b,a
 ld a,(hl)
 inc hl
 ld (ix+CH_DUR),a
 ld (ix+CH_PTR),l
 ld (ix+CH_PTR+1),h
 ld a,b
 or a
 ret z
 dec a
 add a,a
 add a,a
 ld e,a
 ld d,0
 ld hl,drum_defs
 add hl,de
 ld a,(hl)
 ld (ix+CH_PER),a
 inc hl
 ld a,(hl)
 ld (ix+CH_ATT),a
 inc hl
 ld a,(hl)
 ld (ix+CH_ENV),a
 ld (ix+CH_ARPI),1     ; new hit -> write ctl
 ret
drum_defs:      ; ctl, start att, decay
 db 6,2,3,0     ; kick: white noise, low rate
 db 5,3,2,0     ; snare
 db 4,9,4,0     ; closed hat
 db 4,4,1,0     ; crash
 db 4,7,2,0     ; open hat

drum_frame:
 ld ix,snd_ch+48
 ld a,(ix+CH_ON)
 or a
 ret z
 ld a,(ix+CH_ARPI)
 or a
 jr z,.nohit
 ld (ix+CH_ARPI),0
 ld a,(ix+CH_PER)
 or $E0
 out (PSG_PORT),a
.nohit:
 ld a,(ix+CH_ATT)
 cp 15
 jr nc,.out
 add a,(ix+CH_ENV)
 cp 15
 jr c,.ok
 ld a,15
.ok:
 ld (ix+CH_ATT),a
.out:
 ld a,(ix+CH_ATT)
 or $F0
 out (PSG_PORT),a
 ret
