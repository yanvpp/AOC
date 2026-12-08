;=============================================================================
; Pisca LED com T/C1 (16 bits) em Modo CTC (Compare Match A) - ATmega328P @ 16 MHz
; Prescaler = 256, TOP (OCR1A) = 62499 (0xF423)
;   t_comp = (62499 + 1) * 256 / 16 MHz = 1,000000 s (1 segundo EXATO!)
;
; ATENÇÃO AO T/C1 EM MODO CTC:
;   1) TODOS os registradores do T/C1 exigem STS / LDS (área estendida).
;   2) O modo CTC do T/C1 usa WGM12 = 1 (bit 3 do TCCR1B -> 0b0000_1xxx),
;      e NÃO TCCR1A como no T/C0!
;   3) Para escrever OCR1A / TCNT1 (16 bits): byte ALTO (H) primeiro, depois BAIXO (L).
;   4) Para parar o timer mantendo CTC: STS TCCR1B com 0b0000_1000 (ou 0x00).
;=============================================================================
.INCLUDE <m328Pdef.inc>

.EQU LED       = PB5
.EQU TOP_TC1   = 62499       ; 1 s exato com prescaler 256 @ 16 MHz

.CSEG
.ORG 0x0000                  ; Vetor de Reset
    rjmp setup

.ORG 0x0016                  ; Vetor do T/C1 Compare Match A (TIMER1 COMPA)
    rjmp isr_tc1a

.ORG 0x0034                  ; Primeiro endereço livre após os vetores
setup:
    ; Inicializa a pilha (SP = RAMEND = 0x08FF)
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16

    ; Configura GPIO
    sbi  DDRB, LED           ; PB5 como saída
    cbi  PORTB, LED          ; inicia LED apagado

    ; Configura T/C1 em Modo CTC (WGM13:10 = 0100 -> WGM12 = 1 em TCCR1B)
    clr  r16
    sts  TCCR1A, r16         ; WGM11:10 = 00, saídas OC1A/OC1B desconectadas
    sts  TCNT1H, r16         ; zera TCNT1 (byte ALTO primeiro!)
    sts  TCNT1L, r16

    ldi  r16, HIGH(TOP_TC1)  ; carrega OCR1A = 62499 (byte ALTO primeiro!)
    sts  OCR1AH, r16
    ldi  r16, LOW(TOP_TC1)
    sts  OCR1AL, r16

    ldi  r16, 0b0000_0010    ; OCIE1A = 1 (habilita int. por comparação A)
    sts  TIMSK1, r16

    ldi  r16, 0b0000_1100    ; WGM12 = 1 (CTC) + CS12:10 = 100 (prescaler 256)
    sts  TCCR1B, r16         ; inicia contagem

    sei                      ; habilita interrupções globais

main:
    rjmp main

;-----------------------------------------------------------------------------
; ISR do T/C1 Compare Match A (ocorre a cada 1,000 s exato @ 16 MHz)
;-----------------------------------------------------------------------------
isr_tc1a:
    push r16                 ; salva contexto (R16 e SREG)
    in   r16, SREG
    push r16

    sbi  PINB, LED           ; inverte o estado do LED (toggle)

    pop  r16                 ; restaura contexto (ordem inversa)
    out  SREG, r16
    pop  r16
    reti
