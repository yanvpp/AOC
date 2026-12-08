# Prova Extra — Gerador de Onda Quadrada de Duas Frequências (`T/C0` CTC + Tabela SRAM + `INT0`/`INT1`)

## Enunciado

Desenvolva o **fluxograma** e o programa em **Assembly AVR** (`.ASM` para MPLAB X) de um **gerador de onda quadrada de duas frequências** utilizando **GPIO, SRAM, Sub-rotina, Interrupções Externas (`INT0` e `INT1`) e `T/C0` em Modo CTC**, considerando $f_{\text{osc}} = 16\,\text{MHz}$.

---

## Mapeamento de pinos

- **`PB5` (`OUT_SIG`):** saída da onda quadrada (inicia em nível baixo `0`).
- **`PC0` (`LED_MODO`):** LED indicador do modo de frequência, **ativo em nível baixo** (`0` = aceso, `1` = apagado). Inicia **apagado**.
- **`PD2` (`INT0` — botão `HABILITA`):** entrada com pull-up interno (`0` = pressionado, `1` = solto).
- **`PD3` (`INT1` — botão `FREQ`):** entrada com pull-up interno (`0` = pressionado, `1` = solto).

---

## Requisitos de funcionamento

1. **Memória SRAM (`.DSEG` em `SRAM_START`):**
   - `tab_top: .BYTE 2` — inicializada no `setup` com os dois valores de `OCR0A` das duas frequências;
   - `modo: .BYTE 1` — modo atual (`0` ou `1`, inicia em `0`);
   - `trocas: .BYTE 1` — conta quantas vezes o botão `FREQ` foi pressionado (inicia em `0`).

2. **Controle de disparo (`INT0` — `PD2`):**
   - **Enquanto** `HABILITA` estiver pressionado (`0`), o `T/C0` (Modo CTC, interrupção `TIMER0 COMPA`) gera a onda quadrada em `PB5`.
   - Assim que `HABILITA` for **solto** (`1`), o `T/C0` deve ser **parado**, `TCNT0` zerado e `PB5` forçado para `0`.

3. **Troca de frequência (`INT1` — `PD3`):**
   - A cada **pressionamento** (borda de descida) do botão `FREQ`:
     - Incremente `trocas` na SRAM;
     - Alterne `modo` entre `0` e `1`;
     - Carregue em `OCR0A` o valor de `tab_top[modo]` e zere `TCNT0`.
   - **Frequências exigidas (ambas com o mesmo prescaler `÷8` no `T/C0`):**
     - **`modo = 0` (inicial):** **50 kHz** ($T = 20\,\mu\text{s} \implies t_{\text{int}} = 10\,\mu\text{s}$).
     - **`modo = 1`:** **10 kHz** ($T = 100\,\mu\text{s} \implies t_{\text{int}} = 50\,\mu\text{s}$).

4. **Laço principal e Sub-rotina (`atualiza_led_modo`):**
   - No `main`, leia `modo` em `R20` e chame `atualiza_led_modo` (cabeçalho comentado + salvamento de contexto):
     - `R20 == 0` → apaga `LED_MODO` (`PC0 = 1`);
     - `R20 == 1` → acende `LED_MODO` (`PC0 = 0`).
