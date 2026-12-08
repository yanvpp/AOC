# Tabela Rápida de Cálculos — T/C0 (8 bits) e T/C1 (16 bits) @ 16 MHz

> **Fórmulas essenciais ($f_{\text{osc}} = 16\,\text{MHz}$):**
> - **Modo Normal (estouro):** $t_{\text{estouro}} = \frac{(256\text{ ou }65536) \times \text{prescaler}}{16\,\text{MHz}}$
> - **Modo Normal com pré-carga:** $\text{TCNT}_{\text{init}} = (256\text{ ou }65536) - \frac{t \times 16\,\text{MHz}}{\text{prescaler}}$
> - **Modo CTC (comparação A):** $\text{TOP} = \text{OCRxA} = \frac{t_{\text{int}} \times 16\,\text{MHz}}{\text{prescaler}} - 1$
> - **Onda quadrada de frequência $f_{\text{onda}}$ (com `SBI PINx, bit` na ISR):**
>   o pino inverte **2 vezes por período**, então **$t_{\text{int}} = \dfrac{T}{2} = \dfrac{1}{2 \cdot f_{\text{onda}}}$**!

---

## 1. Bits de Prescaler (`CSx2:CSx0` em `TCCR0B` e `TCCR1B`)

| `CSx2:0` | Binário (`TCCR0B` Normal/CTC) | Binário (`TCCR1B` **CTC** com `WGM12=1`) | Prescaler | 1 tick @ 16 MHz | Estouro `T/C0` (256 ticks) | Estouro `T/C1` (65536 ticks) |
|---|---|---|---|---|---|---|
| `000` | `0b0000_0000` | `0b0000_1000` *(ou `0x00`)* | **Parado** | — | — | — |
| `001` | `0b0000_0001` | `0b0000_1001` | **÷ 1** | 62,5 ns | 16 µs | 4,096 ms |
| `010` | `0b0000_0010` | `0b0000_1010` | **÷ 8** | 0,5 µs | 128 µs | 32,768 ms |
| `011` | `0b0000_0011` | `0b0000_1011` | **÷ 64** | 4 µs | 1,024 ms | 262,144 ms |
| `100` | `0b0000_0100` | `0b0000_1100` | **÷ 256** | 16 µs | 4,096 ms | **1,048576 s** |
| `101` | `0b0000_0101` | `0b0000_1101` | **÷ 1024** | 64 µs | 16,384 ms | **4,194304 s** |
| `110` | `0b0000_0110` | `0b0000_1110` | Externo `T0`/`T1` descida | — | — | — |
| `111` | `0b0000_0111` | `0b0000_1111` | Externo `T0`/`T1` subida | — | — | — |

---

## 2. `T/C0` em Modo CTC — Tempos Exatos Diretos (`0 ≤ OCR0A ≤ 255`)

Configuração base do `T/C0` CTC:
- `OUT TCCR0A, R16` com `0b0000_0010` (`WGM01 = 1`)
- `STS TIMSK0, R16` com `0b0000_0010` (`OCIE0A = 1`) — **área estendida (`STS`)**
- Vetor: **`.ORG 0x001C`** (`TIMER0 COMPA`)

| $t_{\text{int}}$ desejado | Se for onda quadrada ($f_{\text{onda}} = \frac{1}{2 t_{\text{int}}}$) | Prescaler | `TCCR0B` | `OCR0A` (TOP) | Opção alternativa |
|---|---|---|---|---|---|
| **2,5 µs** | 200 kHz ($T = 5\,\mu\text{s}$) | ÷ 1 | `0b0000_0001` | **39** | ÷ 8, `OCR0A = 4` |
| **5 µs** | 100 kHz ($T = 10\,\mu\text{s}$) | ÷ 1 | `0b0000_0001` | **79** | ÷ 8, `OCR0A = 9` |
| **10 µs** | 50 kHz ($T = 20\,\mu\text{s}$) | ÷ 1 | `0b0000_0001` | **159** | ÷ 8, `OCR0A = 19` |
| **20 µs** | 25 kHz ($T = 40\,\mu\text{s}$) | ÷ 8 | `0b0000_0010` | **39** | ÷ 64, `OCR0A = 4` |
| **25 µs** | 20 kHz ($T = 50\,\mu\text{s}$) | ÷ 8 | `0b0000_0010` | **49** | — |
| **50 µs** | 10 kHz ($T = 100\,\mu\text{s}$) | ÷ 8 | `0b0000_0010` | **99** | — |
| **100 µs** | 5 kHz ($T = 200\,\mu\text{s}$) | ÷ 8 | `0b0000_0010` | **199** | ÷ 64, `OCR0A = 24` |
| **200 µs** | 2,5 kHz ($T = 400\,\mu\text{s}$) | ÷ 64 | `0b0000_0011` | **49** | — |
| **500 µs** | 1 kHz ($T = 1\,\text{ms}$) | ÷ 64 | `0b0000_0011` | **124** | — |
| **1 ms** | 500 Hz ($T = 2\,\text{ms}$) | ÷ 64 | `0b0000_0011` | **249** | — |
| **2 ms** | 250 Hz ($T = 4\,\text{ms}$) | ÷ 256 | `0b0000_0100` | **124** | — |
| **4 ms** | 125 Hz ($T = 8\,\text{ms}$) | ÷ 256 | `0b0000_0100` | **249** | — |
| **8 ms** | 62,5 Hz ($T = 16\,\text{ms}$) | ÷ 1024 | `0b0000_0101` | **124** | — |
| **16 ms** | 31,25 Hz ($T = 32\,\text{ms}$) | ÷ 1024 | `0b0000_0101` | **249** | — |

> **Pegadinhas sem `OCR0A` exato em 1 tiro no `T/C0`:**
> - **250 µs** (2 kHz): use `50 µs` (`÷8`, `OCR0A = 99`) com `N = 5` interrupções, ou `T/C1` (`÷1`, `OCR1A = 3999` / `÷8`, `OCR1A = 499`).
> - **5 ms** (100 Hz): use `1 ms` (`÷64`, `OCR0A = 249`) com `N = 5` interrupções.
> - **10 ms** (50 Hz): use `2 ms` (`÷256`, `OCR0A = 124`) com `N = 5` (ou `1 ms` com `N = 10`).

---

## 3. Tempos Longos no `T/C0` CTC (com contador de software `N` na ISR)

| Tempo total desejado | Base ($t_{\text{bloco}}$) | Prescaler | `OCR0A` | Nº de interrupções (`N`) | Conferência |
|---|---|---|---|---|---|
| **50 ms** | 1 ms | ÷ 64 | 249 | **50** | $50 \times 1\,\text{ms} = 50\,\text{ms}$ |
| **100 ms** | 2 ms | ÷ 256 | 124 | **50** | $50 \times 2\,\text{ms} = 100\,\text{ms}$ |
| **200 ms** | 4 ms | ÷ 256 | 249 | **50** | $50 \times 4\,\text{ms} = 200\,\text{ms}$ |
| **250 ms** | 2 ms | ÷ 256 | 124 | **125** | $125 \times 2\,\text{ms} = 250\,\text{ms}$ |
| **500 ms** | 4 ms | ÷ 256 | 249 | **125** | $125 \times 4\,\text{ms} = 500\,\text{ms}$ |
| **1 s (exato)** | **8 ms** | **÷ 1024** | **124** | **125** | $125 \times 8\,\text{ms} = 1000\,\text{ms}$ |
| **1 s (alternativa)** | 4 ms | ÷ 256 | 249 | **250** | $250 \times 4\,\text{ms} = 1000\,\text{ms}$ |
| **2 s (exato)** | **8 ms** | **÷ 1024** | **124** | **250** | $250 \times 8\,\text{ms} = 2000\,\text{ms}$ |
| **2 s (alternativa)** | 16 ms | ÷ 1024 | 249 | **125** | $125 \times 16\,\text{ms} = 2000\,\text{ms}$ |
| **4 s (exato)** | 16 ms | ÷ 1024 | 249 | **250** | $250 \times 16\,\text{ms} = 4000\,\text{ms}$ |

---

## 4. `T/C1` (16 bits) em Modo CTC — Sem Contador Auxiliar (`0 ≤ OCR1A ≤ 65535`)

Configuração base do `T/C1` CTC (tudo via **`STS`**, byte **ALTO** primeiro!):
- `STS TCCR1A, R16` com `0x00`
- `STS OCR1AH, R16` com `HIGH(TOP)` e depois `STS OCR1AL, R16` com `LOW(TOP)`
- `STS TIMSK1, R16` com `0b0000_0010` (`OCIE1A = 1`)
- `STS TCCR1B, R16` com `0b0000_1xxx` (`WGM12 = 1` + prescaler)
- Vetor: **`.ORG 0x0016`** (`TIMER1 COMPA`)

| Tempo exato ($t_{\text{int}}$) | Prescaler | `TCCR1B` (CTC) | `OCR1A` (decimal) | `OCR1A` (hex: `H` / `L`) |
|---|---|---|---|---|
| **10 ms** | ÷ 8 | `0b0000_1010` | **19999** | `0x4E` / `0x1F` |
| **20 ms** | ÷ 8 | `0b0000_1010` | **39999** | `0x9C` / `0x3F` |
| **50 ms** | ÷ 64 | `0b0000_1011` | **12499** | `0x30` / `0xD3` |
| **100 ms** | ÷ 64 | `0b0000_1011` | **24999** | `0x61` / `0xA7` |
| **200 ms** | ÷ 64 | `0b0000_1011` | **49999** | `0xC3` / `0x4F` |
| **250 ms** | ÷ 64 | `0b0000_1011` | **62499** | `0xF4` / `0x23` |
| **500 ms** | ÷ 256 | `0b0000_1100` | **31249** | `0x7A` / `0x11` |
| **1,0 s** | **÷ 256** | **`0b0000_1100`** | **62499** | **`0xF4` / `0x23`** |
| **1,0 s (alt.)** | ÷ 1024 | `0b0000_1101` | **15624** | `0x3D` / `0x08` |
| **2,0 s** | **÷ 1024** | **`0b0000_1101`** | **31249** | **`0x7A` / `0x11`** |
| **4,0 s** | **÷ 1024** | **`0b0000_1101`** | **62499** | **`0xF4` / `0x23`** |

---

## 5. Resumo Rápido de Registradores, Instruções e Vetores

| Timer | Registradores de controle / contagem | Instrução obrigatória | Habilitação (`TIMSKx`) | Vetor OVF | Vetor COMPA |
|---|---|---|---|---|---|
| **T/C0** (8 bits) | `TCCR0A`, `TCCR0B`, `TCNT0`, `OCR0A`, `OCR0B` | `IN` / `OUT` | `TIMSK0` (**`STS`**): bit 0=`TOIE0`, bit 1=`OCIE0A` | `0x0020` | `0x001C` |
| **T/C1** (16 bits) | `TCCR1A`, `TCCR1B`, `TCNT1H/L`, `OCR1AH/L` | **`LDS` / `STS`** | `TIMSK1` (**`STS`**): bit 0=`TOIE1`, bit 1=`OCIE1A` | `0x001A` | `0x0016` |
| **T/C2** (8 bits) | `TCCR2A`, `TCCR2B`, `TCNT2`, `OCR2A`, `OCR2B` | **`LDS` / `STS`** | `TIMSK2` (**`STS`**): bit 0=`TOIE2`, bit 1=`OCIE2A` | `0x0012` | `0x000E` |

> **Atenção se cair `T/C2`:** os prescalers `CS22:20` são `001`=÷1, `010`=÷8, `011`=÷**32**, `100`=÷**64**, `101`=÷**128**, `110`=÷**256**, `111`=÷**1024** (diferente do T/C0 e T/C1!).
