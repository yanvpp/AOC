.INCLUDE <m328Pdef.inc>
    
.equ BOTAO = PD2
.equ L0 = PB0        
.equ L1 = PB1  
    
.MACRO salva_contexto
    push r18
    push r17
    push r16    
    in r17, SREG
    push r17

.ENDMACRO
    
.MACRO restaura_contexto
    pop r17
    out SREG, r17
    pop r16
    pop r17
    pop r18
    
.ENDMACRO    
    
.MACRO valores_iniciais
    cbi PORTB, L1       ; apaga L1
    cbi PORTB, L0	; apaga L0
.ENDMACRO

.ORG 0x0000        ; Reset vector
  rjmp setup       
  
.ORG 0x0002    ; Vetor (endereço na Flash) da INT0
  rjmp isr_int0 
    
.ORG 0x0034
setup:
    ; inicializa a pilha
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16
    
    ; configura pinos
    sbi DDRB, L1	; configura PB1 como saída
    sbi DDRB, L0	; configura PB0 como saída
    
    cbi DDRD, BOTAO	; configura PD2 como entrada
    sbi PORTD, BOTAO	; habilita pull-up do botão    
    
    valores_iniciais	; garante que ambos os LEDs iniciem apagados
    
    ldi r16, 0x01	; carrega o valor da configuração desejada no auxiliar
    sts EICRA, r16	; configura pino sensível à qualquer mudança lógica
    
    sbi EIMSK, INT0	; habilita a INT0
    
    sei			; habilita I global
    
main:
    sbi PORTB, L0	; liga L0
    ldi r19, 80		; para atingir 1s de delay
    rcall delay
    
    cbi PORTB, L0	; desliga L0
    ldi r19, 80		; para atingir 1s de delay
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
    dec R17	    ; decrementa R17, começa com 0x00
    brne loop	    ; enquanto R17 > 0 fica decrementando o R17
    dec R18	    ; decrementa o R18, começa em 0x00
    brne loop       ; enquanto R18 > 0 volta a decrementar R18
    dec R19         ; decrementa R19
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
    
    sbic PIND, BOTAO ; botão pressionado? (botao == 0)?
    rjmp desliga_L1  ; não! chama subrotina que desliga L1
    sbi PORTB, L1    ; sim! liga L1
    
    rjmp fim_isr_int0; pula para o fim da interrupção
    
desliga_L1:
    cbi PORTB, L1    ; desliga L1
    
fim_isr_int0:
    pop r16
    out SREG, r16    ; restaura o contexto
    pop r16
    
    reti	     ; retorna da interrupção