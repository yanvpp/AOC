# Prova Simulada 01 — Seletor de Frequência com Tabela na SRAM

**Nível:** Base Integrada  
**Microcontrolador:** ATmega328P @ `fosc = 16 MHz` · **Linguagem:** Assembly AVR (MPLABX)

---

## 1. Descrição do Sistema

Implemente um sistema de alerta luminoso com **4 velocidades de pisca** armazenadas em uma tabela na **SRAM**, selecionadas por botão via **interrupção externa** e temporizadas pelo **T/C0 em modo Normal (Overflow)**.

### Hardware e Pinos
- **LED principal (`LED_ALERTA`):** ligado em `PB5` (ativo em **nível alto**: `1` = aceso, `0` = apagado).
- **LEDs indicadores de nível (`LED_B1`, `LED_B0`):** ligados em `PC1` e `PC0` (ativos em **nível alto**). Exibem em binário o índice atual (`00`, `01`, `10`, `11`).
- **Botão `MODO`:** ligado entre `PD2` (`INT0`) e `GND`, utilizando o **resistor de pull-up interno**.

---

## 2. Requisitos Funcionais

1. **Tabela de Tempos na SRAM (`.DSEG`):**
   - Declare em `SRAM_START` (`0x0100`):
     - `tabela_tempos`: vetor de **4 bytes** contendo os valores `[15, 31, 61, 122]`.
     - `indice`: 1 byte (valor inicial `0`).
     - `contagem`: 1 byte (valor inicial `0`).
     - `limite`: 1 byte (guarda o limite atual lido da tabela, inicializado com o elemento `0`, isto é, `15`).
   - Crie a sub-rotina **`init_tabela`**:
     - **Parâmetros:** `Z` (`ZH:ZL`) apontando para o início da tabela na SRAM; `R20` = tamanho (`4`).
     - **Função:** preenche o vetor com `15, 31, 61, 122` (ou copia/carrega sequencialmente os valores definidos) e **preserva o contexto** na pilha (`PUSH`/`POP`, incluindo `SREG`).

2. **Temporizador/Contador `T/C0` (Modo Normal — Overflow):**
   - Configure o `T/C0` com **prescaler = 1024** (`16,384 ms` por estouro @ `16 MHz`) e habilite a interrupção por estouro (`TOIE0`).
   - Na ISR `isr_tc0_ovf`:
     - Incremente `contagem` na SRAM e compare com `limite`.
     - Quando `contagem >= limite`: inverta `PB5` (`SBI PINB, PB5`) e zere `contagem`.
     - *(Com `[15, 31, 61, 122]`, o LED piscará com meio período aproximado de `0,25 s`, `0,5 s`, `1,0 s` e `2,0 s`.)*

3. **Interrupção Externa `INT0` (`PD2`):**
   - Configure `INT0` para disparar na **borda de descida** (ao pressionar o botão).
   - Na ISR `isr_int0`:
     - Incremente `indice` de forma circular (`0 → 1 → 2 → 3 → 0`).
     - Zere `contagem` (para transição limpa).
     - Leia `tabela_tempos[indice]` usando o ponteiro `Z` (modo indireto com deslocamento ou somando o índice ao endereço base) e atualize `limite` na SRAM.
     - Atualize `PC1:PC0` (ou sinalize para o `main` atualizar via sub-rotina `atualiza_leds_nivel`).

4. **Sub-rotina `atualiza_leds_nivel`:**
   - **Parâmetro:** `R20` contendo `indice` (`0..3`).
   - Atualiza apenas os bits `PC1:PC0` da porta `C` mantendo os demais bits inalterados (use máscara `ANDI`/`ORI`). Preserva contexto.

---

## 3. Entregáveis Obrigatórios

1. **Fluxogramas** (notação dos slides):
   - Fluxo principal (`Reset` → `setup` → `main`).
   - Sub-rotinas `init_tabela` e `atualiza_leds_nivel`.
   - Rotinas de interrupção `isr_int0` e `isr_tc0_ovf`.
2. **Código Assembly AVR completo** (`.INCLUDE <m328Pdef.inc>`, vetores corretos, `.ORG 0x0034`, cabeçalhos nas sub-rotinas, salvamento de contexto completo).

---

## 4. Rubrica de Correção (10,0 pontos)

| Critério | Pontos |
|---|---|
| Fluxogramas corretos (fluxos separados, sem delay em ISR, símbolos corretos) | 2,0 |
| SRAM + Sub-rotinas (`init_tabela`, `atualiza_leds_nivel`, uso de ponteiro `Z`, contexto salvo) | 2,5 |
| Configuração de GPIO (`PB5`, `PC1:PC0`, `PD2` com pull-up) | 1,5 |
| Configuração e ISR da `INT0` (borda de descida, `EICRA` via `STS`, `EIMSK`, contexto, `RETI`) | 2,0 |
| Configuração e ISR do `T/C0` (prescaler 1024, `TIMSK0` via `STS`, vetor `0x0020`, lógica de contagem) | 2,0 |
