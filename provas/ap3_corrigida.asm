.INCLUDE <m328Pdef.inc>
    
.EQU botao = PD2
.EQU LED   = PB5
    
.ORG 0x0000        ; Reset vector
  rjmp setup
  
.ORG 0X0002	   ; Vetor INT0
  rjmp isr_int0
  
.ORG 0x001C        ; Vetor do TIMER0 COMPA (Comparação A)
  rjmp isr_tc0a

.ORG 0x0034
setup:
    ; inicializa a pilha
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16
    
    ; configura pinos
    sbi DDRB, LED      ; configura o pino PB5 como saída
  
    cbi DDRD, botao    ; configura o pino PD2 como entrada
    sbi PORTD, botao   ; habilita o pull-up do botão (para evitar ruído)
		       ; ... botão pressionado = 0, solto = 1
  
    cbi PORTB, LED     ; coloca o pino PB5 em 0V (desliga o LED)

    ; configuração do temporizador/contador com o modo CTC
    ldi r16, 39		 ; TOP = 39
    out OCR0A, R16
    ldi R16, 0b0000_0010 ; WGM01 = 1 e WGM00 = 0 (WGM02 = 0 no TCCR0B) -> modo CTC
    out TCCR0A, R16
    ldi R16, 0b0000_0010
    sts TIMSK0, R16	 ; habilita a interrupção por comparação A
    
    ; configuração da interrupção INT0
    ldi r16, 0x01	; r16 = 1
    sts EICRA, r16	; configura pino sensível à qualquer mudança lógica
    sbi EIMSK, INT0	; habilita a INT0
    
    sei			 ; habilita as interrupções globais

main:
    rjmp main
    
;-------------------------------------------------
; Rotina de Interrupção (ISR) da INT0
;-------------------------------------------------    
isr_int0:
    PUSH R16             ; salva o contexto
    IN R16, SREG
    PUSH R16
    
    sbic PIND, botao		; botão pressionado? (= 0)
    rjmp isr_botao_solto	; não! executa a rotina do botão solto
    rjmp isr_botao_pressed	; sim! executa a rotina do botão pressionado
    
isr_botao_pressed:
    clr r16		; r16 = 0
    out TCNT0, r16	; zera TCNT0 para iniciar o primeiro pulso completo
    ldi r16, 0b0000_0001
    out TCCR0B, r16	; liga o TC/0 com prescaler 1 (sem prescaler)
    
    rjmp fim_isr_int0

isr_botao_solto:
    clr r16		; r16 = 0
    out TCCR0B, r16	; para o TC/0
    out TCNT0, r16	; zera TCNT0
    cbi PORTB, LED	; apaga o LED
    
    rjmp fim_isr_int0

fim_isr_int0:
    pop r16
    out SREG, r16    ; restaura o contexto
    pop r16
    
    reti
    
isr_tc0a:
    sbi PINB, LED   ; inverte o estado do pino
    
    reti