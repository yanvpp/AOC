# Provas Simuladas 04 a 10 — Recuperação AOC (ATmega328P)

Todas as provas abaixo assumem **ATmega328P @ `fosc = 16 MHz`**, Assembly AVR no **MPLABX IDE**, usando `.INCLUDE <m328Pdef.inc>`.

---

# Prova Simulada 04 — Semáforo Não-Bloqueante com T/C1 (16 bits) + Pedestre

**Nível:** Intermediário

## 1. Descrição do Sistema
Substitua os atrasos bloqueantes (`delay`) de um semáforo por uma temporização precisa de **1 segundo exato** usando o **T/C1 de 16 bits em modo CTC**, integrado a uma **máquina de estados na SRAM** e um botão de **pedestre via `INT0`**.

### Hardware e Pinos
- **LED Vermelho (`LED_VM`):** `PD5` (ativo em nível alto).
- **LED Amarelo (`LED_AM`):** `PD6` (ativo em nível alto).
- **LED Verde (`LED_VD`):** `PD7` (ativo em nível alto).
- **LED Pedestre (`LED_PED`):** `PB0` (ativo em nível alto — acende apenas durante o estágio Vermelho quando houver pedido de pedestre).
- **Botão `PEDESTRE`:** `PD2` (`INT0`), ligado ao `GND` com **pull-up interno**.

## 2. Requisitos Funcionais
1. **Tempos e Estados na SRAM (`.DSEG`, `.ORG SRAM_START`):**
   - `estado`: 1 byte (`0 = VERDE`, `1 = AMARELO`, `2 = VERMELHO`; inicia em `0`).
   - `tempo_restante`: 1 byte (inicia em `5`).
   - `pedido_ped`: 1 byte (`0 = sem pedido`, `1 = pedido pendente`; inicia em `0`).
   - `tabela_duracao`: **3 bytes** na SRAM com `[5, 2, 4]` (Verde = `5 s`, Amarelo = `2 s`, Vermelho = `4 s`).
   - Regras de transição a cada `1 s`:
     - Decrementa `tempo_restante`. Se ainda `> 0`, permanece no estado atual.
     - Se chegou a `0`, avança o estado (`0 → 1 → 2 → 0`):
       - Ao entrar em `AMARELO` (`1`): carrega `2 s` e apaga `LED_PED`.
       - Ao entrar em `VERMELHO` (`2`): se `pedido_ped == 1`, carrega **`6 s`** (em vez de `4 s`), acende `LED_PED` (`PB0 = 1`) e zera `pedido_ped`; senão carrega `4 s` (lendo de `tabela_duracao`) e mantém `LED_PED` apagado.
       - Ao entrar em `VERDE` (`0`): carrega `5 s` (de `tabela_duracao`) e apaga `LED_PED`.
2. **T/C1 (16 bits) em Modo CTC (`1 s` exato):**
   - Modo CTC com TOP em `OCR1A` (`WGM12 = 1` em `TCCR1B`, `WGM11:10 = 00` em `TCCR1A`), **prescaler = 256** (`CS12:10 = 100`).
   - Calcule o valor de 16 bits de **`OCR1A`** para **`1,000 s` exato** @ `16 MHz` e carregue `OCR1AH` **antes** de `OCR1AL` usando **`STS`**.
   - Habilite `OCIE1A` em `TIMSK1` (vetor **`0x0016`**).
3. **Interrupção Externa `INT0` (`PD2`):**
   - Borda de descida (`EICRA = 0b0000_0010`).
   - Na ISR `isr_int0`: grava `pedido_ped = 1` na SRAM, preservando contexto.
4. **Sub-rotina `aplica_saidas_semaforo`:**
   - **Parâmetro:** `R20 = estado` (`0`, `1` ou `2`).
   - Garante que **apenas o LED correspondente** em `PD7:PD5` fique aceso, **sem alterar `PD2` nem o pull-up de `PD2`**. Preserva contexto.

## 3. Entregáveis e Rubrica (10,0 pts)
- Cálculo de `OCR1A` (decimal e hex) + Fluxogramas (`Reset/setup/main`, `aplica_saidas_semaforo`, `isr_tc1a`, `isr_int0`) **[2,0]**.
- `T/C1` CTC 16 bits (`TCCR1A/B`, `OCR1AH/L` via `STS`, `TIMSK1`, `0x0016`) **[2,5]**.
- Máquina de estados e tabela na SRAM **[2,0]**.
- `INT0` + preservação de `PD2` em `PORTD` **[2,0]**.
- Contexto, `.ORG 0x0034`, cabeçalhos e clareza **[1,5]**.

---

# Prova Simulada 05 — Coletor com Pré-Carga no T/C0 e Busca de Máximo na SRAM

**Nível:** Intermediário

## 1. Descrição do Sistema
Implemente um medidor de intervalos entre acionamentos de botão: o **T/C0 em Modo Normal com pré-carga em `TCNT0`** gera base exata de **`1 ms`**, acumulando até `255` ticks entre eventos. Ao capturar 6 amostras, uma sub-rotina genérica na SRAM calcula o **maior valor** registrado.

### Hardware e Pinos
- **LED `MEDINDO`:** `PB0` (ativo em nível alto — aceso enquanto a medição estiver ativa).
- **LED `ALERTA_MAX`:** `PB5` (ativo em nível alto — acende se o maior valor entre as 6 amostras for `>= 100`).
- **Botão `INICIA_PARA`:** `PD2` (`INT0`), ligado ao `GND` com **pull-up interno**.
- **Botão `CAPTURA`:** `PD3` (`INT1`), ligado ao `GND` com **pull-up interno**.

## 2. Requisitos Funcionais
1. **Base de Tempo `1 ms` via Pré-Carga no `T/C0` (Modo Normal):**
   - Modo Normal (`TCCR0A = 0`) com **prescaler = 64** (`CS02:00 = 011`, tick = `4 µs`).
   - Calcule a **pré-carga** inicial de `TCNT0` para estourar a cada **`1 ms` exato** (`250` ticks).
   - Na ISR `isr_tc0_ovf` (vetor `0x0020`): recarregue **`TCNT0`** imediatamente com a pré-carga e incremente `ticks` na SRAM com **saturação em `255`**.
2. **SRAM e Vetor de Amostras (`.DSEG`, `.ORG SRAM_START`):**
   - `medindo`: 1 byte (`0` = parado, `1` = contando).
   - `ticks`: 1 byte (`0..255`).
   - `idx`: 1 byte (`0..6`).
   - `amostra_pronta`: 1 byte (`0` ou `1`).
   - `amostras`: **vetor de 6 bytes** (`.BYTE 6`).
3. **Interrupções Externas (`INT0` e `INT1`, borda de descida):**
   - **`isr_int0` (`INICIA_PARA`):** alterna `medindo` (`0 ↔ 1`). Se `1`: zera `ticks`, carrega a pré-carga em `TCNT0`, liga `T/C0` (`CS02:00 = 011`), acende `PB0`; se `idx == 6`, reinicia `idx = 0`, `amostra_pronta = 0` e apaga `PB5`. Se `0`: para `T/C0` (`CS02:00 = 000`) e apaga `PB0`.
   - **`isr_int1` (`CAPTURA`):** se `medindo == 1` e `idx < 6`, grava `ticks` em `amostras[idx]` via ponteiro `X`, zera `ticks` e incrementa `idx`. Se `idx == 6`, seta `amostra_pronta = 1`, para `T/C0`, zera `medindo` e apaga `PB0`.
4. **Sub-rotina Genérica `calc_max_array` (estilo Prova 1):**
   - **Parâmetros:** `X` (`XH:XL`) = ponteiro para o vetor; `R20` = tamanho (`[1..255]`).
   - **Retorno:** `R22` = **maior valor** encontrado. Preserva contexto (`X`, `R20`, auxiliares, `SREG`).
   - No `main`: quando `amostra_pronta == 1`, chama `calc_max_array` para `amostras` (tamanho `6`); se `R22 >= 100`, acende `PB5`; senão apaga `PB5`.

## 3. Entregáveis e Rubrica (10,0 pts)
- Cálculo da pré-carga + Fluxogramas **[2,0]**.
- `T/C0` Normal com pré-carga + saturação em `255` **[2,0]**.
- Sub-rotina `calc_max_array` (`X`, `R20` → `R22`, contexto, cabeçalho) **[2,5]**.
- `INT0` e `INT1` + indexação em `amostras[6]` **[2,0]**.
- GPIO, `.ORG 0x0034` e clareza **[1,5]**.

---

# Prova Simulada 06 — Dois Timers Simultâneos (`T/C0` + `T/C1`) + Histórico na SRAM

**Nível:** Intermediário+

## 1. Descrição do Sistema
Implemente um módulo com **duas bases de tempo independentes por hardware** operando ao mesmo tempo: um *heartbeat* contínuo de `0,5 s` no `T/C1` e uma sirene/onda quadrada de `1 kHz` no `T/C0` controlada por botão, registrando as últimas 4 ativações na SRAM.

### Hardware e Pinos
- **LED `HEARTBEAT`:** `PB5` (ativo em nível alto — pisca continuamente a cada **`0,5 s` exatos**).
- **Saída `SIRENE`:** `PB0` (gera onda quadrada de **`1 kHz` exatos** — meio período = **`500 µs`** — apenas quando o alarme estiver ativo; zerada quando inativo).
- **Botão `ALARME`:** `PD2` (`INT0`), ligado ao `GND` com **pull-up interno**.
- **Botão `LIMPA_HIST`:** `PD3` (`INT1`), ligado ao `GND` com **pull-up interno**.

## 2. Requisitos Funcionais
1. **`T/C1` em Modo CTC (`0,5 s` exatos contínuo):**
   - Prescaler `256`, calcule `OCR1A` para `500 ms` exatos @ `16 MHz`.
   - Habilite `OCIE1A` (vetor `0x0016`). A ISR `isr_tc1a` apenas inverte `PB5` (`SBI PINB, PB5`) e incrementa um contador global `segundos_ticks` (1 byte na SRAM, saturado ou livre `0..255`).
2. **`T/C0` em Modo CTC (`1 kHz` → meio período `500 µs`):**
   - Prescaler `64`, calcule `OCR0A` para `500 µs` exatos @ `16 MHz`.
   - Habilite `OCIE0A` (vetor `0x001C`). A ISR `isr_tc0a` apenas inverte `PB0` (`SBI PINB, PB0`).
   - `T/C0` inicia **parado** (`CS02:00 = 000`).
3. **SRAM e Sub-rotina `zera_vetor`:**
   - Declare `alarme_ativo` (1 byte), `segundos_ticks` (1 byte), `hist_idx` (1 byte, `0..3`), `historico` (`.BYTE 4`).
   - Crie a sub-rotina **`zera_vetor`**: parâmetros `X` = ponteiro inicial, `R20` = tamanho (`[1..255]`). Preenche com `0` e preserva contexto. Chamada no `setup` e quando `INT1` for pressionada.
4. **`INT0` e `INT1` (borda de descida):**
   - **`isr_int0`:** alterna `alarme_ativo` (`0 ↔ 1`). Se passar a `1`: zera `TCNT0`, liga `T/C0` (`CS02:00 = 011`), e grava o valor atual de `segundos_ticks` em `historico[hist_idx]`, avançando `hist_idx` circularmente (`0..3`). Se passar a `0`: para `T/C0` (`CS02:00 = 000`) e zera `PB0`.
   - **`isr_int1`:** seta uma flag `req_limpar = 1` na SRAM para o `main` chamar `zera_vetor` (evitando loops na ISR!).

## 3. Entregáveis e Rubrica (10,0 pts)
- Cálculos de `OCR1A` e `OCR0A` + Fluxogramas **[2,0]**.
- `T/C1` CTC (`0x0016`) + `T/C0` CTC (`0x001C`) operando simultaneamente **[3,0]**.
- `INT0` (liga/desliga `T/C0` + grava histórico) + `INT1` (flag para `main`) **[2,0]**.
- Sub-rotina `zera_vetor` com ponteiro `X` + contexto salvo **[1,5]**.
- GPIO, `.ORG 0x0034` e qualidade de código **[1,5]**.

---

# Prova Simulada 07 — Contador de Eventos Externos (`T0 / PD4`) + Janela de 1 s (`T/C1`)

**Nível:** Avançado

## 1. Descrição do Sistema
Implemente um **frequencímetro / tacômetro de pulsos**: o **T/C0** atua como **contador de eventos externos** no pino `T0` (`PD4`), enquanto o **T/C1** em modo CTC gera uma janela exata de **1 segundo** para amostrar a contagem, armazenar em um buffer circular na SRAM e acionar um alerta caso ultrapasse um limiar.

### Hardware e Pinos
- **Entrada de pulsos `SENSOR`:** pino **`PD4` (`T0`)**, configurado como entrada com **pull-up interno** (sensor/botão gera bordas de descida para o `GND`).
- **LED `ALERTA_RPM`:** pino `PC0` (**ativo em nível baixo**: `0` = aceso se última leitura `>= 10` pulsos/s; `1` = apagado se `< 10`).
- **LED `AMOSTRA`:** pino `PB5` (ativo em nível alto — pisca/inverte a cada janela de `1 s` concluída).
- **Botão `RESET_HIST`:** pino `PD2` (`INT0`), ligado ao `GND` com **pull-up interno**.

## 2. Requisitos Funcionais
1. **`T/C0` como Contador Externo em `T0` (`PD4`):**
   - Configure `TCCR0A = 0` (modo normal) e `TCCR0B = 0b0000_0110` (`CS02:00 = 110` → clock externo no pino `T0`, **borda de descida**).
   - Não precisa de interrupção do `T/C0`; o hardware incrementa `TCNT0` automaticamente a cada pulso em `PD4`.
2. **`T/C1` em Modo CTC (`1,000 s` exato):**
   - Prescaler `256`, `OCR1A = 62499`, `OCIE1A = 1`, vetor `0x0016`.
   - Na ISR `isr_tc1a`:
     - Lê `TCNT0` e logo em seguida **zera `TCNT0`**.
     - Armazena a leitura em `ultima_leitura` e seta `nova_amostra = 1` na SRAM.
     - Inverte `PB5` (`SBI PINB, PB5`).
3. **SRAM e Sub-rotina `registra_e_verifica`:**
   - Declare na SRAM: `ultima_leitura` (1 byte), `nova_amostra` (1 byte), `buf_idx` (1 byte, `0..7`), `leituras` (`.BYTE 8`).
   - No `main`: quando `nova_amostra == 1`, limpa `nova_amostra` e chama **`registra_e_verifica`**, que:
     - Grava `ultima_leitura` em `leituras[buf_idx]` usando ponteiro **`Z`** e avança `buf_idx` circularmente (`0..7`).
     - Compara `ultima_leitura` com `10`: se `>= 10`, acende `PC0` (nível baixo = `CBI PORTC, PC0`); senão apaga `PC0` (`SBI PORTC, PC0`).
     - Preserva todo o contexto na pilha.
4. **`INT0` (`PD2`, borda de descida):**
   - Zera `TCNT0`, zera `buf_idx`, zera `ultima_leitura` e apaga `PC0` (`SBI PORTC, PC0`).

## 3. Entregáveis e Rubrica (10,0 pts)
- Fluxogramas (`Reset/setup/main`, `registra_e_verifica`, `isr_tc1a`, `isr_int0`) **[2,0]**.
- `T/C0` configurado como contador externo em `T0` (`PD4`, `CS02:00 = 110`) **[2,0]**.
- `T/C1` CTC `1 s` (`0x0016`) lendo e zerando `TCNT0` **[2,5]**.
- Sub-rotina `registra_e_verifica` com ponteiro `Z` + LED ativo-baixo + `INT0` **[2,0]**.
- Contexto, `.ORG 0x0034` e clareza **[1,5]**.

---

# Prova Simulada 08 — Cofre Digital com Timeout (`T/C1` 4 s) e Comparação de Vetores

**Nível:** Avançado

## 1. Descrição do Sistema
Implemente um sistema de senha de **4 dígitos binários** (`0` ou `1`) inseridos por dois botões (`INT0` e `INT1`), com **timeout de 4 segundos** por hardware via `T/C1` e validação por sub-rotina genérica de comparação de vetores na SRAM.

### Hardware e Pinos
- **Botão `BIT_0`:** `PD2` (`INT0`), pull-up interno.
- **Botão `BIT_1`:** `PD3` (`INT1`), pull-up interno.
- **LED `LIBERADO` (Verde):** `PB0` (ativo em nível alto).
- **LED `ERRO` (Vermelho):** `PB1` (ativo em nível alto).

## 2. Requisitos Funcionais
1. **Vetores na SRAM (`.DSEG`, `.ORG SRAM_START`):**
   - `senha`: `.BYTE 4` — inicializado pela sub-rotina **`init_senha`** com a sequência `[0, 1, 1, 0]`.
   - `entrada`: `.BYTE 4` — recebe os 4 bits digitados pelo usuário.
   - `pos`: 1 byte (`0..4`, quantidade de dígitos já inseridos).
   - `timeout_cnt`: 1 byte (`0..4`, conta segundos de inatividade).
   - `tentativa_pronta`: 1 byte (`0` ou `1`).
2. **Interrupções `INT0` e `INT1` (borda de descida):**
   - Quando `pos < 4`:
     - `isr_int0` grava `0` em `entrada[pos]`; `isr_int1` grava `1` em `entrada[pos]`.
     - Ambos incrementam `pos`, zeram `timeout_cnt`, apagam `PB0` e `PB1`, e garantem que o `T/C1` esteja rodando (ou reiniciam `TCNT1 = 0`).
     - Quando `pos` atingir `4`, setam `tentativa_pronta = 1`.
3. **`T/C1` em Modo CTC (`1 s` exato → Timeout de `4 s`):**
   - Prescaler `256`, `OCR1A = 62499`, `OCIE1A = 1` (vetor `0x0016`).
   - Inicia **parado** (`CS12:10 = 000`). Passa a contar após o 1º dígito (`pos > 0`).
   - A cada `1 s`, se `pos > 0` e `pos < 4`, incrementa `timeout_cnt`. Se `timeout_cnt == 4`: cancela tentativa (`pos = 0`, `timeout_cnt = 0`, para `T/C1` e pisca/acende `PB1` indicando erro de timeout).
4. **Sub-rotina Genérica `compara_vetores` (estilo Prova 1):**
   - **Parâmetros:** `X` (`XH:XL`) = vetor A; `Y` (`YH:YL`) = vetor B; `R20` = tamanho (`[1..255]`).
   - **Retorno:** `R22 = 1` se todos os elementos forem iguais, `R22 = 0` se houver qualquer diferença.
   - Preserva contexto (`X`, `Y`, `R20`, auxiliares, `SREG`).
   - No `main`: quando `tentativa_pronta == 1`, para `T/C1`, limpa `tentativa_pronta` e `pos = 0`, chama `compara_vetores` (`senha`, `entrada`, `4`) e acende `PB0` se `R22 == 1` ou `PB1` se `R22 == 0`.

## 3. Entregáveis e Rubrica (10,0 pts)
- Fluxogramas (`Reset/setup/main`, `init_senha`, `compara_vetores`, `isr_int0`, `isr_int1`, `isr_tc1a`) **[2,0]**.
- Sub-rotinas `init_senha` e `compara_vetores` (`X`, `Y`, `R20` → `R22`, contexto) **[2,5]**.
- `INT0` e `INT1` gravando em `entrada[pos]` e reiniciando timeout **[2,0]**.
- `T/C1` CTC `1 s` + lógica de timeout `4 s` + escrita segura em `TCNT1H/L` **[2,0]**.
- GPIO, `.ORG 0x0034` e clareza **[1,5]**.

---

# Prova Simulada 09 — Dimmer PWM por Software (`T/C0` CTC 100 µs) + Tabela SRAM

**Nível:** Avançado

## 1. Descrição do Sistema
Implemente um controlador de brilho (**PWM por software** a **`1 kHz`** com 10 passos de ciclo de trabalho) usando `T/C0` em modo CTC, tabela de níveis na SRAM e botões de incremento/decremento com saturação via `INT0` e `INT1`.

### Hardware e Pinos
- **LED PWM (`LED_DIM`):** `PB5` (ativo em nível alto).
- **LEDs indicadores de nível (`IND_1`, `IND_0`):** `PC1` e `PC0` (exibem índice `0..3` em binário).
- **Botão `SOBE`:** `PD2` (`INT0`), pull-up interno.
- **Botão `DESCE`:** `PD3` (`INT1`), pull-up interno.

## 2. Requisitos Funcionais
1. **`T/C0` em Modo CTC (`100 µs` exatos):**
   - Prescaler `8` (`CS02:00 = 010`). Calcule `OCR0A` para **`100 µs`** @ `16 MHz`.
   - Com um contador `passo` variando de `0` a `9` (10 passos = `1 ms` → `1 kHz`), na ISR `isr_tc0a`:
     - Compara `passo` com `duty_atual` (lido da SRAM): se `passo < duty_atual`, liga `PB5` (`SBI PORTB, PB5`); senão desliga `PB5` (`CBI PORTB, PB5`).
     - Incrementa `passo`; se `passo == 10`, zera `passo`.
2. **Tabela de Níveis na SRAM (`.DSEG`, `.ORG SRAM_START`):**
   - `niveis`: `.BYTE 4` contendo `[2, 5, 8, 10]` (equivalentes a `20%`, `50%`, `80%`, `100%` de duty cycle).
   - `nivel_idx`: 1 byte (`0..3`, inicia em `0`).
   - `duty_atual`: 1 byte (inicia com `niveis[0] = 2`).
   - `passo`: 1 byte (inicia em `0`).
3. **Sub-rotina `atualiza_nivel`:**
   - Lê `nivel_idx`, acessa `niveis[nivel_idx]` usando ponteiro **`Z`** na SRAM, atualiza `duty_atual` na SRAM e atualiza `PC1:PC0` sem alterar os demais bits de `PORTC`. Preserva contexto.
4. **`INT0` (`SOBE`) e `INT1` (`DESCE`), borda de descida:**
   - **`isr_int0`:** incrementa `nivel_idx` apenas se `< 3` (satura em `3`).
   - **`isr_int1`:** decrementa `nivel_idx` apenas se `> 0` (satura em `0`).
   - Ambos setam flag `req_atualiza = 1` para o `main` chamar `atualiza_nivel` (ou atualizam diretamente — **use flag para o `main` chamar `atualiza_nivel`**!).

## 3. Entregáveis e Rubrica (10,0 pts)
- Cálculo de `OCR0A` + Fluxogramas **[2,0]**.
- `T/C0` CTC `100 µs` + lógica PWM de 10 passos sem glitch para `duty = 10` **[2,5]**.
- SRAM (`niveis[4]`, `nivel_idx`) + sub-rotina `atualiza_nivel` com ponteiro `Z` e máscara `PORTC` **[2,5]**.
- `INT0` e `INT1` com saturação em `[0..3]` **[1,5]**.
- Contexto, `.ORG 0x0034` e clareza **[1,5]**.

---

# Prova Simulada 10 — Simulado Final Completo (T/C0 + T/C1 + SRAM + Sub-rotinas + INT0/INT1)

**Nível:** Prova Completa ("Chefão" estilo AP3 + AP1 + AP2)

## 1. Descrição do Sistema
Implemente uma **estação geradora de frequência programável** que reúne todos os blocos do curso:
- Geração de onda quadrada selecionável em `PB0` usando **`T/C0` em modo CTC**;
- Pisca de status em LED **ativo em baixo** (`PD7`) usando **`T/C1` em modo CTC** (`500 ms` exatos);
- Tabela de *presets* e histórico circular na **SRAM** manipulados por sub-rotinas genéricas com ponteiros `X` e `Y`;
- Controle completo por **`INT0`** (Liga/Pausa) e **`INT1`** (Troca Preset + Grava Histórico).

### Hardware e Pinos
- **Saída de onda (`ONDA`):** `PB0`.
- **LED Status (`LED_ST`):** `PD7` (**ativo em nível baixo**: `0` = aceso, `1` = apagado).
- **LEDs indicadores do Preset (`PR1`, `PR0`):** `PC1` e `PC0` (ativos em nível alto, mostram `0..3` em binário).
- **Botão `RUN_PAUSE`:** `PD2` (`INT0`), pull-up interno.
- **Botão `NEXT_PRESET`:** `PD3` (`INT1`), pull-up interno.

## 2. Requisitos Funcionais
1. **Tabela de Presets e Histórico na SRAM (`.DSEG`, `.ORG SRAM_START`):**
   - `presets_ocr`: `.BYTE 4` inicializado pela sub-rotina **`init_presets`** com os valores `[24, 49, 99, 199]`.
     *(Com `T/C0` CTC e prescaler `8`: meio período = `12,5 µs` [40 kHz], `25 µs` [20 kHz], `50 µs` [10 kHz], `100 µs` [5 kHz].)*
   - `historico`: `.BYTE 6` (guarda os últimos 6 valores de `OCR0A` selecionados pelo usuário; inicia zerado pela sub-rotina **`clear_array`**).
   - Variáveis de estado: `ativo` (`0` ou `1`, inicia em `0`), `preset_idx` (`0..3`, inicia em `0`), `hist_idx` (`0..5`, inicia em `0`), `req_preset` (`0` ou `1`).
2. **`T/C0` em Modo CTC (`PB0`):**
   - Modo CTC (`WGM01 = 1`), `OCIE0A = 1` (vetor `0x001C`), `OCR0A` inicializado com `presets_ocr[0] = 24`.
   - Inicia **parado** (`CS02:00 = 000`). Quando `ativo == 1`, roda com **prescaler `8`** (`CS02:00 = 010`).
   - `isr_tc0a`: apenas `SBI PINB, PB0` + `RETI`.
3. **`T/C1` em Modo CTC (`500 ms` exatos contínuo):**
   - Prescaler `256`, `OCR1A = 31249`, `OCIE1A = 1` (vetor `0x0016`).
   - `isr_tc1a`: se `ativo == 1`, inverte `PD7` (`SBI PIND, PD7`); se `ativo == 0`, mantém `PD7` aceso fixo (`CBI PORTD, PD7` — lembre que é ativo em baixo!).
4. **`INT0` e `INT1` (borda de descida):**
   - **`isr_int0` (`RUN_PAUSE`):** alterna `ativo` (`0 ↔ 1`). Se `1`: zera `TCNT0` e liga `T/C0` (`CS02:00 = 010`). Se `0`: para `T/C0` (`CS02:00 = 000`), zera `PB0` (`CBI PORTB, PB0`) e acende fixo `PD7` (`CBI PORTD, PD7`).
   - **`isr_int1` (`NEXT_PRESET`):** avança `preset_idx` circularmente (`0..3`) e seta `req_preset = 1` na SRAM.
5. **Sub-rotinas Obrigatórias:**
   - **`init_presets`**: preenche `presets_ocr` com `[24, 49, 99, 199]` via ponteiro `X`.
   - **`clear_array`**: zera qualquer vetor na SRAM (`X` = ponteiro, `R20` = tamanho).
   - **`aplica_preset_e_historico`**: chamada no `main` quando `req_preset == 1` (e no `setup`). Lê `presets_ocr[preset_idx]` via `X`, atualiza `OCR0A` (e zera `TCNT0`), atualiza `PC1:PC0`, e registra o novo `OCR0A` em `historico[hist_idx]` via ponteiro `Y` (avançando `hist_idx` circularmente `0..5`).

## 3. Entregáveis e Rubrica (10,0 pts)
- Cálculos das 4 frequências (`OCR0A`) e de `OCR1A` + Fluxogramas completos **[2,0]**.
- `T/C0` CTC dinâmico (`OCR0A` variável + liga/desliga) + `T/C1` CTC `500 ms` **[2,5]**.
- SRAM + 3 sub-rotinas com ponteiros `X` e `Y`, cabeçalhos e contexto salvo **[2,5]**.
- `INT0` e `INT1` + LED ativo-baixo `PD7` + máscara em `PC1:PC0` **[1,5]**.
- Organização, `.INCLUDE`, `.ORG 0x0034` e ausência de erros conceituais **[1,5]**.
