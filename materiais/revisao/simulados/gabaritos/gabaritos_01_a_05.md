# Gabaritos Comentados e Fluxogramas — Provas 01 a 05

> **Notação dos Fluxogramas (padrão da disciplina):**
> Nos diagramas Mermaid abaixo:
> - `([Texto])` = **Terminação** (retângulo arredondado: início com nome da rotina ou fim)
> - `[Texto]` = **Processo** (retângulo: ações/configurações)
> - `{{Texto}}` = **Sub-rotina** (hexágono: chamada `RCALL`)
> - `{Texto?}` = **Decisão** (losango: desvio condicional)

---

## Gabarito — Prova 01 (Tabela SRAM + `T/C0` Overflow + `INT0`)

### Cálculos (`T/C0` Modo Normal, prescaler `1024`, `fosc = 16 MHz`)
- $t_{\text{estouro}} = \frac{256 \times 1024}{16\,\text{MHz}} = 16{,}384\,\text{ms}$
- Tempos aproximados para `[15, 31, 61, 122]`: `0,246 s`, `0,508 s`, `0,999 s`, `1,999 s`.

### Fluxogramas (Prova 01)
```mermaid
flowchart TD
    R([Reset]) --> S["Configura GPIO (PB5, PC1:0 saída; PD2 pull-up)"]
    S --> IT{{"init_tabela(Z=tabela, R20=4)"}}
    IT --> V["indice=0, contagem=0, limite=15, req_led=0"]
    V --> AL{{"atualiza_leds_nivel(R20=0)"}}
    AL --> TC["Configura T/C0 Normal ÷1024 + TOIE0"]
    TC --> IN["Configura INT0 descida + SEI"]
    IN --> M{"req_led == 1?"}
    M -- Não --> M
    M -- Sim --> CL["req_led = 0; R20 = indice"]
    CL --> AL2{{"atualiza_leds_nivel"}}
    AL2 --> M

    I0([isr_int0]) --> SC0["Salva contexto (R16, R17, Z, SREG)"]
    SC0 --> IDX["indice++; se indice==4 -> indice=0"]
    IDX --> ZR["contagem = 0"]
    ZR --> RD["Z = tabela_tempos + indice; limite = (Z)"]
    RD --> FL["req_led = 1"]
    FL --> RC0["Restaura contexto"] --> E0([RETI])

    IT0([isr_tc0_ovf]) --> ST["Salva contexto (R16, R17, SREG)"]
    ST --> INC["contagem++"]
    INC --> CMP{"contagem >= limite?"}
    CMP -- Não --> SV["Salva contagem"]
    CMP -- Sim --> TG["Inverte PB5; contagem = 0"] --> SV
    SV --> RT["Restaura contexto"] --> E1([RETI])
```

### Código Assembly (`gabarito_01.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 01 - Seletor de Frequência com Tabela na SRAM, INT0 e T/C0 Overflow
; ============================================================================

.EQU LED_ALERTA = PB5
.EQU BOTAO_MODO = PD2

.DSEG
.ORG SRAM_START
    tabela_tempos: .BYTE 4     ; [15, 31, 61, 122] (~0.25s, 0.5s, 1s, 2s)
    indice:        .BYTE 1     ; índice atual (0..3)
    contagem:      .BYTE 1     ; contador de estouros do T/C0
    limite:        .BYTE 1     ; limite lido da tabela
    req_led:       .BYTE 1     ; flag para o main atualizar PC1:PC0

.CSEG
.ORG 0x0000                    ; Vetor de Reset
    RJMP setup

.ORG 0x0002                    ; Vetor da INT0 (PD2)
    RJMP isr_int0

.ORG 0x0020                    ; Vetor do T/C0 Overflow (TIMER0 OVF)
    RJMP isr_tc0_ovf

.ORG 0x0034                    ; Primeiro endereço livre após os vetores

;-----------------------------------------------------------------------------
; Configuração inicial de GPIO, SRAM, T/C0 e INT0
;-----------------------------------------------------------------------------
setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    ; GPIO: PB5 e PC1:PC0 como saídas, PD2 como entrada com pull-up
    SBI  DDRB, LED_ALERTA
    CBI  PORTB, LED_ALERTA

    SBI  DDRC, PC0
    SBI  DDRC, PC1
    CBI  PORTC, PC0
    CBI  PORTC, PC1

    CBI  DDRD, BOTAO_MODO
    SBI  PORTD, BOTAO_MODO

    ; Inicializa tabela na SRAM
    LDI  ZH, HIGH(tabela_tempos)
    LDI  ZL, LOW(tabela_tempos)
    LDI  R20, 4
    RCALL init_tabela

    ; Inicializa variáveis de controle
    CLR  R16
    STS  indice, R16
    STS  contagem, R16
    STS  req_led, R16

    LDS  R16, tabela_tempos    ; primeiro valor = 15
    STS  limite, R16

    CLR  R20                   ; exibe índice 0 em PC1:PC0
    RCALL atualiza_leds_nivel

    ; Configura T/C0 em Modo Normal com prescaler = 1024
    CLR  R16
    OUT  TCCR0A, R16           ; modo Normal (WGM01:00 = 00)
    LDI  R16, 0b0000_0101      ; CS02:00 = 101 -> prescaler 1024
    OUT  TCCR0B, R16
    LDI  R16, 0b0000_0001      ; TOIE0 = 1 (TIMSK0 na área estendida -> STS)
    STS  TIMSK0, R16

    ; Configura INT0 sensível à borda de descida
    LDI  R16, 0b0000_0010      ; ISC01:00 = 10 (EICRA na área estendida -> STS)
    STS  EICRA, R16
    SBI  EIMSK, INT0           ; habilita INT0

    SEI                        ; habilita interrupções globais

;-----------------------------------------------------------------------------
; Laço principal: atualiza LEDs de nível quando sinalizado pela INT0
;-----------------------------------------------------------------------------
main:
    LDS  R16, req_led
    CPI  R16, 1
    BRNE main

    CLR  R16
    STS  req_led, R16
    LDS  R20, indice
    RCALL atualiza_leds_nivel
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: init_tabela
; Descrição : Inicializa a tabela de 4 tempos na SRAM com [15, 31, 61, 122].
; Entradas  : Z (ZH:ZL) = ponteiro para o início do vetor
;             R20       = tamanho do vetor (4)
; Saídas    : Vetor preenchido na SRAM (contexto preservado)
;-----------------------------------------------------------------------------
init_tabela:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH ZL
    PUSH ZH
    PUSH R20

    CPI  R20, 4
    BRNE init_tab_fim          ; proteção simples caso tamanho != 4

    LDI  R16, 15
    ST   Z+, R16
    LDI  R16, 31
    ST   Z+, R16
    LDI  R16, 61
    ST   Z+, R16
    LDI  R16, 122
    ST   Z+, R16

init_tab_fim:
    POP  R20
    POP  ZH
    POP  ZL
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; Sub-rotina: atualiza_leds_nivel
; Descrição : Exibe os 2 bits menos significativos de R20 em PC1:PC0 sem
;             alterar os demais pinos da PORTC.
; Entradas  : R20 = índice (0..3)
; Saídas    : PC1:PC0 atualizados (contexto preservado)
;-----------------------------------------------------------------------------
atualiza_leds_nivel:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17

    IN   R16, PORTC
    ANDI R16, 0b1111_1100      ; limpa bits 1:0 mantendo 6:2 intactos
    MOV  R17, R20
    ANDI R17, 0b0000_0011      ; isola bits 1:0 do índice
    OR   R16, R17
    OUT  PORTC, R16

    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; ISR da INT0 (PD2): avança índice circular (0..3) e atualiza limite
;-----------------------------------------------------------------------------
isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH ZL
    PUSH ZH

    LDS  R16, indice
    INC  R16
    CPI  R16, 4
    BRLO int0_idx_ok
    CLR  R16
int0_idx_ok:
    STS  indice, R16

    CLR  R17
    STS  contagem, R17         ; zera contagem para transição limpa

    LDI  ZH, HIGH(tabela_tempos)
    LDI  ZL, LOW(tabela_tempos)
    ADD  ZL, R16               ; desloca ponteiro Z pelo índice
    ADC  ZH, R17               ; R17 == 0, soma eventual carry
    LD   R17, Z                ; lê tabela_tempos[indice]
    STS  limite, R17

    LDI  R16, 1
    STS  req_led, R16          ; solicita atualização de PC1:PC0 no main

    POP  ZH
    POP  ZL
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR do T/C0 Overflow: ocorre a cada 16,384 ms @ 16 MHz
;-----------------------------------------------------------------------------
isr_tc0_ovf:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17

    LDS  R16, contagem
    INC  R16
    LDS  R17, limite
    CP   R16, R17
    BRLO tc0_salva
    SBI  PINB, LED_ALERTA      ; inverte PB5
    CLR  R16                   ; reinicia contagem
tc0_salva:
    STS  contagem, R16

    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```

---

## Gabarito — Prova 02 (Onda 25 kHz `T/C0` CTC + `INT0` + LED Ativo-Baixo)

### Cálculos (`25 kHz` → meio período = `20 µs`)
- Com prescaler `1`: $\text{OCR0A} = \frac{20\,\mu\text{s} \times 16\,\text{MHz}}{1} - 1 = 319$ (**não cabe em 8 bits!**).
- Com **prescaler `8`** (`CS02:00 = 010`): $\text{OCR0A} = \frac{20\,\mu\text{s} \times 16\,\text{MHz}}{8} - 1 = 40 - 1 = \mathbf{39}$ (cabe em 8 bits, exato!).

### Fluxogramas (Prova 02)
```mermaid
flowchart TD
    R([Reset]) --> S["GPIO: PB0 saída=0, PC0 saída=1 (apagado), PD2 pull-up"]
    S --> V["ativacoes = 0; T/C0 CTC OCR0A=39, parado"]
    V --> I["INT0 qualquer mudança (EICRA=0x01) + SEI"]
    I --> M["R20 = ativacoes"] --> AP{{"atualiza_paridade(R20)"}} --> M

    T0([isr_tc0a]) --> TG["Inverte PB0 (SBI PINB, PB0)"] --> E0([RETI])

    I0([isr_int0]) --> SV["Salva R16, SREG"]
    SV --> BT{"PD2 == 0 (pressionado)?"}
    BT -- Sim --> ON["TCNT0=0; TCCR0B=÷8; ativacoes++"] --> RS["Restaura R16, SREG"] --> E1([RETI])
    BT -- Não --> OF["TCCR0B=0; TCNT0=0; PB0=0"] --> RS
```

### Código Assembly (`gabarito_02.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 02 - Onda 25 kHz (meio período 20 us) + Contador de Ativações
; ============================================================================

.EQU ONDA    = PB0
.EQU LED_PAR = PC0             ; ativo em nível baixo (0 = aceso, 1 = apagado)
.EQU BOTAO   = PD2

.DSEG
.ORG SRAM_START
    ativacoes: .BYTE 1         ; número de vezes que o botão foi pressionado

.CSEG
.ORG 0x0000
    RJMP setup

.ORG 0x0002                    ; Vetor INT0
    RJMP isr_int0

.ORG 0x001C                    ; Vetor TIMER0 COMPA
    RJMP isr_tc0a

.ORG 0x0034

setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    SBI  DDRB, ONDA
    CBI  PORTB, ONDA           ; onda inicia zerada

    SBI  DDRC, LED_PAR
    SBI  PORTC, LED_PAR        ; LED ativo em baixo inicia apagado (1)

    CBI  DDRD, BOTAO
    SBI  PORTD, BOTAO          ; pull-up interno em PD2

    CLR  R16
    STS  ativacoes, R16

    ; T/C0 Modo CTC: OCR0A = 39, inicia parado
    LDI  R16, 39
    OUT  OCR0A, R16
    LDI  R16, 0b0000_0010      ; WGM01 = 1 -> CTC
    OUT  TCCR0A, R16
    CLR  R16
    OUT  TCCR0B, R16           ; CS02:00 = 000 -> parado
    LDI  R16, 0b0000_0010      ; OCIE0A = 1
    STS  TIMSK0, R16

    ; INT0 qualquer mudança lógica (ISC01:00 = 01)
    LDI  R16, 0b0000_0001
    STS  EICRA, R16
    SBI  EIMSK, INT0

    SEI

main:
    LDS  R20, ativacoes
    RCALL atualiza_paridade
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: atualiza_paridade
; Descrição : Acende LED_PAR (PC0=0) se R20 for ímpar, apaga (PC0=1) se par.
; Entradas  : R20 = contador de ativações
; Saídas    : PC0 atualizado (contexto preservado)
;-----------------------------------------------------------------------------
atualiza_paridade:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    SBRC R20, 0                ; se bit 0 == 0 (par), pula RJMP
    RJMP par_impar
    SBI  PORTC, LED_PAR        ; par -> apaga LED (ativo em baixo)
    RJMP par_fim
par_impar:
    CBI  PORTC, LED_PAR        ; ímpar -> acende LED (ativo em baixo)
par_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; ISR do T/C0 Compare Match A: executa a cada 20 us quando ativo
;-----------------------------------------------------------------------------
isr_tc0a:
    SBI  PINB, ONDA
    RETI

;-----------------------------------------------------------------------------
; ISR da INT0 (PD2): liga T/C0 ao pressionar e para ao soltar
;-----------------------------------------------------------------------------
isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    SBIC PIND, BOTAO           ; se pressionado (0), pula salto
    RJMP int0_solto

    CLR  R16
    OUT  TCNT0, R16
    LDI  R16, 0b0000_0010      ; CS02:00 = 010 -> prescaler 8 (liga T/C0)
    OUT  TCCR0B, R16

    LDS  R16, ativacoes
    INC  R16
    STS  ativacoes, R16
    RJMP int0_fim

int0_solto:
    CLR  R16
    OUT  TCCR0B, R16           ; para T/C0
    OUT  TCNT0, R16
    CBI  PORTB, ONDA           ; garante saída em 0 V

int0_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```

---

## Gabarito — Prova 03 (Logger Circular 1 ms — Enunciado completo no chat)

### Cálculos (`1 ms` exato no `T/C0` CTC)
- Prescaler `64` (`CS02:00 = 011`): $\text{OCR0A} = \frac{1\,\text{ms} \times 16\,\text{MHz}}{64} - 1 = 250 - 1 = \mathbf{249}$.
- `500 ms` com contadores de 8 bits: `sub_ms` conta `0..249` (`250 ms`), `meio_seg` conta `2` ciclos de `250 ms` = `500 ms`.

### Código Assembly (`gabarito_03.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 03 - Logger Circular na SRAM com T/C0 CTC (1 ms) + INT0 + INT1
; ============================================================================

.EQU LED_RUN   = PB5
.EQU LED_CHEIO = PB4
.EQU BTN_START = PD2
.EQU BTN_MARK  = PD3

.DSEG
.ORG SRAM_START
    ativo:      .BYTE 1        ; 0=pausado, 1=ativo
    sub_ms:     .BYTE 1        ; 0..249
    meio_seg:   .BYTE 1        ; 0..1 (2 x 250 ms = 500 ms)
    log_idx:    .BYTE 1        ; 0..7
    log_cheio:  .BYTE 1        ; 0 ou 1
    req_gravar: .BYTE 1        ; flag solicitando gravação no main
    dado_log:   .BYTE 1        ; valor capturado no instante do INT1
    log_buf:    .BYTE 8        ; buffer circular de 8 bytes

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

    SBI  DDRB, LED_RUN
    CBI  PORTB, LED_RUN
    SBI  DDRB, LED_CHEIO
    CBI  PORTB, LED_CHEIO

    CBI  DDRD, BTN_START
    SBI  PORTD, BTN_START
    CBI  DDRD, BTN_MARK
    SBI  PORTD, BTN_MARK

    CLR  R16
    STS  ativo, R16
    STS  sub_ms, R16
    STS  meio_seg, R16
    STS  log_idx, R16
    STS  log_cheio, R16
    STS  req_gravar, R16

    LDI  YH, HIGH(log_buf)
    LDI  YL, LOW(log_buf)
    LDI  R20, 8
    LDI  R21, 0xFF
    RCALL limpa_buffer

    ; T/C0 CTC 1 ms (prescaler 64, OCR0A = 249)
    LDI  R16, 249
    OUT  OCR0A, R16
    LDI  R16, 0b0000_0010      ; WGM01 = 1
    OUT  TCCR0A, R16
    LDI  R16, 0b0000_0011      ; prescaler 64
    OUT  TCCR0B, R16
    LDI  R16, 0b0000_0010      ; OCIE0A = 1
    STS  TIMSK0, R16

    ; INT0 e INT1 em borda de descida (EICRA = 0b0000_1010)
    LDI  R16, 0x0A
    STS  EICRA, R16
    SBI  EIMSK, INT0
    SBI  EIMSK, INT1

    SEI

main:
    LDS  R16, req_gravar
    CPI  R16, 1
    BRNE main

    CLR  R16
    STS  req_gravar, R16

    LDI  YH, HIGH(log_buf)
    LDI  YL, LOW(log_buf)
    LDS  R20, log_idx
    LDS  R21, dado_log
    RCALL grava_log

    INC  R20
    CPI  R20, 8
    BRLO main_salva_idx
    CLR  R20
    LDI  R16, 1
    STS  log_cheio, R16
    SBI  PORTB, LED_CHEIO
main_salva_idx:
    STS  log_idx, R20
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: limpa_buffer
; Descrição : Preenche um vetor na SRAM com um valor constante.
; Entradas  : Y = início do vetor; R20 = tamanho [1..255]; R21 = valor
;-----------------------------------------------------------------------------
limpa_buffer:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH YL
    PUSH YH
    PUSH R20

limpa_loop:
    ST   Y+, R21
    DEC  R20
    BRNE limpa_loop

    POP  R20
    POP  YH
    POP  YL
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; Sub-rotina: grava_log
; Descrição : Escreve R21 na posição R20 do vetor apontado por Y.
; Entradas  : Y = base de log_buf; R20 = índice; R21 = dado
;-----------------------------------------------------------------------------
grava_log:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH YL
    PUSH YH

    CLR  R16
    ADD  YL, R20
    ADC  YH, R16
    ST   Y, R21

    POP  YH
    POP  YL
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; ISR INT0 (START/STOP): alterna ativo (0 <-> 1)
;-----------------------------------------------------------------------------
isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, ativo
    CPI  R16, 0
    BREQ int0_liga

    CLR  R16
    STS  ativo, R16
    STS  sub_ms, R16
    STS  meio_seg, R16
    CBI  PORTB, LED_RUN
    RJMP int0_fim

int0_liga:
    LDI  R16, 1
    STS  ativo, R16

int0_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR INT1 (MARCAR): captura sub_ms e solicita gravação no main
;-----------------------------------------------------------------------------
isr_int1:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, sub_ms
    STS  dado_log, R16
    LDI  R16, 1
    STS  req_gravar, R16

    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR T/C0 Compare Match A: executa a cada 1 ms
;-----------------------------------------------------------------------------
isr_tc0a:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, ativo
    CPI  R16, 1
    BRNE tc0_fim

    LDS  R16, sub_ms
    INC  R16
    CPI  R16, 250
    BRLO tc0_salva_sub

    CLR  R16
    STS  sub_ms, R16
    LDS  R16, meio_seg
    INC  R16
    CPI  R16, 2
    BRLO tc0_salva_meio

    CLR  R16
    SBI  PINB, LED_RUN         ; inverte a cada 500 ms exatos
tc0_salva_meio:
    STS  meio_seg, R16
    RJMP tc0_fim

tc0_salva_sub:
    STS  sub_ms, R16

tc0_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```

---

## Gabarito — Prova 04 (Semáforo `T/C1` CTC 1 s + `INT0` Pedestre)

### Cálculo (`1,000 s` exato no `T/C1` CTC com prescaler `256`)
- $\text{OCR1A} = \frac{1{,}0\,\text{s} \times 16\,\text{MHz}}{256} - 1 = 62500 - 1 = \mathbf{62499} = \mathbf{0\text{xF423}}$
- `HIGH(62499) = 0xF4`, `LOW(62499) = 0x23` (escrever `OCR1AH` antes de `OCR1AL`!).

### Fluxogramas (Prova 04)
```mermaid
flowchart TD
    R([Reset]) --> S["GPIO + SRAM: estado=0, tempo=5, tabela=[5,2,4]"]
    S --> AS{{"aplica_saidas_semaforo(R20=0)"}}
    AS --> TC["T/C1 CTC OCR1A=62499 ÷256 + OCIE1A; INT0 descida + SEI"]
    TC --> M["R20 = estado"] --> AS2{{"aplica_saidas_semaforo"}} --> M

    I0([isr_int0]) --> P1["Salva contexto; pedido_ped = 1; Restaura"] --> E0([RETI])

    T1([isr_tc1a]) --> SV["Salva contexto (R16, R17, Z, SREG)"]
    SV --> DEC["tempo_restante--"]
    DEC --> DZ{"tempo_restante == 0?"}
    DZ -- Não --> RS["Restaura contexto"] --> E1([RETI])
    DZ -- Sim --> NXT["Avança estado (0->1->2->0)"]
    NXT --> EV{"estado == 2 (Vermelho)?"}
    EV -- Não --> LD["tempo = tabela[estado]; LED_PED=0"] --> RS
    EV -- Sim --> PD{"pedido_ped == 1?"}
    PD -- Sim --> P6["tempo=6; LED_PED=1; pedido_ped=0"] --> RS
    PD -- Não --> P4["tempo=tabela[2] (4); LED_PED=0"] --> RS
```

### Código Assembly (`gabarito_04.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 04 - Semáforo Não-Bloqueante com T/C1 (CTC 1 s) + INT0 Pedestre
; ============================================================================

.EQU LED_VM    = PD5
.EQU LED_AM    = PD6
.EQU LED_VD    = PD7
.EQU LED_PED   = PB0
.EQU BTN_PED   = PD2

.DSEG
.ORG SRAM_START
    estado:         .BYTE 1    ; 0=VERDE, 1=AMARELO, 2=VERMELHO
    tempo_restante: .BYTE 1
    pedido_ped:     .BYTE 1
    tabela_duracao: .BYTE 3    ; [5, 2, 4]

.CSEG
.ORG 0x0000
    RJMP setup
.ORG 0x0002                    ; Vetor INT0
    RJMP isr_int0
.ORG 0x0016                    ; Vetor TIMER1 COMPA
    RJMP isr_tc1a
.ORG 0x0034

setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    SBI  DDRD, LED_VM
    SBI  DDRD, LED_AM
    SBI  DDRD, LED_VD
    CBI  DDRD, BTN_PED
    SBI  PORTD, BTN_PED        ; pull-up em PD2

    SBI  DDRB, LED_PED
    CBI  PORTB, LED_PED

    ; Inicializa tabela_duracao = [5, 2, 4]
    LDI  ZH, HIGH(tabela_duracao)
    LDI  ZL, LOW(tabela_duracao)
    LDI  R16, 5
    ST   Z+, R16
    LDI  R16, 2
    ST   Z+, R16
    LDI  R16, 4
    ST   Z+, R16

    CLR  R16
    STS  estado, R16
    STS  pedido_ped, R16
    LDI  R16, 5
    STS  tempo_restante, R16

    CLR  R20
    RCALL aplica_saidas_semaforo

    ; T/C1 Modo CTC (WGM12=1), prescaler 256 (CS12:10=100), OCR1A=62499
    CLR  R16
    STS  TCCR1A, R16
    LDI  R16, HIGH(62499)      ; escreve byte alto primeiro!
    STS  OCR1AH, R16
    LDI  R16, LOW(62499)
    STS  OCR1AL, R16
    LDI  R16, 0b0000_1100      ; WGM12=1, CS12=1 (prescaler 256)
    STS  TCCR1B, R16
    LDI  R16, 0b0000_0010      ; OCIE1A=1
    STS  TIMSK1, R16

    ; INT0 borda de descida
    LDI  R16, 0b0000_0010
    STS  EICRA, R16
    SBI  EIMSK, INT0

    SEI

main:
    LDS  R20, estado
    RCALL aplica_saidas_semaforo
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: aplica_saidas_semaforo
; Descrição : Atualiza PD7:PD5 conforme estado, preservando PD4:PD0 (pull-up PD2).
; Entradas  : R20 = estado (0=VERDE, 1=AMARELO, 2=VERMELHO)
;-----------------------------------------------------------------------------
aplica_saidas_semaforo:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17

    IN   R16, PORTD
    ANDI R16, 0b0001_1111      ; apaga PD7:PD5 mantendo PD2 pull-up intacto

    CPI  R20, 0
    BREQ sem_verde
    CPI  R20, 1
    BREQ sem_amarelo
    LDI  R17, (1 << LED_VM)
    RJMP sem_out
sem_verde:
    LDI  R17, (1 << LED_VD)
    RJMP sem_out
sem_amarelo:
    LDI  R17, (1 << LED_AM)
sem_out:
    OR   R16, R17
    OUT  PORTD, R16

    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; ISR INT0 (PD2): registra pedido de pedestre
;-----------------------------------------------------------------------------
isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDI  R16, 1
    STS  pedido_ped, R16

    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR T/C1 Compare Match A: executa a cada 1 s exato
;-----------------------------------------------------------------------------
isr_tc1a:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH ZL
    PUSH ZH

    LDS  R16, tempo_restante
    DEC  R16
    BRNE tc1_salva_tempo

    ; Tempo zerou: avança estado (0 -> 1 -> 2 -> 0)
    LDS  R16, estado
    INC  R16
    CPI  R16, 3
    BRLO tc1_est_ok
    CLR  R16
tc1_est_ok:
    STS  estado, R16

    CPI  R16, 2
    BRNE tc1_normal

    ; Entrando no VERMELHO (estado == 2)
    LDS  R17, pedido_ped
    CPI  R17, 1
    BRNE tc1_normal

    LDI  R16, 6                ; estende vermelho para 6 s
    SBI  PORTB, LED_PED
    CLR  R17
    STS  pedido_ped, R17
    RJMP tc1_salva_tempo

tc1_normal:
    CBI  PORTB, LED_PED
    LDI  ZH, HIGH(tabela_duracao)
    LDI  ZL, LOW(tabela_duracao)
    CLR  R17
    ADD  ZL, R16
    ADC  ZH, R17
    LD   R16, Z                ; R16 <- tabela_duracao[estado]

tc1_salva_tempo:
    STS  tempo_restante, R16

    POP  ZH
    POP  ZL
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```

---

## Gabarito — Prova 05 (Pré-Carga `T/C0` + Vetor `amostras[6]` + `calc_max_array`)

### Cálculo da Pré-Carga (`1 ms` com prescaler `64`)
- Tick do timer: $\frac{64}{16\,\text{MHz}} = 4\,\mu\text{s}$.
- Contagens para `1 ms`: $\frac{1000\,\mu\text{s}}{4\,\mu\text{s}} = 250$.
- Pré-carga: $\text{TCNT0}_{\text{init}} = 256 - 250 = \mathbf{6}$.

### Fluxogramas (Prova 05)
```mermaid
flowchart TD
    R([Reset]) --> S["GPIO + SRAM (medindo=0, ticks=0, idx=0, pronta=0); T/C0 Normal parado + TOIE0; INT0/1 descida; SEI"]
    S --> M{"amostra_pronta == 1?"}
    M -- Não --> M
    M -- Sim --> CL["amostra_pronta=0; X=amostras; R20=6"]
    CL --> MX{{"calc_max_array"}}
    MX --> C{"R22 >= 100?"}
    C -- Sim --> L1["PB5 = 1"] --> M
    C -- Não --> L0["PB5 = 0"] --> M

    T0([isr_tc0_ovf]) --> RL["TCNT0 = 6"] --> TK{"ticks == 255?"}
    TK -- Não --> IK["ticks++"] --> E0([RETI])
    TK -- Sim --> E0
```

### Código Assembly (`gabarito_05.ASM`)
```asm
.INCLUDE <m328Pdef.inc>

; ============================================================================
; PROVA 05 - Pré-Carga T/C0 (1 ms) + Vetor de Amostras + calc_max_array
; ============================================================================

.EQU LED_MEDINDO = PB0
.EQU LED_ALERTA  = PB5
.EQU BTN_INICIA  = PD2
.EQU BTN_CAPTURA = PD3
.EQU PRECARGA    = 6           ; 256 - 250 = 6 (250 * 4 us = 1 ms)

.DSEG
.ORG SRAM_START
    medindo:        .BYTE 1
    ticks:          .BYTE 1
    idx:            .BYTE 1
    amostra_pronta: .BYTE 1
    amostras:       .BYTE 6

.CSEG
.ORG 0x0000
    RJMP setup
.ORG 0x0002
    RJMP isr_int0
.ORG 0x0004
    RJMP isr_int1
.ORG 0x0020
    RJMP isr_tc0_ovf
.ORG 0x0034

setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    LDI  R16, HIGH(RAMEND)
    OUT  SPH, R16
    LDI  R16, LOW(RAMEND)
    OUT  SPL, R16

    SBI  DDRB, LED_MEDINDO
    CBI  PORTB, LED_MEDINDO
    SBI  DDRB, LED_ALERTA
    CBI  PORTB, LED_ALERTA

    CBI  DDRD, BTN_INICIA
    SBI  PORTD, BTN_INICIA
    CBI  DDRD, BTN_CAPTURA
    SBI  PORTD, BTN_CAPTURA

    CLR  R16
    STS  medindo, R16
    STS  ticks, R16
    STS  idx, R16
    STS  amostra_pronta, R16

    ; T/C0 Modo Normal, parado inicialmente, TOIE0=1
    CLR  R16
    OUT  TCCR0A, R16
    OUT  TCCR0B, R16
    LDI  R16, 0b0000_0001
    STS  TIMSK0, R16

    ; INT0 e INT1 borda de descida
    LDI  R16, 0x0A
    STS  EICRA, R16
    SBI  EIMSK, INT0
    SBI  EIMSK, INT1

    SEI

main:
    LDS  R16, amostra_pronta
    CPI  R16, 1
    BRNE main

    CLR  R16
    STS  amostra_pronta, R16

    LDI  XH, HIGH(amostras)
    LDI  XL, LOW(amostras)
    LDI  R20, 6
    RCALL calc_max_array

    CPI  R22, 100
    BRLO main_apaga
    SBI  PORTB, LED_ALERTA
    RJMP main
main_apaga:
    CBI  PORTB, LED_ALERTA
    RJMP main

;-----------------------------------------------------------------------------
; Sub-rotina: calc_max_array
; Descrição : Encontra o maior valor (unsigned) em um vetor de bytes na SRAM.
; Entradas  : X (XH:XL) = ponteiro para o início do vetor
;             R20       = tamanho do vetor [1..255]
; Saídas    : R22       = maior valor encontrado (contexto preservado)
;-----------------------------------------------------------------------------
calc_max_array:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH XL
    PUSH XH
    PUSH R20

    LD   R22, X+               ; assume o primeiro elemento como maior
    DEC  R20
    BREQ max_fim

max_loop:
    LD   R16, X+
    CP   R22, R16              ; compara R22 - R16 (unsigned)
    BRSH max_prox              ; se R22 >= R16, mantém R22
    MOV  R22, R16              ; senão atualiza R22
max_prox:
    DEC  R20
    BRNE max_loop

max_fim:
    POP  R20
    POP  XH
    POP  XL
    POP  R16
    OUT  SREG, R16
    POP  R16
    RET

;-----------------------------------------------------------------------------
; ISR T/C0 Overflow: pré-carga 6 -> 1 ms exato, satura ticks em 255
;-----------------------------------------------------------------------------
isr_tc0_ovf:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDI  R16, PRECARGA
    OUT  TCNT0, R16            ; recarrega pré-carga imediatamente

    LDS  R16, ticks
    CPI  R16, 255
    BREQ tc0_fim               ; satura em 255
    INC  R16
    STS  ticks, R16

tc0_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR INT0 (INICIA/PARA)
;-----------------------------------------------------------------------------
isr_int0:
    PUSH R16
    IN   R16, SREG
    PUSH R16

    LDS  R16, medindo
    CPI  R16, 0
    BREQ int0_inicia

    ; Parar medição
    CLR  R16
    STS  medindo, R16
    OUT  TCCR0B, R16
    CBI  PORTB, LED_MEDINDO
    RJMP int0_fim

int0_inicia:
    LDS  R16, idx
    CPI  R16, 6
    BRLO int0_mantem_idx
    CLR  R16
    STS  idx, R16
    STS  amostra_pronta, R16
    CBI  PORTB, LED_ALERTA
int0_mantem_idx:
    CLR  R16
    STS  ticks, R16
    LDI  R16, PRECARGA
    OUT  TCNT0, R16
    LDI  R16, 1
    STS  medindo, R16
    SBI  PORTB, LED_MEDINDO
    LDI  R16, 0b0000_0011      ; prescaler 64 -> inicia T/C0
    OUT  TCCR0B, R16

int0_fim:
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI

;-----------------------------------------------------------------------------
; ISR INT1 (CAPTURA): grava ticks em amostras[idx]
;-----------------------------------------------------------------------------
isr_int1:
    PUSH R16
    IN   R16, SREG
    PUSH R16
    PUSH R17
    PUSH XL
    PUSH XH

    LDS  R16, medindo
    CPI  R16, 1
    BRNE int1_fim

    LDS  R16, idx
    CPI  R16, 6
    BRSH int1_fim

    LDI  XH, HIGH(amostras)
    LDI  XL, LOW(amostras)
    CLR  R17
    ADD  XL, R16
    ADC  XH, R17

    LDS  R17, ticks
    ST   X, R17                ; amostras[idx] = ticks

    CLR  R17
    STS  ticks, R17

    INC  R16
    STS  idx, R16
    CPI  R16, 6
    BRNE int1_fim

    ; Completou 6 amostras
    LDI  R16, 1
    STS  amostra_pronta, R16
    CLR  R16
    STS  medindo, R16
    OUT  TCCR0B, R16           ; para T/C0
    CBI  PORTB, LED_MEDINDO

int1_fim:
    POP  XH
    POP  XL
    POP  R17
    POP  R16
    OUT  SREG, R16
    POP  R16
    RETI
```
