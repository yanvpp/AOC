.INCLUDE <m328Pdef.inc>
    
setup:
  sbi DDRB, PB5      ; configura o pino PB5 como saída
  
main:
  sbi PORTB, PB5     ; coloca o pino PB5 em 5V
  ldi R19, 80 ; para conseguir 1segundo de delay
  rcall delay

  cbi PORTB, PB5
  ldi R19, 80 ; para conseguir 1segundo de delay
  rcall delay

  rjmp main
  
  
;--------------------------------------------------------------
; SUB-ROTINA DE ATRASO Programável
; Depende do valor de R19 carregado antes da chamada.
; Ex.: R19 = 16  --> 200ms
;      R19 = 80  --> 1s
;--------------------------------------------------------------
delay:
    ;----------------------------------------------------------
    ; SALVA CONTEXTO
    ;----------------------------------------------------------
    push r17         ; salva r17,
    push r18         ; ... r18,
    in   r17, SREG   ;
    push r17         ; ... e SREG na pilha
    
    clr r17
    clr r18
loop:
    dec r17	    ; decrementa R17, começa com 0x00
    brne loop	    ; enquanto R17 > 0 fica decrementando o R17
    dec r18	    ; decrementa o R18, começa em 0x00
    brne loop       ; enquanto R18 > 0 volta a decrementar R18
    dec r19         ; decrementa R19
    brne loop       ; enquanto R19 > 0 volta ao loop
    
    ;----------------------------------------------------------
    ; RESTAURA CONTEXTO
    ;----------------------------------------------------------
    pop r17
    out SREG, r17    ; restaura SREG,
    pop r18          ; ... r18,
    pop r17          ; ... r17 da pilha
    
    ret