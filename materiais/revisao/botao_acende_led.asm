.INCLUDE <m328Pdef.inc>
    
.EQU LED = PD2
.EQU BOTAO = PD7
    
setup:
  sbi DDRD, LED      ; configura o pino PD2 como saída
  
  cbi DDRD, BOTAO    ; configura o pino PD7 como entrada
  sbi PORTD, BOTAO   ; habilita o pull-up do botão (para evitar ruído)
		     ; ... botão pressionado = 0, solto = 1
  
  cbi PORTD, LED     ; coloca o pino PD2 em 0V (desliga o LED)
  
;========================================
; LOOP DE FUNCIONAMENTO BOTÃO-LED
;========================================
main:
  sbis PIND, BOTAO  ; se o botão estiver solto, pula a próxima linha
  rjmp botao_pressionado    ; executa a subrotina do botão pressionado
  rjmp botao_solto	    ; executa e subrotina do botão solto
 
  rjmp main

;========================================
; ROTINA QUANDO O BOTÃO ESTÁ SOLTO (1)
; APAGA O LED E VOLTA PARA A MAIN
; PARA VERIFICAR O STATUS DO BOTÃO
;========================================
botao_solto:
  sbi PORTD, LED   ; liga o LED (5V)
  rjmp main	   ; retorna para verificar se o botão mudou de status
  
;========================================
; ROTINA QUANDO O BOTÃO ESTÁ PRESSIONADO (0)
; ACENDE O LED E VOLTA PARA A MAIN
; PARA VERIFICAR O STATUS DO BOTÃO
;========================================
botao_pressionado:
  cbi PORTD, LED   ; desliga o LED (0V)
  rjmp main	   ; retorna para verificar se o botão mudou de status