# Gabarito — Prova Extra (Gerador de Duas Frequências com Tabela SRAM + `T/C0` CTC + `INT0`/`INT1`)

## Cálculos (`fosc = 16 MHz`, `T/C0` Modo CTC, prescaler `÷8`)

- 1 tick com prescaler `÷8` (`CS02:00 = 010`): $\frac{8}{16\,\text{MHz}} = 0{,}5\,\mu\text{s}$.
- **`modo = 0` (50 kHz):** $T = 20\,\mu\text{s} \implies t_{\text{int}} = \frac{T}{2} = 10\,\mu\text{s}$
  $$\text{OCR0A} = \frac{10\,\mu\text{s} \times 16\,\text{MHz}}{8} - 1 = 20 - 1 = \mathbf{19}$$
- **`modo = 1` (10 kHz):** $T = 100\,\mu\text{s} \implies t_{\text{int}} = \frac{T}{2} = 50\,\mu\text{s}$
  $$\text{OCR0A} = \frac{50\,\mu\text{s} \times 16\,\text{MHz}}{8} - 1 = 100 - 1 = \mathbf{99}$$
- **`EICRA`:** `INT1` borda de descida (`ISC11:10 = 10`) + `INT0` qualquer mudança (`ISC01:00 = 01`) → `0b0000_1001 = 0x09` (via **`STS`**).

---

## Fluxogramas

```mermaid
flowchart TD
    R([Reset]) --> SP["Inicializa SP (SPH/SPL = RAMEND)"]
    SP --> IO["GPIO: PB5=0, PC0=1 (ativo-baixo), PD2/PD3 pull-up"]
    IO --> RAM["tab_top=[19,99], modo=0, trocas=0"]
    RAM --> TC["T/C0 CTC: OCR0A=19, WGM01=1, OCIE0A=1, parado"]
    TC --> EX["EICRA=0x09 (STS), EIMSK=INT0|INT1, SEI"]
    EX --> M["R20 = modo"]
    M --> SUB{{"atualiza_led_modo"}}
    SUB --> M

    I0([isr_int0]) --> S0["Salva R16, SREG"]
    S0 --> B0{"PD2 == 0?"}
    B0 -- Sim --> ON["TCNT0=0; TCCR0B=÷8 (liga)"]
    B0 -- Não --> OFF["TCCR0B=0; TCNT0=0; PB5=0"]
    ON --> R0["Restaura SREG, R16"] --> E0([RETI])
    OFF --> R0

    I1([isr_int1]) --> S1["Salva R16, R17, Z, SREG"]
    S1 --> T1["trocas++; modo = modo XOR 1"]
    T1 --> RD["Z = tab_top + modo; OCR0A = (Z); TCNT0 = 0"]
    RD --> R1["Restaura Z, R17, SREG, R16"] --> E1([RETI])

    TC0([isr_tc0a]) --> TG["Inverte PB5 (SBI PINB, PB5)"] --> ET([RETI])
```

---

## Código Assembly (`gabarito_extra_duas_frequencias.ASM`)

```asm
;=============================================================================
; Prova Extra - Gerador de Duas Frequências (50 kHz / 10 kHz) @ 16 MHz
; T/C0 Modo CTC (prescaler 8, OCR0A = 19 ou 99) + INT0 + INT1 + Tabela SRAM
;=============================================================================
.INCLUDE <m328Pdef.inc>

.EQU OUT_SIG  = PB5          ; saída da onda quadrada (inicia em 0)
.EQU LED_MODO = PC0          ; LED ativo em nível baixo (0=aceso, 1=apagado)
.EQU BTN_HAB  = PD2          ; INT0: habilita onda enquanto pressionado
.EQU BTN_FREQ = PD3          ; INT1: alterna frequência na borda de descida

.DSEG
.ORG SRAM_START
    tab_top: .BYTE 2         ; [19, 99] -> 50 kHz e 10 kHz com prescaler 8
    modo:    .BYTE 1         ; 0 = 50 kHz, 1 = 10 kHz
    trocas:  .BYTE 1         ; contador de pressionamentos em INT1

.CSEG
.ORG 0x0000                  ; Vetor de Reset
    rjmp setup

.ORG 0x0002                  ; Vetor da INT0 (PD2 - HABILITA)
    rjmp isr_int0

.ORG 0x0004                  ; Vetor da INT1 (PD3 - FREQ)
    rjmp isr_int1

.ORG 0x001C                  ; Vetor do TIMER0 COMPA (Modo CTC)
    rjmp isr_tc0a

.ORG 0x0034                  ; Primeiro endereço livre após os vetores
setup:
    ; Inicializa o ponteiro da pilha (SP = RAMEND = 0x08FF)
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16

    ; Configura GPIO
    sbi  DDRB, OUT_SIG       ; PB5 como saída
    cbi  PORTB, OUT_SIG      ; onda inicia em 0

    sbi  DDRC, LED_MODO      ; PC0 como saída
    sbi  PORTC, LED_MODO     ; ativo-baixo -> inicia apagado (1)

    cbi  DDRD, BTN_HAB       ; PD2 como entrada com pull-up
    sbi  PORTD, BTN_HAB
    cbi  DDRD, BTN_FREQ      ; PD3 como entrada com pull-up
    sbi  PORTD, BTN_FREQ

    ; Inicializa tabela e variáveis na SRAM
    ldi  ZH, HIGH(tab_top)
    ldi  ZL, LOW(tab_top)
    ldi  r16, 19             ; tab_top[0] = 19 (50 kHz @ ÷8)
    st   Z+, r16
    ldi  r16, 99             ; tab_top[1] = 99 (10 kHz @ ÷8)
    st   Z, r16

    clr  r16
    sts  modo, r16           ; modo = 0
    sts  trocas, r16         ; trocas = 0

    ; Configura T/C0 em Modo CTC (inicia parado)
    out  TCNT0, r16          ; TCNT0 = 0
    ldi  r16, 19             ; TOP inicial = 19 (modo 0 = 50 kHz)
    out  OCR0A, r16
    ldi  r16, 0b0000_0010    ; WGM01 = 1 -> modo CTC
    out  TCCR0A, r16
    clr  r16
    out  TCCR0B, r16         ; CS02:00 = 000 -> T/C0 inicia parado
    ldi  r16, 0b0000_0010    ; OCIE0A = 1 (habilita int. comparação A)
    sts  TIMSK0, r16         ; TIMSK0 na área estendida -> STS

    ; Configura INT0 (qualquer mudança = 01) e INT1 (borda de descida = 10)
    ldi  r16, 0b0000_1001    ; EICRA = 0x09 (área estendida -> STS)
    sts  EICRA, r16
    sbi  EIMSK, INT0
    sbi  EIMSK, INT1

    sei                      ; habilita interrupções globais

main:
    lds  r20, modo           ; lê modo atual da SRAM
    rcall atualiza_led_modo  ; atualiza LED indicador em PC0
    rjmp main

;-----------------------------------------------------------------------------
; Sub-rotina: atualiza_led_modo
; Descrição : Atualiza o LED ativo-baixo em PC0 conforme o modo de frequência.
; Entradas  : R20 = modo atual (0 -> apaga PC0=1; 1 -> acende PC0=0)
; Saídas    : Pino PC0 atualizado (contexto preservado)
;-----------------------------------------------------------------------------
atualiza_led_modo:
    push r16
    in   r16, SREG
    push r16

    tst  r20                 ; modo == 0?
    breq led_modo_apaga
    cbi  PORTC, LED_MODO     ; modo 1 -> acende LED ativo-baixo (0)
    rjmp led_modo_fim

led_modo_apaga:
    sbi  PORTC, LED_MODO     ; modo 0 -> apaga LED ativo-baixo (1)

led_modo_fim:
    pop  r16
    out  SREG, r16
    pop  r16
    ret

;-----------------------------------------------------------------------------
; ISR da INT0 (PD2 - HABILITA): liga T/C0 pressionado, desliga solto
;-----------------------------------------------------------------------------
isr_int0:
    push r16
    in   r16, SREG
    push r16

    sbic PIND, BTN_HAB       ; pressionado (0)? Se solto (1), pula para desliga
    rjmp int0_solto

    clr  r16
    out  TCNT0, r16          ; zera contagem para primeiro pulso completo
    ldi  r16, 0b0000_0010    ; CS02:00 = 010 -> prescaler 8 (liga T/C0)
    out  TCCR0B, r16
    rjmp int0_fim

int0_solto:
    clr  r16
    out  TCCR0B, r16         ; para o T/C0
    out  TCNT0, r16          ; zera TCNT0
    cbi  PORTB, OUT_SIG      ; garante saída em nível baixo

int0_fim:
    pop  r16
    out  SREG, r16
    pop  r16
    reti

;-----------------------------------------------------------------------------
; ISR da INT1 (PD3 - FREQ): conta troca, alterna modo e atualiza OCR0A
;-----------------------------------------------------------------------------
isr_int1:
    push r16
    in   r16, SREG
    push r16
    push r17
    push ZL
    push ZH

    ; Incrementa contador de trocas
    lds  r16, trocas
    inc  r16
    sts  trocas, r16

    ; Alterna modo (0 <-> 1)
    lds  r16, modo
    ldi  r17, 1
    eor  r16, r17
    sts  modo, r16

    ; Lê tab_top[modo] usando ponteiro Z com propagação de carry
    ldi  ZH, HIGH(tab_top)
    ldi  ZL, LOW(tab_top)
    clr  r17
    add  ZL, r16
    adc  ZH, r17
    ld   r16, Z

    out  OCR0A, r16          ; aplica novo TOP
    clr  r16
    out  TCNT0, r16          ; zera TCNT0 para evitar wrap-around se TOP diminuiu

    pop  ZH
    pop  ZL
    pop  r17
    pop  r16
    out  SREG, r16
    pop  r16
    reti

;-----------------------------------------------------------------------------
; ISR do T/C0 Compare Match A: inverte PB5 a cada meio período
;-----------------------------------------------------------------------------
isr_tc0a:
    sbi  PINB, OUT_SIG       ; toggle em PB5 (não altera flags nem regs)
    reti
```
