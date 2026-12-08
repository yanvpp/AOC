;=============================================================================
; Pisca LED com T/C0 em Modo Normal (Overflow) - ATmega328P @ 16 MHz
; Prescaler = 1024 -> t_estouro = (256 * 1024) / 16 MHz = 16,384 ms
; 62 estouros -> 62 * 16,384 ms = 1.015,81 ms (~1 s)
;=============================================================================
.INCLUDE <m328Pdef.inc>

.EQU LED = PB5

.DSEG
.ORG SRAM_START
    contagem: .BYTE 1        ; contador de estouros do T/C0 na SRAM

.CSEG
.ORG 0x0000                  ; Vetor de Reset
    rjmp setup

.ORG 0x0020                  ; Vetor do estouro do T/C0 (TIMER0 OVF)
    rjmp isr_tc0

.ORG 0x0034                  ; Primeiro endereço livre após os vetores
setup:
    ; Inicializa a pilha (SP = RAMEND)
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16

    ; Configura pinos
    sbi  DDRB, LED           ; configura PB5 como saída
    cbi  PORTB, LED          ; desliga o LED

    ; Inicializa contador na SRAM
    clr  r16
    sts  contagem, r16       ; contagem = 0

    ; Configura T/C0 em Modo Normal (WGM02:00 = 000) com prescaler 1024
    clr  r16
    out  TCCR0A, r16         ; garante modo Normal
    out  TCNT0, r16          ; zera contador de hardware
    ldi  r16, 0b0000_0001    ; TOIE0 = 1 (habilita int. por estouro)
    sts  TIMSK0, r16         ; TIMSK0 está na área estendida -> usar STS
    ldi  r16, 0b0000_0101    ; CS02:00 = 101 -> prescaler 1024 (inicia T/C0)
    out  TCCR0B, r16

    sei                      ; habilita as interrupções globais

main:
    rjmp main

;-----------------------------------------------------------------------------
; ISR do T/C0 Overflow (ocorre a cada 16,384 ms @ 16 MHz, prescaler 1024)
;-----------------------------------------------------------------------------
isr_tc0:
    push r16                 ; salva contexto (R16 e SREG)
    in   r16, SREG
    push r16

    lds  r16, contagem       ; carrega contador da SRAM
    inc  r16
    cpi  r16, 62             ; completou 62 estouros (~1,016 s)?
    brne salva_contagem
    sbi  PINB, LED           ; inverte o estado do LED (toggle)
    clr  r16                 ; zera contador

salva_contagem:
    sts  contagem, r16       ; atualiza contador na SRAM

    pop  r16                 ; restaura contexto (ordem inversa)
    out  SREG, r16
    pop  r16
    reti
