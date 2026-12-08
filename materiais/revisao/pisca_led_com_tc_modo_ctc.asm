;=============================================================================
; Pisca LED com T/C0 em Modo CTC (Compare Match A) - ATmega328P @ 16 MHz
; Prescaler = 1024, TOP (OCR0A) = 124 -> t_comp = (125 * 1024) / 16 MHz = 8 ms
; 125 interrupções -> 125 * 8 ms = 1.000 ms (1 segundo exato)
;=============================================================================
.INCLUDE <m328Pdef.inc>

.EQU LED = PB5

.DSEG
.ORG SRAM_START
    contagem: .BYTE 1        ; contador de interrupções CTC na SRAM

.CSEG
.ORG 0x0000                  ; Vetor de Reset
    rjmp setup

.ORG 0x001C                  ; Vetor do TIMER0 COMPA (Comparação A)
    rjmp isr_tc0a

.ORG 0x0034                  ; Primeiro endereço livre após os vetores
setup:
    ; Inicializa a pilha (SP = RAMEND)
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16

    ; Configura pinos
    sbi  DDRB, LED           ; PB5 como saída
    cbi  PORTB, LED          ; desliga LED

    ; Inicializa contador na SRAM
    clr  r16
    sts  contagem, r16       ; contagem = 0

    ; Configura T/C0 em Modo CTC (WGM02:00 = 010) com TOP = OCR0A = 124
    clr  r16
    out  TCNT0, r16          ; zera contador de hardware
    ldi  r16, 124            ; TOP = 124 (125 contagens -> 8 ms com ÷1024)
    out  OCR0A, r16
    ldi  r16, 0b0000_0010    ; WGM01 = 1, WGM00 = 0 -> modo CTC
    out  TCCR0A, r16
    ldi  r16, 0b0000_0010    ; OCIE0A = 1 (habilita int. comparação A)
    sts  TIMSK0, r16         ; TIMSK0 está na área estendida -> usar STS
    ldi  r16, 0b0000_0101    ; CS02:00 = 101 -> prescaler 1024 (inicia T/C0)
    out  TCCR0B, r16

    sei                      ; habilita as interrupções globais

main:
    rjmp main

;-----------------------------------------------------------------------------
; ISR do T/C0 Compare Match A (ocorre a cada 8 ms exatos @ 16 MHz)
;-----------------------------------------------------------------------------
isr_tc0a:
    push r16                 ; salva contexto (R16 e SREG)
    in   r16, SREG
    push r16

    lds  r16, contagem       ; carrega contador da SRAM
    inc  r16
    cpi  r16, 125            ; completou 125 interrupções (1 s exato)?
    brne salva_contagem
    sbi  PINB, LED           ; inverte o LED a cada 1 segundo exato
    clr  r16                 ; zera contador

salva_contagem:
    sts  contagem, r16       ; atualiza contador na SRAM

    pop  r16                 ; restaura contexto (ordem inversa)
    out  SREG, r16
    pop  r16
    reti
