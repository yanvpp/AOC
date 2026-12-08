# Prova Extra — Estilo Direto da AP3 (Gerador 5 kHz Liga/Desliga por `INT0` + `T/C0` CTC @ 16 MHz)

## Enunciado

Desenvolva o **fluxograma** e o programa em **Assembly AVR** (`.ASM` para MPLAB X) de um **gerador de onda quadrada de 5 kHz com controle liga/desliga por clique no botão**, utilizando **GPIO, SRAM, Interrupção Externa (`INT0`) e `T/C0` em Modo CTC**, considerando $f_{\text{osc}} = 16\,\text{MHz}$.

---

## Mapeamento de pinos

- **`PB4` (`SAIDA`):** saída da onda quadrada (inicia em nível baixo `0`).
- **`PB5` (`LED_STATUS`):** LED indicador de funcionamento, ativo em nível alto (`1` = gerador ligado, `0` = desligado). Inicia **apagado**.
- **`PD2` (`INT0` — botão `BOTAO`):** entrada com pull-up interno (`0` = pressionado, `1` = solto).

---

## Requisitos de funcionamento

1. **Estado inicial (`setup`):**
   - Inicialize a pilha (`SPH`/`SPL` com `RAMEND`).
   - Declare na SRAM (`.DSEG` em `SRAM_START`) uma variável `ativo: .BYTE 1`, iniciada em `0` (`0` = desligado, `1` = ligado).
   - O `T/C0` deve iniciar **parado** (`TCCR0B = 0`), configurado em **Modo CTC** com interrupção por comparação A (`TIMER0 COMPA`, vetor `0x001C`) para gerar uma **onda quadrada de 5 kHz** ($T = 200\,\mu\text{s}$) em `PB4`.
   - Os pinos `PB4` e `PB5` iniciam em `0`.

2. **Controle pelo botão (`INT0` — `PD2`, borda de descida):**
   - Configure `INT0` para disparar **apenas na borda de descida** (cada clique no botão alterna o estado do gerador — **não** precisa manter segurado):
     - **Se estava desligado (`ativo == 0`):** muda `ativo` para `1`, acende `LED_STATUS` (`PB5 = 1`), zera `TCNT0` e **liga o `T/C0`** com o prescaler escolhido.
     - **Se estava ligado (`ativo == 1`):** muda `ativo` para `0`, **para o `T/C0`** (`TCCR0B = 0`), zera `TCNT0`, apaga `SAIDA` (`PB4 = 0`) e apaga `LED_STATUS` (`PB5 = 0`).

3. **Interrupção do `T/C0` (`isr_tc0a`):**
   - A cada interrupção por comparação A, inverte o estado do pino `PB4` (`SBI PINB, SAIDA`).

4. **Laço principal (`main`):**
   - Permanece livre em `rjmp main` (modelo *Round-Robin com interrupções*).

---

## Regras de avaliação (mesmo padrão da AP3)

- Fluxogramas separados (`Reset/setup/main`, `isr_int0` e `isr_tc0a`).
- Código compilável com `.INCLUDE <m328Pdef.inc>`, `.ORG 0x0034` após os vetores e `SEI`.
- Proibido saltar entre ISRs ou usar `delay` dentro de ISR.
- Salvamento e restauração de contexto (`R16` e `SREG`) corretos na `isr_int0`.
