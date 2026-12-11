;-------------------------------------------------------------------------------
; --- TANYTERM ---
;-------------------------------------------------------------------------------
; BASIC stub
.segment "LOADADDR"
.word $1001

.segment "BASIC"

.word nextline
.word 0
.byte $9E, "4109", 0
nextline:
.word 0

.segment "CODE"
.export _start

; KERNAL routines
CHKIN   = $FFC6                     ; change input channel
CHKOUT  = $FFC9                     ; change output channel
CHRIN   = $FFCF                     ; character in
CHROUT  = $FFD2                     ; character out
CLALL   = $FFE7                     ; close all open channels
CLOSE   = $FFC3                     ; close a specific channel
CLRCHN  = $FFCC                     ; reset all channels to default
GETIN   = $FFE4                     ; get a char
OPEN    = $FFC0                     ; open file for input/output
SETLFS  = $FFBA                     ; set logical file parameters
SETNAM  = $FFBD                     ; set logical file name

; addresses
RINONE  = $A9                       ; 169 - RS232 start bit

;-------------------------------------------------------------------------------
; --- MAIN FUNCTION ---
;-------------------------------------------------------------------------------
_start:
    lda #$08
    sta $900F                       ; set screen black with black border

    lda #<BANNER
    ldx #>BANNER
    jsr print                       ; display TanyTerm banner

    jsr open_comms                  ; open modem channel

    jsr cursor_on                   ; turn on the text cursor

xlocal:
    jsr GETIN                       ; get a char from the keyboard
    cmp #$00
    beq xremote                     ; jump to xremote if no char ($00)
    cmp #$88
    beq exit                        ; jump to exit if F7 pressed ($88)
    pha                             ; otherwise push char onto the stack
    ldx #$05
    jsr CHKOUT                      ; switch output to channel $05 (modem)
    pla                             ; pull char back off stack
    jsr CHROUT                      ; send char out modem channel
    jsr CLRCHN                      ; reset channels to default (screen + keyboard)

xremote:
    ldx #$05
    jsr CHKIN                       ; siwtch input to channel $05 (modem)
    jsr GETIN                       ; get a char
    pha                             ; push char onto the stack
    jsr CLRCHN                      ; reset channels
    pla                             ; pull char back off stack
    cmp #$00                        ; compare to $00 = no char
    beq xlocal                      ; if no char, branch back to xlocal
    cmp #$07                        ; compare to $07 = bell 
    bne no_beep                     ; if not bell, branch to no_beep
    jsr beep                        ; otherwise... well... BEEP!
    jmp xlocal                      ; and then jump back to xlocal
no_beep:
    jsr cursor_off                  ; turn the text cursor off
    jsr CHROUT                      ; output char to the screen
    jsr cursor_on                   ; turn the text cursor back on
    jmp xlocal                      ; jump back to xlocal

exit:
    jsr cursor_off                  ; turn off cursor
    jsr close_comms                 ; close modem channel
    rts                             ; return to BASIC

;-------------------------------------------------------------------------------
; --- PRINT ---
;-------------------------------------------------------------------------------
; AC = low byte, XR = high byte
print:
    sta $FC                         ; store low byte into 252 (zero page)
    stx $FD                         ; store high byte into 253 (zero page)
    ldy #$00                        ; initialize YR counter at zero

pr_next_char:
    lda ($FC),y                     ; get next char using indirect index
    beq pr_done                     ; if zero, then branch to done

    jsr CHROUT                      ; output char

    iny                             ; increment the counter
    bne pr_next_char                ; branch back for the next char

pr_done:
    rts                             ; return from subroutine    

;-------------------------------------------------------------------------------
; --- CURSOR ON ---
;-------------------------------------------------------------------------------
cursor_on:
    ldy #$00
    sty $D4                         ; clear quote mode flag (212)
    sty $D8                         ; clear insert mode count (216)
    sty $CC                         ; turn on cursor (204)
    rts                             ; return from subroutine

;-------------------------------------------------------------------------------
; --- CURSOR OFF ---
;-------------------------------------------------------------------------------
cursor_off:
    ldy $CC                         ; check cursor flash flag (204)
    cpy #$00
    bne cs_off_exit                 ; skip if already non-zero (disabled)

    ldy #$01
    sty $CD                         ; set blink timeer countdown (205) to 1

cs_off_wait:
    ldy $CF                         ; check blink phase flag (207)
    cpy #$00
    bne cs_off_wait                 ; wait unti it is off (0)

cs_off_exit:
    ldy #$FF
    sty $CC                         ; set cursor flash flag (204) to off ($FF)

    rts                             ; return from subroutine

;-------------------------------------------------------------------------------
; --- BEEP ---
;-------------------------------------------------------------------------------
beep:
    ldx #$0F
    stx $900E                       ; turn speaker volume on
    ldx #$00
    stx $900D                       ; turn off noise generator
    ldx #$E6
    stx $900C                       ; turn on voice 3
    ldx #$00
    stx $00A2                       ; reset Jiffy clock

    ldy #$01                        ; set YR for length of pause (approx 1/3 sec)
    jsr pause

    ldx #$00
    stx $900C                       ; turn off speaker voice
    stx $900E                       ; turn off speaker volume

    rts                             ; return from subroutine

;-------------------------------------------------------------------------------
; --- OPEN COMMS ---
;-------------------------------------------------------------------------------
; open RS232 on user port based on PARAMS variable (see bottom of this file)
open_comms:
    lda #$05                        ; close modem if it is currently open
    jsr CLOSE               

    lda #$05                        ; logical file number
    ldx #$02                        ; device number (2 = modem)
    ldy #$03                        ; command 
    jsr SETLFS

    lda #$02                        ; len of file name
    ldx #<PARAMS                    ; low byte of file name
    ldy #>PARAMS                    ; high byte of file name
    jsr SETNAM

    jsr OPEN                        ; open modem channel

    lda #$C0                        ; load 192 into AC
    sta RINONE                      ; store 192 into 169 (init RINONE)

    ldy #$01                        ; pause for 1/3 sec
    jsr pause                       ; call pause

    ldx #$05                        ; load modem logical FN
    jsr CHKIN                       ; switch input to modem
    jsr GETIN                       ; get a char (toss a null)
    jsr CLRCHN                      ; reset I/O to default

    rts                             ; return from subroutine

;-------------------------------------------------------------------------------
; --- CLOSE COMMS ---
;-------------------------------------------------------------------------------
close_comms:

    lda #$05                        ; close modem channel
    jsr CLOSE

    rts                             ; return from subroutine

;-------------------------------------------------------------------------------
; --- PAUSE ---
;-------------------------------------------------------------------------------
; pauses system for 1/3 of a second for one cycle
; populate Y register with number of cycles. 3 = 1 sec, 15 = 5 sec, 30 = 10 sec
pause:
    sty TEMP                        ; store count into TEMP
    ldy #$00                        ; reset counter to zero 

pause_loop:
    ldx #$00                        ; load zero into XR
    stx $A2                         ; store zero into low byte of Jiffy clock
pause_wait:
    ldx $A2                         ; check low byte of Jiffy clock
    cpx #$14                        ; have 20 Jiffies elapsed (1/3 sec)?
    bcc pause_wait                  ; if no, then keep waiting...

    iny                             ; increment Y register
    cpy TEMP                        ; compare YR to TEMP
    bcc pause_loop                  ; if less than YR then loop back

    rts                             ; return from subroutine

;-------------------------------------------------------------------------------
; --- DATA ---
;-------------------------------------------------------------------------------
BANNER:
    .byte $93, $0E, $05, $12, "TANY", $92, "TERM", $0D, $0D, $00

TEMP:
    .byte $00

PARAMS:
    .byte $08,$00                   ; 8 = 1200 baud, 0 = no parity, 8N1
                                    ; replace 8 with 6 to get 300 baud