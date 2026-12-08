# Gabaritos Comentados e Fluxogramas — Provas 06 a 10

---

## Gabarito — Prova 06 (`T/C0` + `T/C1` Simultâneos + Histórico SRAM)

### Cálculos
- **`T/C1` CTC (`0,5 s` exatos, prescaler `256`):**
  $\text{OCR1A} = \frac{0{,}5\,\text{s} \times 16\,\text{MHz}}{256} - 1 = 31250 - 1 = \mathbf{31249} = \mathbf{0\text{x7A11}}$
- **`T/C0` CTC (`1 kHz` → meio período = `500 µs`, prescaler `64`):**
  $\text{OCR0A} = \frac{500\,\mu\text{s} \times 16\,\text{MHz}}{64} - 1 = 125 - 1 = \mathbf{124}$

### Fluxogramas (Prova 06)
```mermaid
flowchart TD
    R([Reset]) --> S["GPIO + SRAM; X=historico, R20=4"]
    S --> ZV{{"zera_vetor"}}
    ZV --> T["Configura T/C1 CTC 0,5s (OCR1A=31249) + T/C0 CTC 500us (OCR0A=124, parado)"]
    T --> I["Configura INT0/INT1 descida + SEI"]
    I --> M{"req_limpar == 1?"}
    M -- Não --> M
    M -- Sim --> CL["req_limpar=0; hist_idx=0; X=historico; R20=4"] --> ZV2{{"zera_vetor"}} --> M

    T1([isr_tc1a]) --> TG1["Salva R16, SREG; PB5 toggle; segundos_ticks++; Restaura"] --> E1([RETI])
    T0([isr_tc0a]) --> TG0["PB0 toggle (SBI PINB, PB0)"] --> E0([RETI])
```

### Código Assembly (`gabarito_06.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 06 - T/C1 (0,5 s) + T/C0 (1 kHz) Simultâneos + Histórico na SRAM
; ============================================================================

.EQU LED_HB     = PB5
.EQU SIRENE     = PB0
.EQU BTN_ALARME = PD2
.EQU BTN_LIMPA  = PD3

.DSEG
.ORG SRAM_START
    alarme_ativo:   .BYTE 1
    segundos_ticks: .BYTE 1
    hist_idx:       .BYTE 1
    req_limpar:     .BYTE 1
    historico:      .BYTE 4

.CSEG
.ORG 0x0000
    RJMP setup
.ORG 0x0002                    ; INT0
    RJMP isr_int0
.ORG 0x0004                    ; INT1
    RJMP isr_int1
.ORG 0x0016                    ; TIMER1 COMPA
    RJMP isr_tc1a
.ORG 0x001C                    ; TIMER0 COMPA
    RJMP isr_tc0a
.ORG 0x0034

setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    SBI  DDRB, LED_HB
    CBI  PORTB, LED_HB
    SBI  DDRB, SIRENE
    CBI  PORTB, SIRENE

    CBI  DDRD, BTN_ALARME
    SBI  PORTD, BTN_ALARME
    CBI  DDRD, BTN_LIMPA
    SBI  PORTD, BTN_LIMPA

    CLR  R16
    STS  alarme_ativo, R16
    STS  segundos_ticks, R16
    STS  hist_idx, R16
    STS  req_limpar, R16

    LDI  XH, HIGH(historico)
    LDI  XL, LOW(historico)
    LDI  R20, 4
    RCALL zera_vetor

    ; T/C1 CTC 0,5 s (prescaler 256, OCR1A = 31249)
    CLR  R16
    STS  TCCR1A, R16
    LDI  R16, HIGH(31249)
    STS  OCR1AH, R16
    LDI  R16, LOW(31249)
    STS  OCR1AL, R16
    LDI  R16, 0b0000_1100      ; WGM12=1, CS12=1 (÷256)
    STS  TCCR1B, R16
    LDI  R16, 0b0000_0010      ; OCIE1A=1
    STS  TIMSK1, R16

    ; T/C0 CTC 500 us (prescaler 64, OCR0A = 124), inicia parado
    LDI  R16, 124
    OUT  OCR0A, R16
    LDI  R16, 0b0000_0010      ; WGM01=1
    OUT  TCCR0A, R16
    CLR  R16
    OUT  TCCR0B, R16           ; parado
    LDI  R16, 0b0000_0010      ; OCIE0A=1
    STS  TIMSK0, R16

    ; INT0 e INT1 borda de descida
    LDI  R16, 0x0A
    STS  EICRA, R16
    SBI  EIMSK, INT0
    SBI  EIMSK, INT1

    SEI

main:
    LDS  R16, req_limpar
    CPI  R16, 1
    BRNE main

    CLR  R16
    STS  req_limpar, R16
    STS  hist_idx, R16
    LDI  XH, HIGH(historico)
    LDI  XL, LOW(historico)
    LDI  R20, 4
    RCALL zera_vetor
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: zera_vetor
; Descrição : Preenche com zero um vetor de bytes na SRAM.
; Entradas  : X (XH:XL) = ponteiro inicial; R20 = tamanho [1..255]
;-----------------------------------------------------------------------------
zera_vetor:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH XL
    PUSH XH
    PUSH R20

    CLR  R16
zera_loop:
    ST   X+, R16
    DEC  R20
    BRNE zera_loop

    POP  R20
    POP  XH
    POP  XL
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; ISR T/C1 Compare Match A (0,5 s exatos)
;-----------------------------------------------------------------------------
isr_tc1a:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    SBI  PINB, LED_HB
    LDS  R16, segundos_ticks
    INC  R16
    STS  segundos_ticks, R16

    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR T/C0 Compare Match A (500 us -> 1 kHz)
;-----------------------------------------------------------------------------
isr_tc0a:
    SBI  PINB, SIRENE
    RETI

;-----------------------------------------------------------------------------
; ISR INT0 (ALARME): alterna alarme_ativo e registra timestamp no histórico
;-----------------------------------------------------------------------------
isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH XL
    PUSH XH

    LDS  R16, alarme_ativo
    CPI  R16, 0
    BREQ int0_liga

    CLR  R16
    STS  alarme_ativo, R16
    OUT  TCCR0B, R16           ; para T/C0
    OUT  TCNT0, R16
    CBI  PORTB, SIRENE
    RJMP int0_fim

int0_liga:
    LDI  R16, 1
    STS  alarme_ativo, R16
    CLR  R16
    OUT  TCNT0, R16
    LDI  R16, 0b0000_0011      ; prescaler 64 -> liga T/C0
    OUT  TCCR0B, R16

    ; Grava segundos_ticks em historico[hist_idx]
    LDI  XH, HIGH(historico)
    LDI  XL, LOW(historico)
    LDS  R16, hist_idx
    CLR  R17
    ADD  XL, R16
    ADC  XH, R17
    LDS  R17, segundos_ticks
    ST   X, R17

    INC  R16
    CPI  R16, 4
    BRLO int0_salva_idx
    CLR  R16
int0_salva_idx:
    STS  hist_idx, R16

int0_fim:
    POP  XH
    POP  XL
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR INT1 (LIMPA_HIST): sinaliza limpeza para o main
;-----------------------------------------------------------------------------
isr_int1:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDI  R16, 1
    STS  req_limpar, R16

    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```

---

## Gabarito — Prova 07 (Contador Externo em `T0 / PD4` + `T/C1` CTC 1 s)

### Fluxogramas (Prova 07)
```mermaid
flowchart TD
    R([Reset]) --> S["GPIO: PC0=1 (ativo-baixo apagado), PB5=0, PD4 e PD2 pull-up"]
    S --> T["T/C0 clock externo PD4 descida (CS=110); T/C1 CTC 1s; INT0 descida; SEI"]
    T --> M{"nova_amostra == 1?"}
    M -- Não --> M
    M -- Sim --> CL["nova_amostra = 0"] --> RV{{"registra_e_verifica"}} --> M

    T1([isr_tc1a]) --> RD["R16=TCNT0; TCNT0=0; ultima_leitura=R16; nova_amostra=1; PB5 toggle"] --> E1([RETI])
    I0([isr_int0]) --> RS["TCNT0=0; buf_idx=0; ultima_leitura=0; PC0=1"] --> E0([RETI])
```

### Código Assembly (`gabarito_07.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 07 - Contador Externo em T0 (PD4) + Janela de 1 s no T/C1 CTC
; ============================================================================

.EQU LED_ALERTA = PC0          ; ativo em nível baixo (0=aceso, 1=apagado)
.EQU LED_AMOSTRA= PB5
.EQU PIN_T0     = PD4
.EQU BTN_RESET  = PD2

.DSEG
.ORG SRAM_START
    ultima_leitura: .BYTE 1
    nova_amostra:   .BYTE 1
    buf_idx:        .BYTE 1
    leituras:       .BYTE 8

.CSEG
.ORG 0x0000
    RJMP setup
.ORG 0x0002                    ; INT0
    RJMP isr_int0
.ORG 0x0016                    ; TIMER1 COMPA
    RJMP isr_tc1a
.ORG 0x0034

setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    SBI  DDRB, LED_AMOSTRA
    CBI  PORTB, LED_AMOSTRA

    SBI  DDRC, LED_ALERTA
    SBI  PORTC, LED_ALERTA     ; apaga LED ativo em baixo

    CBI  DDRD, PIN_T0
    SBI  PORTD, PIN_T0         ; pull-up em PD4 (T0)
    CBI  DDRD, BTN_RESET
    SBI  PORTD, BTN_RESET      ; pull-up em PD2 (INT0)

    CLR  R16
    STS  ultima_leitura, R16
    STS  nova_amostra, R16
    STS  buf_idx, R16

    ; T/C0 como contador de eventos externos em T0 (borda de descida)
    CLR  R16
    OUT  TCCR0A, R16
    OUT  TCNT0, R16
    LDI  R16, 0b0000_0110      ; CS02:00 = 110 -> clock externo T0 descida
    OUT  TCCR0B, R16

    ; T/C1 CTC 1 s (prescaler 256, OCR1A = 62499)
    CLR  R16
    STS  TCCR1A, R16
    LDI  R16, HIGH(62499)
    STS  OCR1AH, R16
    LDI  R16, LOW(62499)
    STS  OCR1AL, R16
    LDI  R16, 0b0000_1100      ; WGM12=1, CS12=1
    STS  TCCR1B, R16
    LDI  R16, 0b0000_0010      ; OCIE1A=1
    STS  TIMSK1, R16

    ; INT0 borda de descida
    LDI  R16, 0b0000_0010
    STS  EICRA, R16
    SBI  EIMSK, INT0

    SEI

main:
    LDS  R16, nova_amostra
    CPI  R16, 1
    BRNE main

    CLR  R16
    STS  nova_amostra, R16
    RCALL registra_e_verifica
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: registra_e_verifica
; Descrição : Grava ultima_leitura em leituras[buf_idx] via Z, avança índice
;             circular (0..7) e acende PC0 (ativo-baixo) se leitura >= 10.
;-----------------------------------------------------------------------------
registra_e_verifica:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH ZL
    PUSH ZH

    LDI  ZH, HIGH(leituras)
    LDI  ZL, LOW(leituras)
    LDS  R16, buf_idx
    CLR  R17
    ADD  ZL, R16
    ADC  ZH, R17

    LDS  R17, ultima_leitura
    ST   Z, R17                ; leituras[buf_idx] = ultima_leitura

    INC  R16
    CPI  R16, 8
    BRLO reg_idx_ok
    CLR  R16
reg_idx_ok:
    STS  buf_idx, R16

    CPI  R17, 10
    BRLO reg_apaga
    CBI  PORTC, LED_ALERTA     ; >= 10: acende LED (ativo em baixo)
    RJMP reg_fim
reg_apaga:
    SBI  PORTC, LED_ALERTA     ; < 10: apaga LED

reg_fim:
    POP  ZH
    POP  ZL
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; ISR T/C1 Compare Match A: janela exata de 1 s
;-----------------------------------------------------------------------------
isr_tc1a:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17

    IN   R16, TCNT0
    CLR  R17
    OUT  TCNT0, R17            ; reinicia contador de pulsos
    STS  ultima_leitura, R16
    LDI  R16, 1
    STS  nova_amostra, R16
    SBI  PINB, LED_AMOSTRA

    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR INT0 (RESET_HIST)
;-----------------------------------------------------------------------------
isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    CLR  R16
    OUT  TCNT0, R16
    STS  buf_idx, R16
    STS  ultima_leitura, R16
    SBI  PORTC, LED_ALERTA

    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```

---

## Gabarito — Prova 08 (Cofre Digital com Timeout `T/C1` 4 s + `compara_vetores`)

### Fluxogramas (Prova 08)
```mermaid
flowchart TD
    R([Reset]) --> S["GPIO + SRAM"] --> IS{{"init_senha(X=senha)"}}
    IS --> T["T/C1 CTC 1s parado; INT0/1 descida; SEI"]
    T --> M{"tentativa_pronta == 1?"}
    M -- Não --> M
    M -- Sim --> P["Para T/C1; pronta=0; pos=0; X=senha; Y=entrada; R20=4"]
    P --> CV{{"compara_vetores"}}
    CV --> OK{"R22 == 1?"}
    OK -- Sim --> G["PB0=1, PB1=0"] --> M
    OK -- Não --> E["PB0=0, PB1=1"] --> M

    T1([isr_tc1a]) --> CK{"0 < pos < 4?"}
    CK -- Não --> E1([RETI])
    CK -- Sim --> INC["timeout_cnt++"] --> TO{"timeout_cnt == 4?"}
    TO -- Não --> E1
    TO -- Sim --> RST["pos=0; timeout=0; para T/C1; PB1=1"] --> E1
```

### Código Assembly (`gabarito_08.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 08 - Cofre Digital (4 bits) + Timeout 4 s (T/C1) + compara_vetores
; ============================================================================

.EQU LED_OK   = PB0
.EQU LED_ERRO = PB1
.EQU BTN_0    = PD2
.EQU BTN_1    = PD3

.DSEG
.ORG SRAM_START
    senha:            .BYTE 4  ; [0, 1, 1, 0]
    entrada:          .BYTE 4
    pos:              .BYTE 1
    timeout_cnt:      .BYTE 1
    tentativa_pronta: .BYTE 1

.CSEG
.ORG 0x0000
    RJMP setup
.ORG 0x0002
    RJMP isr_int0
.ORG 0x0004
    RJMP isr_int1
.ORG 0x0016
    RJMP isr_tc1a
.ORG 0x0034

setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    SBI  DDRB, LED_OK
    CBI  PORTB, LED_OK
    SBI  DDRB, LED_ERRO
    CBI  PORTB, LED_ERRO

    CBI  DDRD, BTN_0
    SBI  PORTD, BTN_0
    CBI  DDRD, BTN_1
    SBI  PORTD, BTN_1

    LDI  XH, HIGH(senha)
    LDI  XL, LOW(senha)
    RCALL init_senha

    CLR  R16
    STS  pos, R16
    STS  timeout_cnt, R16
    STS  tentativa_pronta, R16

    ; T/C1 CTC 1 s (OCR1A = 62499), parado inicialmente
    CLR  R16
    STS  TCCR1A, R16
    LDI  R16, HIGH(62499)
    STS  OCR1AH, R16
    LDI  R16, LOW(62499)
    STS  OCR1AL, R16
    CLR  R16
    STS  TCCR1B, R16           ; parado
    LDI  R16, 0b0000_0010      ; OCIE1A=1
    STS  TIMSK1, R16

    ; INT0 e INT1 borda de descida
    LDI  R16, 0x0A
    STS  EICRA, R16
    SBI  EIMSK, INT0
    SBI  EIMSK, INT1

    SEI

main:
    LDS  R16, tentativa_pronta
    CPI  R16, 1
    BRNE main

    CLR  R16
    STS  TCCR1B, R16           ; para timeout
    STS  tentativa_pronta, R16
    STS  pos, R16
    STS  timeout_cnt, R16

    LDI  XH, HIGH(senha)
    LDI  XL, LOW(senha)
    LDI  YH, HIGH(entrada)
    LDI  YL, LOW(entrada)
    LDI  R20, 4
    RCALL compara_vetores

    CPI  R22, 1
    BRNE main_erro
    SBI  PORTB, LED_OK
    CBI  PORTB, LED_ERRO
    RJMP main
main_erro:
    CBI  PORTB, LED_OK
    SBI  PORTB, LED_ERRO
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: init_senha
; Descrição : Inicializa vetor de 4 bytes com [0, 1, 1, 0].
; Entradas  : X (XH:XL) = ponteiro para senha
;-----------------------------------------------------------------------------
init_senha:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH XL
    PUSH XH

    LDI  R16, 0
    ST   X+, R16
    LDI  R16, 1
    ST   X+, R16
    ST   X+, R16
    LDI  R16, 0
    ST   X+, R16

    POP  XH
    POP  XL
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; Sub-rotina: compara_vetores
; Descrição : Compara dois vetores de bytes na SRAM.
; Entradas  : X = vetor A; Y = vetor B; R20 = tamanho [1..255]
; Saídas    : R22 = 1 se idênticos, 0 se diferentes (contexto preservado)
;-----------------------------------------------------------------------------
compara_vetores:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH XL
    PUSH XH
    PUSH YL
    PUSH YH
    PUSH R20

    LDI  R22, 1
cmp_loop:
    LD   R16, X+
    LD   R17, Y+
    CP   R16, R17
    BRNE cmp_diff
    DEC  R20
    BRNE cmp_loop
    RJMP cmp_fim
cmp_diff:
    CLR  R22
cmp_fim:
    POP  R20
    POP  YH
    POP  YL
    POP  XH
    POP  XL
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; Sub-rotina auxiliar (chamada por ISRs): registra dígito R21 em entrada[pos]
; Entradas: R21 = 0 ou 1
;-----------------------------------------------------------------------------
registra_digito:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH XL
    PUSH XH

    LDS  R16, pos
    CPI  R16, 4
    BRSH reg_dig_fim

    CBI  PORTB, LED_OK
    CBI  PORTB, LED_ERRO

    LDI  XH, HIGH(entrada)
    LDI  XL, LOW(entrada)
    CLR  R17
    ADD  XL, R16
    ADC  XH, R17
    ST   X, R21

    INC  R16
    STS  pos, R16

    CLR  R17
    STS  timeout_cnt, R17
    STS  TCNT1H, R17           ; byte alto primeiro!
    STS  TCNT1L, R17
    LDI  R17, 0b0000_1100      ; liga T/C1 CTC ÷256
    STS  TCCR1B, R17

    CPI  R16, 4
    BRNE reg_dig_fim
    LDI  R17, 1
    STS  tentativa_pronta, R17

reg_dig_fim:
    POP  XH
    POP  XL
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

isr_int0:
    PUSH R21
    LDI  R21, 0
    RCALL registra_digito
    POP  R21
    RETI

isr_int1:
    PUSH R21
    LDI  R21, 1
    RCALL registra_digito
    POP  R21
    RETI

isr_tc1a:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, pos
    CPI  R16, 0
    BREQ tc1_fim
    CPI  R16, 4
    BRSH tc1_fim

    LDS  R16, timeout_cnt
    INC  R16
    STS  timeout_cnt, R16
    CPI  R16, 4
    BRLO tc1_fim

    ; Timeout de 4 s atingido
    CLR  R16
    STS  pos, R16
    STS  timeout_cnt, R16
    STS  TCCR1B, R16           ; para T/C1
    SBI  PORTB, LED_ERRO

tc1_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```

---

## Gabarito — Prova 09 (Dimmer PWM por Software 100 µs + Tabela SRAM)

### Cálculo (`100 µs` com prescaler `8`)
- $\text{OCR0A} = \frac{100\,\mu\text{s} \times 16\,\text{MHz}}{8} - 1 = 200 - 1 = \mathbf{199}$.

### Fluxogramas (Prova 09)
```mermaid
flowchart TD
    R([Reset]) --> S["GPIO + SRAM niveis=[2,5,8,10], idx=0, passo=0"]
    S --> AN{{"atualiza_nivel"}} --> T["T/C0 CTC OCR0A=199 ÷8 + INT0/1 descida + SEI"]
    T --> M{"req_atualiza == 1?"}
    M -- Não --> M
    M -- Sim --> CL["req_atualiza=0"] --> AN2{{"atualiza_nivel"}} --> M

    T0([isr_tc0a]) --> CP{"passo < duty_atual?"}
    CP -- Sim --> ON["PB5 = 1"] --> NX["passo++; se passo==10 -> passo=0"] --> E0([RETI])
    CP -- Não --> OF["PB5 = 0"] --> NX
```

### Código Assembly (`gabarito_09.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 09 - Dimmer PWM por Software (1 kHz, 10 passos) + Tabela SRAM
; ============================================================================

.EQU LED_DIM   = PB5
.EQU BTN_SOBE  = PD2
.EQU BTN_DESCE = PD3

.DSEG
.ORG SRAM_START
    niveis:       .BYTE 4      ; [2, 5, 8, 10]
    nivel_idx:    .BYTE 1
    duty_atual:   .BYTE 1
    passo:        .BYTE 1
    req_atualiza: .BYTE 1

.CSEG
.ORG 0x0000
    RJMP setup
.ORG 0x0002
    RJMP isr_int0
.ORG 0x0004
    RJMP isr_int1
.ORG 0x001C
    RJMP isr_tc0a
.ORG 0x0034

setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    SBI  DDRB, LED_DIM
    CBI  PORTB, LED_DIM
    SBI  DDRC, PC0
    SBI  DDRC, PC1
    CBI  DDRD, BTN_SOBE
    SBI  PORTD, BTN_SOBE
    CBI  DDRD, BTN_DESCE
    SBI  PORTD, BTN_DESCE

    ; Inicializa niveis = [2, 5, 8, 10]
    LDI  ZH, HIGH(niveis)
    LDI  ZL, LOW(niveis)
    LDI  R16, 2
    ST   Z+, R16
    LDI  R16, 5
    ST   Z+, R16
    LDI  R16, 8
    ST   Z+, R16
    LDI  R16, 10
    ST   Z+, R16

    CLR  R16
    STS  nivel_idx, R16
    STS  passo, R16
    STS  req_atualiza, R16
    RCALL atualiza_nivel

    ; T/C0 CTC 100 us (prescaler 8, OCR0A = 199)
    LDI  R16, 199
    OUT  OCR0A, R16
    LDI  R16, 0b0000_0010      ; WGM01=1
    OUT  TCCR0A, R16
    LDI  R16, 0b0000_0010      ; prescaler 8
    OUT  TCCR0B, R16
    LDI  R16, 0b0000_0010      ; OCIE0A=1
    STS  TIMSK0, R16

    ; INT0 e INT1 borda de descida
    LDI  R16, 0x0A
    STS  EICRA, R16
    SBI  EIMSK, INT0
    SBI  EIMSK, INT1

    SEI

main:
    LDS  R16, req_atualiza
    CPI  R16, 1
    BRNE main

    CLR  R16
    STS  req_atualiza, R16
    RCALL atualiza_nivel
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: atualiza_nivel
; Descrição : Atualiza duty_atual = niveis[nivel_idx] via Z e mostra em PC1:0.
;-----------------------------------------------------------------------------
atualiza_nivel:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH ZL
    PUSH ZH

    LDS  R16, nivel_idx
    LDI  ZH, HIGH(niveis)
    LDI  ZL, LOW(niveis)
    CLR  R17
    ADD  ZL, R16
    ADC  ZH, R17
    LD   R17, Z
    STS  duty_atual, R17

    IN   R17, PORTC
    ANDI R17, 0b1111_1100
    ANDI R16, 0b0000_0011
    OR   R17, R16
    OUT  PORTC, R17

    POP  ZH
    POP  ZL
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, nivel_idx
    CPI  R16, 3
    BRSH int0_fim
    INC  R16
    STS  nivel_idx, R16
    LDI  R16, 1
    STS  req_atualiza, R16

int0_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

isr_int1:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, nivel_idx
    CPI  R16, 0
    BREQ int1_fim
    DEC  R16
    STS  nivel_idx, R16
    LDI  R16, 1
    STS  req_atualiza, R16

int1_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

isr_tc0a:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17

    LDS  R16, passo
    LDS  R17, duty_atual
    CP   R16, R17
    BRSH pwm_off
    SBI  PORTB, LED_DIM
    RJMP pwm_next
pwm_off:
    CBI  PORTB, LED_DIM
pwm_next:
    INC  R16
    CPI  R16, 10
    BRLO pwm_save
    CLR  R16
pwm_save:
    STS  passo, R16

    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```

---

## Gabarito — Prova 10 (Simulado Final Completo — "Chefão")

### Cálculos
- **T/C0 CTC com prescaler `8`:**
  - `OCR0A = 24` → $\frac{25 \times 8}{16\,\text{MHz}} = 12{,}5\,\mu\text{s}$ (`40 kHz`)
  - `OCR0A = 49` → $\frac{50 \times 8}{16\,\text{MHz}} = 25\,\mu\text{s}$ (`20 kHz`)
  - `OCR0A = 99` → $\frac{100 \times 8}{16\,\text{MHz}} = 50\,\mu\text{s}$ (`10 kHz`)
  - `OCR0A = 199` → $\frac{200 \times 8}{16\,\text{MHz}} = 100\,\mu\text{s}$ (`5 kHz`)
- **T/C1 CTC (`500 ms` exatos, prescaler `256`):**
  $\text{OCR1A} = \frac{0{,}5 \times 16\,\text{MHz}}{256} - 1 = \mathbf{31249} = \mathbf{0\text{x7A11}}$

### Fluxogramas (Prova 10)
```mermaid
flowchart TD
    R([Reset]) --> S["GPIO (PD7=0 ativo-baixo aceso, PB0=0, PC1:0=0, PD2/3 pull-up)"]
    S --> IP{{"init_presets"}} --> CA{{"clear_array(historico, 6)"}} --> AP{{"aplica_preset_e_historico"}}
    AP --> T["T/C0 CTC parado + T/C1 CTC 500ms + INT0/1 descida + SEI"]
    T --> M{"req_preset == 1?"}
    M -- Não --> M
    M -- Sim --> CL["req_preset=0"] --> AP2{{"aplica_preset_e_historico"}} --> M

    T0([isr_tc0a]) --> TG0["SBI PINB, PB0"] --> E0([RETI])
    T1([isr_tc1a]) --> AK{"ativo == 1?"}
    AK -- Sim --> TG7["SBI PIND, PD7"] --> E1([RETI])
    AK -- Não --> ON7["CBI PORTD, PD7 (aceso fixo)"] --> E1
```

### Código Assembly (`gabarito_10.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 10 - Estação Completa: T/C0 CTC + T/C1 CTC + SRAM + Sub-rotinas
; ============================================================================

.EQU ONDA      = PB0
.EQU LED_ST    = PD7           ; ativo em nível baixo (0=aceso, 1=apagado)
.EQU BTN_RUN   = PD2
.EQU BTN_NEXT  = PD3

.DSEG
.ORG SRAM_START
    presets_ocr: .BYTE 4       ; [24, 49, 99, 199]
    historico:   .BYTE 6       ; últimos 6 OCR0A aplicados
    ativo:       .BYTE 1       ; 0=pausado, 1=ativo
    preset_idx:  .BYTE 1       ; 0..3
    hist_idx:    .BYTE 1       ; 0..5
    req_preset:  .BYTE 1       ; flag para main aplicar preset

.CSEG
.ORG 0x0000
    RJMP setup
.ORG 0x0002                    ; INT0
    RJMP isr_int0
.ORG 0x0004                    ; INT1
    RJMP isr_int1
.ORG 0x0016                    ; TIMER1 COMPA
    RJMP isr_tc1a
.ORG 0x001C                    ; TIMER0 COMPA
    RJMP isr_tc0a
.ORG 0x0034

setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    SBI  DDRB, ONDA
    CBI  PORTB, ONDA

    SBI  DDRC, PC0
    SBI  DDRC, PC1

    SBI  DDRD, LED_ST
    CBI  PORTD, LED_ST         ; pausado inicialmente -> LED_ST aceso fixo (0)
    CBI  DDRD, BTN_RUN
    SBI  PORTD, BTN_RUN
    CBI  DDRD, BTN_NEXT
    SBI  PORTD, BTN_NEXT

    ; Inicializa vetores e variáveis na SRAM
    LDI  XH, HIGH(presets_ocr)
    LDI  XL, LOW(presets_ocr)
    RCALL init_presets

    LDI  XH, HIGH(historico)
    LDI  XL, LOW(historico)
    LDI  R20, 6
    RCALL clear_array

    CLR  R16
    STS  ativo, R16
    STS  preset_idx, R16
    STS  hist_idx, R16
    STS  req_preset, R16

    ; T/C0 CTC (parado inicialmente)
    LDI  R16, 0b0000_0010      ; WGM01=1 -> CTC
    OUT  TCCR0A, R16
    CLR  R16
    OUT  TCCR0B, R16           ; parado
    LDI  R16, 0b0000_0010      ; OCIE0A=1
    STS  TIMSK0, R16

    RCALL aplica_preset_e_historico

    ; T/C1 CTC 500 ms contínuo (prescaler 256, OCR1A = 31249)
    CLR  R16
    STS  TCCR1A, R16
    LDI  R16, HIGH(31249)
    STS  OCR1AH, R16
    LDI  R16, LOW(31249)
    STS  OCR1AL, R16
    LDI  R16, 0b0000_1100      ; WGM12=1, CS12=1
    STS  TCCR1B, R16
    LDI  R16, 0b0000_0010      ; OCIE1A=1
    STS  TIMSK1, R16

    ; INT0 e INT1 borda de descida
    LDI  R16, 0x0A
    STS  EICRA, R16
    SBI  EIMSK, INT0
    SBI  EIMSK, INT1

    SEI

main:
    LDS  R16, req_preset
    CPI  R16, 1
    BRNE main

    CLR  R16
    STS  req_preset, R16
    RCALL aplica_preset_e_historico
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: init_presets
; Entradas  : X = ponteiro para presets_ocr (4 bytes)
;-----------------------------------------------------------------------------
init_presets:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH XL
    PUSH XH

    LDI  R16, 24
    ST   X+, R16
    LDI  R16, 49
    ST   X+, R16
    LDI  R16, 99
    ST   X+, R16
    LDI  R16, 199
    ST   X+, R16

    POP  XH
    POP  XL
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; Sub-rotina: clear_array
; Entradas  : X = ponteiro inicial; R20 = tamanho [1..255]
;-----------------------------------------------------------------------------
clear_array:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH XL
    PUSH XH
    PUSH R20

    CLR  R16
clr_loop:
    ST   X+, R16
    DEC  R20
    BRNE clr_loop

    POP  R20
    POP  XH
    POP  XL
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; Sub-rotina: aplica_preset_e_historico
; Descrição : Atualiza OCR0A com presets_ocr[preset_idx], zera TCNT0,
;             atualiza PC1:PC0 e grava OCR0A em historico[hist_idx] via Y.
;-----------------------------------------------------------------------------
aplica_preset_e_historico:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH R18
    PUSH XL
    PUSH XH
    PUSH YL
    PUSH YH

    ; Lê presets_ocr[preset_idx] usando X
    LDS  R16, preset_idx
    LDI  XH, HIGH(presets_ocr)
    LDI  XL, LOW(presets_ocr)
    CLR  R17
    ADD  XL, R16
    ADC  XH, R17
    LD   R18, X                ; R18 = novo OCR0A

    OUT  OCR0A, R18
    OUT  TCNT0, R17            ; R17 == 0 -> evita estouro antes do novo TOP

    ; Atualiza PC1:PC0 sem alterar demais pinos
    IN   R17, PORTC
    ANDI R17, 0b1111_1100
    ANDI R16, 0b0000_0011
    OR   R17, R16
    OUT  PORTC, R17

    ; Grava R18 em historico[hist_idx] usando Y
    LDS  R16, hist_idx
    LDI  YH, HIGH(historico)
    LDI  YL, LOW(historico)
    CLR  R17
    ADD  YL, R16
    ADC  YH, R17
    ST   Y, R18

    INC  R16
    CPI  R16, 6
    BRLO hist_ok
    CLR  R16
hist_ok:
    STS  hist_idx, R16

    POP  YH
    POP  YL
    POP  XH
    POP  XL
    POP  R18
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; ISR T/C0 Compare Match A
;-----------------------------------------------------------------------------
isr_tc0a:
    SBI  PINB, ONDA
    RETI

;-----------------------------------------------------------------------------
; ISR T/C1 Compare Match A (500 ms)
;-----------------------------------------------------------------------------
isr_tc1a:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, ativo
    CPI  R16, 1
    BRNE tc1_pausado
    SBI  PIND, LED_ST          ; ativo -> pisca PD7 a cada 500 ms
    RJMP tc1_fim
tc1_pausado:
    CBI  PORTD, LED_ST         ; pausado -> aceso fixo (ativo em baixo)

tc1_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR INT0 (RUN_PAUSE)
;-----------------------------------------------------------------------------
isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, ativo
    CPI  R16, 0
    BREQ int0_ativa

    CLR  R16
    STS  ativo, R16
    OUT  TCCR0B, R16           ; para T/C0
    OUT  TCNT0, R16
    CBI  PORTB, ONDA
    CBI  PORTD, LED_ST         ; pausado -> LED_ST aceso fixo (0)
    RJMP int0_fim

int0_ativa:
    LDI  R16, 1
    STS  ativo, R16
    CLR  R16
    OUT  TCNT0, R16
    LDI  R16, 0b0000_0010      ; prescaler 8 -> liga T/C0
    OUT  TCCR0B, R16

int0_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR INT1 (NEXT_PRESET)
;-----------------------------------------------------------------------------
isr_int1:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, preset_idx
    INC  R16
    CPI  R16, 4
    BRLO int1_ok
    CLR  R16
int1_ok:
    STS  preset_idx, R16
    LDI  R16, 1
    STS  req_preset, R16

    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```
