# Simulados de Recuperação — AOC (ATmega328P / Assembly AVR / MPLABX)

Prova de recuperação em **08/12**, no modelo da **Avaliação Prática 3**, cobrindo cumulativamente:
**Fluxograma · SRAM · GPIO · Interrupção · Temporizador/Contador (T/C)**.

> **Como usar este material:**
> 1. Abra um arquivo em `provas/prova_XX.md` (não olhe o gabarito antes!).
> 2. Desenhe os **fluxogramas no papel** (ou draw.io) usando a notação dos slides.
> 3. Crie o projeto/arquivo `.ASM` no **MPLABX IDE** e tente fazer compilar e rodar no simulador (**IO View** + **Stimulus** + **Data Memory**).
> 4. Cronometre: mire terminar Provas 01–04 em ~45–60 min cada, e Provas 05–10 em ~60–75 min.
> 5. Só depois confira `gabaritos/gabarito_XX.ASM` e `gabaritos/fluxogramas_e_resolucoes.md`, e dê uma nota para si mesmo usando a rubrica de 10 pontos.

---

## Checklist Anti-Zero (Erros reais que custaram nota nas Provas 1, 2 e 3)

Passe por esta lista **antes de entregar** qualquer código na prova:

1. **Cabeçalho e diretivas obrigatórias:**
   - [ ] Tem `.INCLUDE <m328Pdef.inc>` no topo?
   - [ ] Tem `.DSEG` + `.ORG SRAM_START` (`0x0100`) antes de declarar variáveis `.BYTE`?
   - [ ] Tem `.CSEG` antes do código e `.ORG 0x0000` (`RJMP setup`)?
   - [ ] Tem `.ORG 0x0034` depois da tabela de vetores e antes de `setup:`? *(Sem isso, `setup:` sobrescreve os vetores seguintes!)*

2. **Vetores de interrupção (ATmega328P):**
   - [ ] `0x0000` → RESET
   - [ ] `0x0002` → `INT0` (pino `PD2`)
   - [ ] `0x0004` → `INT1` (pino `PD3`)
   - [ ] `0x0016` → `TIMER1 COMPA` (CTC do T/C1)
   - [ ] `0x001A` → `TIMER1 OVF` (Overflow do T/C1)
   - [ ] `0x001C` → `TIMER0 COMPA` (CTC do T/C0)
   - [ ] `0x0020` → `TIMER0 OVF` (Overflow do T/C0)

3. **Registradores: `SBI/CBI` vs `IN/OUT` vs `LDS/STS`:**
   - `0x00..0x1F` (aceita `SBI`, `CBI`, `SBIC`, `SBIS`, `IN`, `OUT`): `PINB/C/D`, `DDRB/C/D`, `PORTB/C/D`, `TIFR0/1`, `EIFR`, `EIMSK`, `GPIOR0`.
   - `0x20..0x3F` (aceita **apenas `IN` e `OUT`** — **NÃO** aceita `SBI/CBI`): `TCCR0A`, `TCCR0B`, `TCNT0`, `OCR0A`, `OCR0B`, `SREG`, `SPL`, `SPH`.
   - `>= 0x60` área estendida (aceita **apenas `LDS` e `STS`** — **NÃO** aceita `IN/OUT`): `EICRA`, `PCICR`, `PCMSK0..2`, `TIMSK0`, `TIMSK1`, `TCCR1A`, `TCCR1B`, `TCNT1H/L`, `OCR1AH/L`.
   - ⚠️ **16 bits no T/C1:** Escreva **byte alto primeiro (`OCR1AH`, `TCNT1H`)** e depois byte baixo (`OCR1AL`, `TCNT1L`); na leitura, leia byte baixo primeiro.

4. **Regras de Ouro das Interrupções (ISRs):**
   - [ ] **NUNCA** coloque `delay` dentro de uma ISR!
   - [ ] **NUNCA** salte de uma ISR para outra ISR (`RJMP isr_...`), nem dê `RCALL` que termina em `RETI`. Toda ISR deve terminar apenas com o seu próprio `RETI`.
   - [ ] Toda ISR e sub-rotina que modifica registradores ou flags deve **salvar e restaurar contexto** na pilha (`PUSH Rxx`, `IN R16, SREG`, `PUSH R16` ... ordem inversa `POP`, `OUT SREG`, `POP`)!
   - [ ] Toda sub-rotina deve ter **cabeçalho comentado** (descrição, entradas, saídas), **rótulos internos de loop** (nunca dar `BRNE nome_da_subrotina` se houver `PUSH` no início!) e terminar com `RET`.
   - [ ] Nunca esqueça `SEI` no final do `setup`!

5. **Fórmulas do T/C (@ `fosc = 16 MHz`):**
   - **Modo Normal (T/C0, TOP=255):** $t_{\text{estouro}} = \frac{256 \times \text{prescaler}}{16\,\text{MHz}}$ → `16 µs` (÷1), `128 µs` (÷8), `1,024 ms` (÷64), `4,096 ms` (÷256), `16,384 ms` (÷1024).
   - **Modo Normal com pré-carga:** $t = \frac{(256 - \text{TCNT0}_{\text{init}}) \times \text{prescaler}}{16\,\text{MHz}}$
   - **Modo CTC (T/C0 ou T/C1):** $t_{\text{comp}} = \frac{(\text{TOP} + 1) \times \text{prescaler}}{16\,\text{MHz}} \iff \text{TOP} = \frac{t \times 16\,\text{MHz}}{\text{prescaler}} - 1$
   - **Onda quadrada de frequência $f_{\text{onda}}$:** o pino **inverte** (`SBI PINx, n`) a cada **meio período** $t_{\text{comp}} = \frac{1}{2 f_{\text{onda}}}$.
   - **Ligar/desligar T/C:** escrever `CSx2:CSx0 = 000` em `TCCRxB` **para** o timer; escrever o prescaler (`001..101`) **inicia** o timer.

6. **Notação de Fluxograma:**
   - **Terminação** (retângulo arredondado): início com o nome da rotina (`Reset`, `isr_int0`, `sub_rotina`) e fim (`Retorno` / `RETI` / `RET`).
   - **Processo** (retângulo): atribuições, configurações, operações.
   - **Sub-rotina** (hexágono): chamada a sub-rotina (`RCALL ...`).
   - **Decisão** (losango): desvios condicionais (saídas `Sim`/`Não` ou `=0`/`!=0`).
   - **Fluxos separados:** desenhe um fluxograma para o programa principal (`Reset` → `setup` → `main`), um para cada **sub-rotina**, e um para cada **ISR**.

---

## Mapa das 10 Provas Simuladas

| Prova | Nível | Foco Principal | Tópicos Integrados |
|---|---|---|---|
| **01** | Base | Tabela na SRAM + `T/C0` Overflow + `INT0` | Fluxograma, `.DSEG`, ponteiro `Z`, `init_tabela`, `INT0` descida, `T/C0` normal |
| **02** | Base+ | Onda Quadrada 25 kHz (`T/C0` CTC) + `INT0` + LED ativo-baixo | Evolução da AP3: `T/C0` CTC (`prescaler 8`), `EICRA=0x01`, contador SRAM, sub-rotina |
| **03** | Intermediário | Logger Circular na SRAM + `T/C0` CTC 1 ms + `INT0`/`INT1` | `T/C0` CTC, contador auxiliar, `log[8]` com ponteiro `Y`, sub-rotina com contexto |
| **04** | Intermediário | Semáforo `T/C1` CTC (1 s exato) + `INT0` Pedestre | `T/C1` 16 bits (`OCR1AH/L`), máquina de estados na SRAM, sub-rotina de saída GPIO |
| **05** | Intermediário | `T/C0` com Pré-Carga (1 ms) + Vetor de Amostras + `busca_max` | Pré-carga `TCNT0`, vetor `amostras[6]`, sub-rotina genérica estilo AP1 (`X`, `R20`, `R22`) |
| **06** | Interm.+ | **Dois Timers (`T/C0` + `T/C1` CTC)** + Histórico na SRAM | 1 kHz em `PB0` (`T/C0`) + 0,5 s em `PB5` (`T/C1`), `INT0`, `INT1`, `zera_vetor` |
| **07** | Avançado | **Contador Externo no pino `T0` (`PD4`)** + Janela 1 s (`T/C1`) | `CS02:00 = 110`, `T/C1` CTC 1 s, buffer circular `Z`, sub-rotina de limiar/média |
| **08** | Avançado | Cofre com Timeout (`T/C1` CTC 4 s) + Comparação de Vetores | `init_vetor`, `compara_vetores` (`X`, `Y`, `R20` → `R22`), `INT0`/`INT1`, timeout |
| **09** | Avançado | Dimmer PWM por Software (`T/C0` CTC 100 µs) + Tabela SRAM | 10 níveis de PWM, `niveis[4]`, `INT0`/`INT1` saturação, barra LED 2 bits |
| **10** | Simulado Final | Estação Completa (`T/C0` CTC + `T/C1` CTC + SRAM + Sub-rotinas) | Multi-frequência em tabela, histórico circular, `busca_valor`, LED ativo-baixo + `INT0`/`INT1` |
