;=============================================================================
; Pisca LED com T/C2 (8 bits) em Modo Normal (Overflow) - ATmega328P @ 16 MHz
; Prescaler = 1024 (CS22:20 = 111) -> t_estouro = (256 * 1024) / 16 MHz = 16,384 ms
; 62 estouros -> 62 * 16,384 ms = 1.015,81 ms (~1 s)
;
; ATENÇÃO ÀS DIFERENÇAS DO T/C2 EM RELAÇÃO AO T/C0:
;   1) TODOS os registradores do T/C2 (TCCR2A, TCCR2B, TCNT2, OCR2A, TIMSK2)
;      ficam na área estendida (>= 0x60) -> use SEMPRE STS / LDS (NUNCA OUT)!
;   2) Tabela de prescaler (CS22:20 em TCCR2B) é DIFERENTE do T/C0:
;        000 = parado | 001 = ÷1   | 010 = ÷8   | 011 = ÷32
;        100 = ÷64    | 101 = ÷128 | 110 = ÷256 | 111 = ÷1024
;   3) Vetores do T/C2:
;        0x000E = TIMER2 COMPA | 0x0010 = TIMER2 COMPB | 0x0012 = TIMER2 OVF
;=============================================================================
.INCLUDE <m328Pdef.inc>

.EQU LED = PB5

.DSEG
.ORG SRAM_START
    contagem: .BYTE 1        ; contador de estouros do T/C2 na SRAM

.CSEG
.ORG 0x0000                  ; Vetor de Reset
    rjmp setup

.ORG 0x0012                  ; Vetor do estouro do T/C2 (TIMER2 OVF)
    rjmp isr_tc2_ovf

.ORG 0x0034                  ; Primeiro endereço livre após os vetores
setup:
    ; Inicializa a pilha (SP = RAMEND = 0x08FF)
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16

    ; Configura GPIO
    sbi  DDRB, LED           ; configura PB5 como saída
    cbi  PORTB, LED          ; inicia LED apagado

    ; Inicializa contador na SRAM
    clr  r16
    sts  contagem, r16       ; contagem = 0

    ; Configura T/C2 em Modo Normal (WGM22:20 = 000) com prescaler 1024
    clr  r16
    sts  TCCR2A, r16         ; garante modo Normal (STS obrigatório!)
    sts  TCNT2, r16          ; zera contador de hardware (STS obrigatório!)
    ldi  r16, 0b0000_0001    ; TOIE2 = 1 (habilita int. por estouro)
    sts  TIMSK2, r16         ; TIMSK2 = 0x70 -> STS obrigatório!
    ldi  r16, 0b0000_0111    ; CS22:20 = 111 -> prescaler 1024 no T/C2!
    sts  TCCR2B, r16         ; inicia contagem (STS obrigatório!)

    sei                      ; habilita as interrupções globais

main:
    rjmp main

;-----------------------------------------------------------------------------
; ISR do T/C2 Overflow (ocorre a cada 16,384 ms @ 16 MHz, prescaler 1024)
;-----------------------------------------------------------------------------
isr_tc2_ovf:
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
