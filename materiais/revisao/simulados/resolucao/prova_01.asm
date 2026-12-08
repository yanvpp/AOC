.INCLUDE <m328Pdef.inc>

.EQU LED_ALERTA = PB5 ; aceso em 1, apagado em 0
.EQU LED_B1     = PC1 ; aceso em 0
.EQU LED_B0     = PC0 ; aceso em 0
.EQU BOTAO_MODO = PD2 ; com pull-up

.DSEG ; segmento de memória RAM
.ORG SRAM_START ; 0x0100 para o ATmega328p
    tabela_tempos: .BYTE 4 ; .BYTE == vetor com 8 bits (1 byte) em cada posição (4 posições)
    contagem:      .BYTE 1
    indice:        .BYTE 1
    limite:        .BYTE 1

    count_c:       .BYTE 1 ; valor mostrado na porta C

.CSEG ; segmento da memória de flash (programa)

.ORG 0x0000        ; Reset vector
    RJMP setup       

.ORG 0x0002        ; Vetor (endereço na Flash) da INT0
    RJMP isr_int0   

; Escreve o complemento do valor nos 2 bits baixos da porta C (LED liga com 1)
.MACRO atualiza_portC
    LDS R16, count_c
    COM R16
    ANDI R16, 0x02
    OUT PORTC, aux
.ENDMACRO

.ORG 0x0034
setup:
    ; ===================================================
    ; CONFIGURAÇÃO DAS ENTRADAS E SAÍDAS
    ; ===================================================

    sbi DDRB, LED_ALERTA  ; configura PB5 como saída
    cbi PORTB, LED_ALERTA ; desliga LED_ALERTA

    sbi DDRC, LED_B1      ; configura PC1 como saída
    cbi PORTD, LED_B1     ; desliga LED_B1

    sbi DDRC, LED_B0      ; configura PC0 como saída
    cbi PORTD, LED_B1     ; desliga LED_B0

    cbi DDRD, BOTAO_MODO  ; configura o PD2 como entrada
    sbi PORTD, BOTAO_MODO   ; liga o pull-up do PD2

    ; ====================================================
    ; CONFIGURAÇÃO DOS REGISTRADORES contagem E indice
    ; ====================================================
    
    clr R16               ; R16 = 0
    
    ld contagem, R16      ; contagem = 0
    ld indice, R16        ; indice = 0

    ; ====================================================
    ; PREENCHIMENTO DO VETOR tabela_tempos
    ; ====================================================

    ldi R20, 4                   ; auxiliar para percorrer e preencher o vetor tabela_tempos

    LDI ZH, HIGH(tabela_tempos) ; ZH
    LDI ZL, LOW(tabela_tempos)  ; ZL

    LDI R16, 15  ; valor inicial para armazenar

    RCALL init_tabela

    ; ================================================================
    ; EICRA: sensibilidade das interrupções (2 bits por interrupção)

    ;   ISCx1 ISCx0 = 00 nível baixo | 01 qualquer mudança
    ;                 10 descida     | 11 subida
  
    ; INT0 (RST):     descida (10)           -> dispara ao pressionar
    ; EICRA = 0b0000_0110 = 0x06
    ; ================================================================

main:
    RJMP main

init_tabela:

    ; ==============================================================
    ; SALVA O CONTEXTO
    ; ==============================================================
    push R16         ; salva r17,
    in   R16, SREG   ;
    push R16         ; ... e SREG na pilha

    ; ==============================================================
    ; ADICIONA OS VALORES 15, 31, 61 e 122 NO VETOR tabela_tempos
    ; =============================================================
    ST Z+, R16 ; tabela_tempos[Z] <- R16, depois Z++

    ld limite, R16 ; limite = primeiro valor da tabela

    ADDI R16, 16 ; R16 <- R16 + 16 => R16 = 31
    ST Z+, R16   ; tabela_tempos[Z] <- R16, depois Z++

    ADDI R16, 30 ; R16 <- R16 + 30 => R16 = 61
    ST Z+, R16   ; tabela_tempos[Z] <- R16, depois Z++

    ADDI R16, 61 ; R16 <- R16 + 61 => R16 = 122
    ST Z, R16   ; tabela_tempos[Z] <- R16

    ; ==============================================================
    ; RESTAURA O CONTEXTO
    ; ==============================================================

    dec R16
    pop R16
    out SREG, R16    ; restaura SREG na pilha
    ret

reset:
  CLR aux          ; aux = 0
  STS count_b, aux ; count_b = 0
  atualiza_portB   ; portB mostra 0  - XXXXXXXX
  LDI aux, 15      ; aux = 15
  STS count_c, aux ; count_c = 15
  atualiza_portC   ; portC mostra 15 - OOOOOOOO
  RET

;-------------------------------------------------
; ISR da INT0 (Botão Reset): 
;-------------------------------------------------
isr_int0:
  push R16	    ; Salva o contexto (SREG)
  IN R16, SREG
  PUSH R16
  
  RCALL reset

  pop aux       ; restaura o contexto
  out SREG, aux
  pop aux

  RETI