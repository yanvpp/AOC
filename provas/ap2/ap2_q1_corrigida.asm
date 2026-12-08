.INCLUDE <m328Pdef.inc>
    
.EQU botao_JUNTOS    = PD2
.EQU botao_ALTERNADO = PD3
.EQU L1		     = PD1
.EQU L0		     = PD0
    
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
    
    cbi DDRD, botao_JUNTOS    ; configura o pino PD2 como entrada
    cbi DDRD, botao_ALTERNADO ; configura o pino PD3 como entrada
    
    sbi DDRD, botao_JUNTOS    ; habilita o pull-up do PD2
    sbi DDRD, botao_ALTERNADO ; habilita o pull-up do PD3
    
    
main:
    ;====================================================
    ; ESTOU LENDO A PORTA D INTEIRA E MASCARANDO PARA
    ; TRABALHAR APENAS COM O STATUS DE CADA BOTÃO
    ; INDIVIDUALMENTE
    ;====================================================
    
    in r16, PIND	        ; r16 <- estado do botão JUNTOS
    andi r16, (1<<botao_JUNTOS) ; se o botão JUNTOS estiver pressionado, 
    breq juntos_pressed	        ; ... executa sub-rotina do botão JUNTOS
    
    in r16, PIND		   ; r16 <- estado do botão ALTERNADO
    andi r16, (1<<botao_ALTERNADO) ; se o botão ALTERNADO estiver pressionado,
    breq alternado_pressed	   ; ... executa sub-rotina do botão ALTERNADO
    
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