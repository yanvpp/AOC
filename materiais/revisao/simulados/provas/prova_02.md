# Prova Simulada 02 — Gerador de Onda 25 kHz + Contador de Ativações

**Nível:** Base+ (Evolução Direta da Avaliação Prática 3)  
**Microcontrolador:** ATmega328P @ `fosc = 16 MHz` · **Linguagem:** Assembly AVR (MPLABX)

---

## 1. Descrição do Sistema

Implemente um gerador de onda quadrada de alta precisão controlado por botão, com contagem de ativações armazenada na SRAM e indicação visual de paridade em LED **ativo em nível baixo**.

### Hardware e Pinos
- **Saída da onda (`ONDA`):** pino `PB0`.
- **LED de paridade (`LED_PAR`):** ligado entre `VCC` e o pino `PC0` (lógica invertida / **ativo em nível baixo**: `0` = aceso, `1` = apagado).
- **Botão `ATIVA`:** ligado entre `PD2` (`INT0`) e `GND`, utilizando **pull-up interno**.

---

## 2. Requisitos Funcionais

1. **Geração de Onda Quadrada (`T/C0` em Modo CTC):**
   - A onda em `PB0` deve ter frequência exata de **`25 kHz`** (ou seja, período total = `40 µs` → **meio período = `20 µs`** entre cada inversão de `PB0`).
   - Calcule o **prescaler** e o valor de **`OCR0A`** adequados para `fosc = 16 MHz` *(Atenção: verifique se `OCR0A` cabe em 8 bits `[0..255]`!)*.
   - A onda só deve ser gerada **enquanto o botão `ATIVA` estiver pressionado**. Quando o botão estiver solto, o `T/C0` deve ser **parado** (`CS02:00 = 000`) e o pino `PB0` deve permanecer **zerado (`0 V`)**.

2. **Interrupção Externa `INT0` (`PD2`):**
   - Configure `INT0` sensível a **qualquer mudança lógica** (`ISC01:00 = 01`).
   - Na ISR `isr_int0`:
     - Leia o estado real de `PD2` (`SBIC PIND, BOTAO`).
     - Se **pressionado (`0`)**: zere `TCNT0`, ligue o `T/C0` com o prescaler calculado, e **incremente** a variável `ativacoes` na SRAM.
     - Se **solto (`1`)**: pare o `T/C0`, zere `TCNT0` e force `PB0 = 0`.
     - **Proibido** saltar para `isr_tc0a` ou usar `delay` dentro da ISR!

3. **SRAM e Sub-rotina no `main`:**
   - Declare na SRAM (`.DSEG`, `.ORG SRAM_START`):
     - `ativacoes`: 1 byte (inicializado em `0`).
   - No `main` (laço infinito): leia `ativacoes` e chame a sub-rotina **`atualiza_paridade`**:
     - **Parâmetro:** `R20` = valor de `ativacoes`.
     - **Função:** testa o bit 0 de `R20` (`SBRS`/`SBRC` ou `ANDI`). Se o número de ativações for **ímpar** (bit 0 = 1), **acende** `LED_PAR` (`PC0 = 0`, ativo em baixo); se for **par** (bit 0 = 0), **apaga** `LED_PAR` (`PC0 = 1`).
     - Deve salvar e restaurar contexto na pilha.

---

## 3. Entregáveis Obrigatórios

1. **Memória de cálculo** explícita para `OCR0A` e escolha do prescaler.
2. **Fluxogramas** (`Reset/setup/main`, `atualiza_paridade`, `isr_int0`, `isr_tc0a`).
3. **Código Assembly AVR completo** pronto para montar no MPLABX.

---

## 4. Rubrica de Correção (10,0 pontos)

| Critério | Pontos |
|---|---|
| Fluxogramas corretos e separados por fluxo | 2,0 |
| Cálculo e configuração do `T/C0` CTC (`OCR0A`, `TCCR0A`, `TCCR0B`, `TIMSK0`, vetor `0x001C`) | 2,5 |
| Configuração e ISR da `INT0` (qualquer mudança, partida/parada de `T/C0`, sem saltos ilegais) | 2,5 |
| SRAM (`ativacoes`) + sub-rotina `atualiza_paridade` + lógica ativo-baixo correta | 1,5 |
| Salvamento de contexto, diretivas (`.INCLUDE`, `.ORG 0x0034`) e qualidade de código | 1,5 |
