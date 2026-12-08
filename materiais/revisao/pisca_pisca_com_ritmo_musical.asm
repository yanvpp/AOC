.INCLUDE <m328Pdef.inc>

.EQU LED_VERDE    = PB0
.EQU LED_VERMELHO = PB1
.EQU LED_MODO     = PC0
.EQU BOTAO        = PD2

.DSEG
.ORG SRAM_START
    modo:     .byte 1
    contagem: .byte 1
    limite:   .byte 1

.CSEG
.ORG 0x0000             ; Vetor de Reset
    rjmp setup

.ORG 0x0002             ; Vetor da INT0
    rjmp isr_int0

.ORG 0x001C             ; Vetor do TIMER0 COMPA
    rjmp isr_tc0a

.ORG 0x0034
setup:
    ; inicializa a pilha
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16

    ; configura direções dos pinos
    sbi  DDRB, LED_VERDE      ; PB0 como saída
    sbi  DDRB, LED_VERMELHO   ; PB1 como saída
    sbi  DDRC, LED_MODO       ; PC0 como saída
    cbi  DDRD, BOTAO          ; PD2 como entrada

    ; estado inicial dos pinos
    cbi  PORTB, LED_VERDE     ; LED verde apagado (0)
    cbi  PORTB, LED_VERMELHO  ; LED vermelho apagado (0)
    sbi  PORTC, LED_MODO      ; LED_MODO apagado (1 = ativo em baixo)
    sbi  PORTD, BOTAO         ; habilita pull-up interno (pressionado = 0)

    ; inicializa variáveis na SRAM
    clr  r16
    sts  modo, r16            ; modo = 0 (desligado)
    sts  contagem, r16        ; contagem = 0
    sts  limite, r16          ; limite = 0

    ; configura T/C0 em Modo CTC (inicia parado: TCCR0B = 0)
    ldi  r16, 124             ; TOP = 124 (8 ms @ 16 MHz com prescaler 1024)
    out  OCR0A, r16
    ldi  r16, 0b0000_0010     ; WGM01 = 1, WGM00 = 0 -> Modo CTC
    out  TCCR0A, r16
    ldi  r16, 0b0000_0010     ; OCIE0A = 1 -> habilita interrupção COMPA
    sts  TIMSK0, r16

    ; configura INT0 para borda de descida
    ldi  r16, 0b0000_0010     ; ISC01:00 = 10 -> borda de descida
    sts  EICRA, r16
    sbi  EIMSK, INT0          ; habilita INT0

    sei                       ; habilita interrupções globais

main:
    lds   r20, modo           ; passa modo como parâmetro em R20
    rcall atualiza_indicador
    rjmp  main

;-------------------------------------------------
; Sub-rotina: atualiza_indicador
; Entrada: R20 = modo atual (0, 1 ou 2)
;-------------------------------------------------
atualiza_indicador:
    push r16
    in   r16, SREG
    push r16

    cpi  r20, 2               ; está no modo 2 (Bate o Sino)?
    breq indicador_ligado

    sbi  PORTC, LED_MODO      ; modo 0 ou 1 -> apaga LED_MODO (PC0 = 1)
    rjmp fim_atualiza_indicador

indicador_ligado:
    cbi  PORTC, LED_MODO      ; modo 2 -> acende LED_MODO (PC0 = 0)

fim_atualiza_indicador:
    pop  r16
    out  SREG, r16
    pop  r16
    ret

;-------------------------------------------------
; ISR da INT0 (botão em borda de descida)
;-------------------------------------------------
isr_int0:
    push r16
    in   r16, SREG
    push r16

    ; avança modo ciclicamente: 0 -> 1 -> 2 -> 0
    lds  r16, modo
    inc  r16
    cpi  r16, 3
    brlo salva_modo
    clr  r16

salva_modo:
    sts  modo, r16

    cpi  r16, 0
    breq modo_desligado
    cpi  r16, 1
    breq modo_noite_feliz
    rjmp modo_bate_sino

modo_desligado:
    clr  r16
    out  TCCR0B, r16          ; para o T/C0 (CS02:00 = 000)
    out  TCNT0, r16           ; zera TCNT0
    sts  contagem, r16        ; zera contagem
    sts  limite, r16          ; zera limite
    cbi  PORTB, LED_VERDE     ; apaga PB0
    cbi  PORTB, LED_VERMELHO  ; apaga PB1
    rjmp fim_isr_int0

modo_noite_feliz:
    ldi  r16, 50              ; 50 * 8 ms = 400 ms (75 BPM)
    sts  limite, r16
    sbi  PORTB, LED_VERDE     ; inicia alternância: PB0 = 1
    cbi  PORTB, LED_VERMELHO  ; PB1 = 0
    clr  r16
    sts  contagem, r16        ; zera contagem
    out  TCNT0, r16           ; zera TCNT0 antes de ligar
    ldi  r16, 0b0000_0101     ; CS02:00 = 101 -> prescaler = 1024
    out  TCCR0B, r16
    rjmp fim_isr_int0

modo_bate_sino:
    ldi  r16, 25              ; 25 * 8 ms = 200 ms (150 BPM)
    sts  limite, r16
    sbi  PORTB, LED_VERDE     ; reinicia alternância: PB0 = 1
    cbi  PORTB, LED_VERMELHO  ; PB1 = 0
    clr  r16
    sts  contagem, r16        ; zera contagem
    out  TCNT0, r16           ; zera TCNT0
    ldi  r16, 0b0000_0101     ; garante T/C0 ligado (prescaler = 1024)
    out  TCCR0B, r16

fim_isr_int0:
    pop  r16
    out  SREG, r16
    pop  r16
    reti

;-------------------------------------------------
; ISR do T/C0 Compare Match A (base de 8 ms)
;-------------------------------------------------
isr_tc0a:
    push r16
    push r17
    in   r16, SREG
    push r16

    lds  r16, contagem
    inc  r16
    lds  r17, limite
    cp   r16, r17             ; contagem >= limite?
    brsh alterna_leds

    sts  contagem, r16
    rjmp fim_isr_tc0a

alterna_leds:
    clr  r16
    sts  contagem, r16        ; zera contagem
    sbi  PINB, LED_VERDE      ; inverte PB0
    sbi  PINB, LED_VERMELHO   ; inverte PB1

fim_isr_tc0a:
    pop  r16
    out  SREG, r16
    pop  r17
    pop  r16
    reti
