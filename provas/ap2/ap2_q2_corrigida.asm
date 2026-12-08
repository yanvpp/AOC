.INCLUDE <m328Pdef.inc>
    
.EQU botao_JUNTOS    = PD2
.EQU botao_ALTERNADO = PD3
.EQU L1		     = PD1
.EQU L0		     = PD0

.DSEG
.ORG SRAM_START
    V_JUNTOS:	 .BYTE 1
    V_ALTERNADO: .BYTE 1
.CSEG
 
.MACRO salva_contexto
    push r17         ; salva r17,
    push r18         ; ... r18,
    in   r17, SREG   ;
    push r17         ; ... e SREG na pilha
.ENDMACRO
    
.MACRO restaura_contexto
    pop r17
    out SREG, r17    ; restaura SREG,
    pop r18          ; ... r18,
    pop r17          ; ... r17 da pilha    
.ENDMACRO    

.ORG 0x0000        ; Reset vector
  rjmp setup
  
.ORG 0X002	   ; vetor da INT0
    rjmp isr_int0
    
.ORG 0x004	   ; vetor da INT1
    rjmp isr_int1

.ORG 0x0034
setup:
    ; inicializa a pilha
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16
    
    ; configura pinos
    sbi DDRD, L1	; configura o pino PD1 como saída
    sbi DDRD, L0	; configura o pino PD0 como saída
    
    sbi PORTD, L1	; L1 = 1 => apagado
    sbi PORTD, L0	; L0 = 1 => apagado
    
    cbi DDRD, botao_JUNTOS     ; configura o pino PD2 como entrada
    cbi DDRD, botao_ALTERNADO  ; configura o pino PD3 como entrada
    
    sbi PORTD, botao_JUNTOS    ; habilita o pull-up do PD2
    sbi PORTD, botao_ALTERNADO ; habilita o pull-up do PD3
    
    ; configura as interrupções INT0 e INT1
    ldi r16, 0x05	; carrega o valor da configuração desejada no auxiliar
    sts EICRA, r16	; configura pinos sensíveis à qualquer mudança lógica
    
    sbi EIMSK, INT0	; habilita a INT0
    sbi EIMSK, INT1	; habilita a INT1
    
    clr r16		; r16 = 0
    sts V_JUNTOS, r16   ; V_JUNTOS = 0
    sts V_ALTERNADO, r16; V_ALTERNADO = 0
    
    sei			; habilita I global
    
main:
    lds r16, V_JUNTOS
	    		    ; r16 <- X e se o botão JUNTOS estiver pressionado,
    tst r16		    ; (testa se é 0)
    brne juntos_pressed	    ; ... executa sub-rotina do botão JUNTOS
    
    lds r16, V_ALTERNADO
			       ; se o botão ALTERNADO estiver pressionado,
    tst r16		       ; (testa se é 0)
    brne alternado_pressed     ; ... executa sub-rotina do botão ALTERNADO
    
    ; caso ambos os botões estejam soltos, ambos os LEDs permanecem desligados
    sbi PORTD, L1	; L1 = 1 => apagado
    sbi PORTD, L0	; L0 = 1 => apagado
    
    rjmp main
    
juntos_pressed:
    cbi PORTD, L1	; L1 = 0 => aceso
    cbi PORTD, L0	; L0 = 0 => aceso
    
    ldi r19, 80
    rcall delay
    
    sbi PORTD, L1	; L1 = 1 => apagado
    sbi PORTD, L0	; L0 = 1 => apagado
    
    ldi r19, 80
    rcall delay
    
    rjmp main
    
alternado_pressed:
    cbi PORTD, L1	; L1 = 0 => aceso
    sbi PORTD, L0	; L0 = 1 => apagado
    
    ldi r19, 160
    rcall delay
    
    sbi PORTD, L1	; L1 = 1 => apagado
    cbi PORTD, L0	; L0 = 0 => aceso
    
    ldi r19, 160
    rcall delay
    
    rjmp main

;--------------------------------------------------------------
; SUB-ROTINA DE ATRASO Programável
; Depende do valor de R19 carregado antes da chamada.
; Ex.: R19 = 16  --> 200ms
;      R19 = 80  --> 1s
;--------------------------------------------------------------
delay:
    salva_contexto
    
    clr r17
    clr r18
loop:
    dec r17	    ; decrementa R17, começa com 0x00
    brne loop	    ; enquanto R17 > 0 fica decrementando o R17
    dec r18	    ; decrementa o R18, começa em 0x00
    brne loop       ; enquanto R18 > 0 volta a decrementar R18
    dec r19         ; decrementa R19
    brne loop       ; enquanto R19 > 0 volta ao loop
    
    restaura_contexto
    
    ret
    
;-------------------------------------------------
; Rotina de Interrupção (ISR) da INT0
;-------------------------------------------------
isr_int0:
    push r16
    in r16, SREG     ; salva o contexto
    push r16
    
    sbic PIND, botao_JUNTOS ; botão JUNTOS pressionado? (= 0)
    rjmp isr_juntos_solto   ; não! então executa a rotina do botão solto
    rjmp isr_juntos_pressed ; sim! então executa a rotina do botão pressionado

isr_juntos_solto:
    clr r16		      ; r16 = 0
    sts V_JUNTOS, r16	      ; V_JUNTOS = 0
    
    rjmp fim_isr_int0
    
isr_juntos_pressed:    
    ldi r16, 1		      ; r16 = 1
    sts V_JUNTOS, r16	      ; V_JUNTOS = 1
    
    rjmp fim_isr_int0	      ; apenas boa prática
    
fim_isr_int0:    
    pop r16
    out SREG, r16    ; restaura o contexto
    pop r16
    
    reti
    
;-------------------------------------------------
; Rotina de Interrupção (ISR) da INT1
;-------------------------------------------------
isr_int1:
    push r16
    in r16, SREG     ; salva o contexto
    push r16
    
    sbic PIND, botao_ALTERNADO ; botão ALTERNADO pressionado? (= 0)
    rjmp isr_alternado_solto   ; não! então executa a rotina do botão solto
    rjmp isr_alternado_pressed ;sim! então executa a rotina do botão pressionado
    
isr_alternado_solto:   
    clr r16		       ; r16 = 0
    sts V_ALTERNADO, r16       ; V_ALTERNADO = 0
    
    rjmp fim_isr_int1

isr_alternado_pressed:
    ldi r16, 1		       ; r16 = 1
    sts V_ALTERNADO, r16       ; V_ALTERNADO = 1
    
    rjmp fim_isr_int1	        ; apenas boa prática
    
fim_isr_int1:
    pop r16
    out SREG, r16    ; restaura o contexto
    pop r16
    
    reti