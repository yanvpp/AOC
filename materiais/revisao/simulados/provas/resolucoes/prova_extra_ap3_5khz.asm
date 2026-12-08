.INCLUDE <m328Pdef.inc>

.EQU SAIDA	= PB4
.EQU LED_STATUS = PB5
.EQU BOTAO	= PD2
    
.DSEG
.ORG SRAM_START
    ativo: .byte 1
.CSEG
    
.ORG 0x0000        ; Reset vector
  rjmp setup
  
.ORG 0x0002	   ; Vetor do INT0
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
    sbi DDRB, SAIDA	  ; configura PB4 como saída
    sbi DDRB, LED_STATUS  ; configura PB5 como saída
    cbi DDRD, BOTAO	  ; configura PD2 como entrada
    
    ; define valores iniciais
    cbi PORTB, SAIDA	  ; desliga SAIDA
    cbi PORTB, LED_STATUS ; desliga LED_STATUS
    sbi PORTD, BOTAO	  ; habilita o pull-up do botão (para evitar ruído)
			  ; ... botão pressionado = 0, solto = 1
    clr r16		  ; r16 = 0
    sts ativo, r16	  ; ativo = r16 (0) =>  inicia indicando "desligado"
    
    ; configuração do temporizador/contador com o modo CTC
    ldi r16, 199	 ; "TOP" = 199
    out OCR0A, R16
    ldi R16, 0b0000_0010 ; WGM01 = 1 e WGM00 = 0 (WGM02 = 0 no TCCR0B) -> modo CTC
    out TCCR0A, R16
    ldi R16, 0b0000_0010
    sts TIMSK0, R16	 ; habilita a interrupção por comparação A
    
    ; configuração da interrupção INT0
    ldi r16, 0b0000_0010 ; r16 = 2
    sts EICRA, r16	 ; configura pino sensível à borda de descida
    sbi EIMSK, INT0	 ; habilita a INT0
    
    sei			 ; habilita as interrupções globais
    
main:
    rjmp main
    
;-------------------------------------------------
; Rotina de Interrupção (ISR) da INT0
;------------------------------------------------- 
isr_int0:
    ; salva contexto
    push r16
    in r16, SREG
    push r16
    
    lds r16, ativo	    ; r16 = ativo
    cpi r16, 1		    ; verifica se o LED estava ligado
    breq isr_ativo	    ; se sim, executa a sub-rotina para o LED ativo
    rjmp isr_inativo	    ; se não, executa a sub-rotina para o LED inativo
    
isr_ativo:
    clr r16		    ; r16 = 0
    sts ativo, r16	    ; ativo = r16 (0)
    out TCCR0B, r16	    ; para o TC/0
    out TCNT0, r16	    ; zera TCNT0
    cbi PORTB, SAIDA	    ; apaga SAIDA (= 0)
    cbi PORTB, LED_STATUS   ; apaga LED_STATUS (= 0)
    
    rjmp fim_isr_int0

isr_inativo:
    ldi r16, 1		    ; r16 = 1
    sts ativo, r16	    ; ativo = r16 (1)
    sbi PORTB, LED_STATUS   ; acende LED_STATUS (= 1)
    clr r16		    ; r16 = 0
    out TCNT0, r16	    ; zera TCNT0
    ldi r16, 0b0000_0010    ; r16 = 8
    out TCCR0B, r16	    ; ativo TC/0 com prescaler = 8    
    
    rjmp fim_isr_int0
    
fim_isr_int0:
    ; restaura contexto
    pop r16
    out SREG, r16
    pop r16
    
    reti
    
;-------------------------------------------------
; ISR do T/C0 Compare Match A
;-------------------------------------------------    
isr_tc0a:
    sbi PINB, SAIDA	   ; inverte o estado do PB4
    
    reti		   ; retorna