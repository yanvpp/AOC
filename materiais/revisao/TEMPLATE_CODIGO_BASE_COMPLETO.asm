.INCLUDE <m328Pdef.inc>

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
    
    
    
    
    sei			; habilita as interrupções globais

    
main:
    rjmp main
    

isr_int0: