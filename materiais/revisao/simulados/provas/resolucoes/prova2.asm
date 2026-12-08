.INCLUDE <m328Pdef.inc>

.EQU LED	 = PB0
.EQU LED_PAR	 = PC0
.EQU botao_ATIVA = PD2
    
.DSEG
.ORG SRAM_START
  ativacoes: .byte 1
.CSEG
    
.ORG 0x0000        ; Reset vector
  rjmp setup
  
.ORG 0x0002	   ; Vetor da INT0
  rjmp isr_int0
  
.ORG 0x001C	   ; Vetor da COMPA
  rjmp isr_tc0a
  
.ORG 0x0034
setup:
    ; inicializa a pilha
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16
    
    ; configura pinos
    sbi DDRB, LED	    ; configura o pino PB0 como saída
    sbi DDRC, LED_PAR	    ; configura o pino PC0 como saída
    cbi DDRD, botao_ATIVA   ; configura o pino PD2 como entrada
    
    ; define valores iniciais
    cbi PORTB, LED	    ; apaga o LED (LED = 0)
    sbi PORTC, LED_PAR	    ; apaga o LED_PAR (LED_PAR = 1 na lógica invertida)
    sbi PORTD, botao_ATIVA  ; habilita o pull-up do botão (para evitar ruído)
			    ; ... botão pressionado = 0, solto = 1
    clr r16		    ; r16 = 0
    sts ativacoes, r16	    ; ativacoes = 0
    
    ; configura T/C0 no modo CTC
    ldi r16, 39		 ; "TOP" = 39
    out OCR0A, R16	 ; OCR0A = 39
    ldi R16, 0b0000_0010 ; WGM01 = 1 e WGM00 = 0 (WGM02 = 0 no TCCR0B) -> modo CTC
    out TCCR0A, R16
    ldi R16, 0b0000_0010
    sts TIMSK0, R16	 ; habilita a interrupção por comparação A
    
    ; configura INT0 sensível à qualquer mudança lógica
    ldi r16, 0x01	; r16 = 1
    sts EICRA, r16	; configura pino sensível à qualquer mudança lógica
    sbi EIMSK, INT0	; habilita a INT0
    
    sei			; habilita as interrupções globais
    
main:
    lds r20, ativacoes
    rcall atualiza_paridade
    rjmp main
    
atualiza_paridade:
    ; salva contexto
    push r20
    push r16
    in r16, SREG
    push r16
    
    ; testa paridade
    andi r20, 0x01
    cpi r20, 0
    breq par		; se o bit for zero, executa a rotina do par
    rjmp impar		; se for 1, executa a rotina do impar
    
par:
    sbi PORTC, LED_PAR	; apaga o LED_PAR (apaga com 1)
    rjmp fim_atualiza_paridade
    
impar:
    cbi PORTC, LED_PAR  ; acende o LED_PAR (acende com 0)
    rjmp fim_atualiza_paridade ; essa linha não precisa, apenas boa prática
    
fim_atualiza_paridade:
    ; restaura contexto
    pop r16
    out SREG, r16
    pop r16
    pop r20
    
    ret

isr_int0:
    ; salva contexto
    push r16
    in r16, SREG
    push r16
    
    sbic PIND, botao_ATIVA  ; botão_ATIVA pressionado? (= 0)
    rjmp isr_botao_solto    ; não! executa a rotina do botão solto
    rjmp isr_botao_pressed  ; sim! executa a rotina do botão pressionado    

isr_botao_solto:
    clr r16		; r16 = 0
    out TCCR0B, r16	; desliga T/C0
    clr r16		; r16 = 0
    out TCNT0, r16	; zera TCNT0
    cbi PORTB, LED	; apaga o LED    
    
    rjmp fim_isr_int0

isr_botao_pressed:
    clr r16		; r16 = 0
    out TCNT0, r16	; zera TCNT0
    lds r16, ativacoes	; r16 <- valor atual de ativacoes
    inc r16		; incrementa r16
    sts ativacoes, r16	; ativacoes <- r16 (incrementa ativacoes)
    ldi r16, 0b0000_0010
    out TCCR0B, r16	; liga o T/C0 com prescaler 8
    
    rjmp fim_isr_int0
    
fim_isr_int0:
    ; restaura contexto
    pop r16
    out SREG, r16
    pop r16
        
    reti
    
isr_tc0a: 
    sbi PINB, LED	; inverte o estado do LED (PB0)
    
    reti