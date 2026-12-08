;=============================================================================
; Pisca LED com T/C1 (16 bits) em Modo Normal (Overflow) - ATmega328P @ 16 MHz
; Prescaler = 256, TOP fixo = 65535 (0xFFFF)
;   t_estouro = (65536 * 256) / 16 MHz = 1,048576 s (~1 s em 1 único estouro)
;
; ATENÇÃO AO T/C1 (16 bits):
;   1) TODOS os registradores do T/C1 ficam na área estendida (>= 0x60):
;      use SEMPRE STS / LDS (NUNCA OUT / IN)!
;   2) Em escrita de registradores de 16 bits (TCNT1H/L, OCR1AH/L):
;      escreva SEMPRE o byte ALTO primeiro (H), depois o byte BAIXO (L).
;=============================================================================
.INCLUDE <m328Pdef.inc>

.EQU LED = PB5

.CSEG
.ORG 0x0000                  ; Vetor de Reset
    rjmp setup

.ORG 0x001A                  ; Vetor do T/C1 Overflow (TIMER1 OVF)
    rjmp isr_tc1_ovf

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

    ; Configura T/C1 em Modo Normal (WGM13:10 = 0000) com prescaler 256
    clr  r16
    sts  TCCR1A, r16         ; WGM11:10 = 00, saídas OC1A/OC1B desconectadas
    sts  TCNT1H, r16         ; zera TCNT1 (SEMPRE byte alto primeiro!)
    sts  TCNT1L, r16

    ldi  r16, 0b0000_0001    ; TOIE1 = 1 (habilita interrupção por overflow)
    sts  TIMSK1, r16

    ldi  r16, 0b0000_0100    ; WGM13:12 = 00, CS12:10 = 100 -> prescaler 256
    sts  TCCR1B, r16         ; escrever CS12:10 dá início à contagem

    sei                      ; habilita interrupções globais

main:
    rjmp main

;-----------------------------------------------------------------------------
; ISR do T/C1 Overflow (ocorre a cada 1,048576 s @ 16 MHz, prescaler 256)
; Obs.: se precisar de pré-carga exata (ex.: 1,000 s exato com ÷256 ->
;       TCNT1_init = 65536 - 62500 = 3036 = 0x0BDC), recarregue TCNT1H/L aqui.
;-----------------------------------------------------------------------------
isr_tc1_ovf:
    push r16                 ; salva contexto (R16 e SREG)
    in   r16, SREG
    push r16

    sbi  PINB, LED           ; inverte o estado do LED (toggle)

    pop  r16                 ; restaura contexto (ordem inversa)
    out  SREG, r16
    pop  r16
    reti
