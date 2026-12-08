;=============================================================================
; Pisca LED com T/C2 (8 bits) em Modo CTC (Compare Match A) - ATmega328P @ 16 MHz
; Prescaler = 1024 (CS22:20 = 111), TOP (OCR2A) = 124
;   t_comp = (124 + 1) * 1024 / 16 MHz = 8 ms exatos
;   125 interrupções -> 125 * 8 ms = 1.000 ms (1 segundo exato!)
;
; ATENÇÃO ÀS DIFERENÇAS DO T/C2 EM RELAÇÃO AO T/C0:
;   1) TODOS os registradores do T/C2 (TCCR2A, TCCR2B, TCNT2, OCR2A, TIMSK2)
;      ficam na área estendida (>= 0x60) -> use SEMPRE STS / LDS (NUNCA OUT)!
;   2) Tabela de prescaler (CS22:20 em TCCR2B) é DIFERENTE do T/C0:
;        000 = parado | 001 = ÷1   | 010 = ÷8   | 011 = ÷32
;        100 = ÷64    | 101 = ÷128 | 110 = ÷256 | 111 = ÷1024
;      (Dica extra do T/C2: ÷128 com OCR2A = 124 gera 1 ms exato!)
;   3) Vetor do T/C2 Compare Match A: 0x000E (TIMER2 COMPA)
;=============================================================================
.INCLUDE <m328Pdef.inc>

.EQU LED = PB5

.DSEG
.ORG SRAM_START
    contagem: .BYTE 1        ; contador de interrupções CTC na SRAM

.CSEG
.ORG 0x0000                  ; Vetor de Reset
    rjmp setup

.ORG 0x000E                  ; Vetor do TIMER2 COMPA (Comparação A)
    rjmp isr_tc2a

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

    ; Inicializa contador na SRAM
    clr  r16
    sts  contagem, r16       ; contagem = 0

    ; Configura T/C2 em Modo CTC (WGM22:20 = 010) com TOP = OCR2A = 124
    clr  r16
    sts  TCNT2, r16          ; zera contador de hardware (STS obrigatório!)
    ldi  r16, 124            ; TOP = 124 (125 contagens -> 8 ms com ÷1024)
    sts  OCR2A, r16          ; OCR2A = 0xB3 -> STS obrigatório!
    ldi  r16, 0b0000_0010    ; WGM21 = 1, WGM20 = 0 -> modo CTC
    sts  TCCR2A, r16         ; TCCR2A = 0xB0 -> STS obrigatório!
    ldi  r16, 0b0000_0010    ; OCIE2A = 1 (habilita int. comparação A)
    sts  TIMSK2, r16         ; TIMSK2 = 0x70 -> STS obrigatório!
    ldi  r16, 0b0000_0111    ; CS22:20 = 111 -> prescaler 1024 no T/C2!
    sts  TCCR2B, r16         ; inicia contagem (STS obrigatório!)

    sei                      ; habilita as interrupções globais

main:
    rjmp main

;-----------------------------------------------------------------------------
; ISR do T/C2 Compare Match A (ocorre a cada 8 ms exatos @ 16 MHz)
;-----------------------------------------------------------------------------
isr_tc2a:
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
