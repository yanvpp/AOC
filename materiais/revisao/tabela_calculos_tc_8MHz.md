# Tabela Completa de Cálculos — T/C0, T/C1 e T/C2 @ **8 MHz**

> **Fórmulas essenciais ($f_{\text{osc}} = 8\,\text{MHz}$):**
> - **Modo Normal (estouro puro):** $t_{\text{estouro}} = \frac{(256\text{ ou }65536) \times \text{prescaler}}{8\,\text{MHz}}$ *(o dobro do tempo de 16 MHz!)*
> - **Modo Normal com pré-carga:** $\text{TCNT}_{\text{init}} = (256\text{ ou }65536) - \frac{t \times 8\,\text{MHz}}{\text{prescaler}}$ *(recarregar `TCNTx` no início de toda ISR!)*
> - **Modo CTC (comparação A):** $\text{TOP} = \text{OCRxA} = \frac{t_{\text{int}} \times 8\,\text{MHz}}{\text{prescaler}} - 1$
> - **Onda quadrada de frequência $f_{\text{onda}}$ (com `SBI PINx, bit` na ISR):**
>   o pino inverte **2 vezes por período**, então **$t_{\text{int}} = \dfrac{T}{2} = \dfrac{1}{2 \cdot f_{\text{onda}}}$**!

---

## 1. Modo Normal (Estouro) e Bits de Prescaler @ 8 MHz

### 1A. `T/C0` (8 bits) e `T/C1` (16 bits) — `TCCR0B` (`OUT`) / `TCCR1B` (`STS`)

| `CSx2:0` | `TCCR0B` (Normal/CTC) | `TCCR1B` (**Normal**) | `TCCR1B` (**CTC**, `WGM12=1`) | Prescaler | 1 tick | Estouro `T/C0` (256 ticks) | Estouro `T/C1` (65536 ticks) |
|---|---|---|---|---|---|---|---|
| `000` | `0b0000_0000` | `0b0000_0000` | `0b0000_1000` *(ou `0x00`)* | **Parado** | — | — | — |
| `001` | `0b0000_0001` | `0b0000_0001` | `0b0000_1001` | **÷ 1** | 125 ns | **32 µs** | **8,192 ms** |
| `010` | `0b0000_0010` | `0b0000_0010` | `0b0000_1010` | **÷ 8** | 1 µs | **256 µs** | **65,536 ms** |
| `011` | `0b0000_0011` | `0b0000_0011` | `0b0000_1011` | **÷ 64** | 8 µs | **2,048 ms** | **524,288 ms** |
| `100` | `0b0000_0100` | `0b0000_0100` | `0b0000_1100` | **÷ 256** | 32 µs | **8,192 ms** | **2,097152 s** |
| `101` | `0b0000_0101` | `0b0000_0101` | `0b0000_1101` | **÷ 1024** | 128 µs | **32,768 ms** | **8,388608 s** |
| `110` | `0b0000_0110` | `0b0000_0110` | `0b0000_1110` | Externo `T0`/`T1` descida | — | — | — |
| `111` | `0b0000_0111` | `0b0000_0111` | `0b0000_1111` | Externo `T0`/`T1` subida | — | — | — |

### 1B. `T/C2` (8 bits) — `TCCR2B` (**`STS` obrigatório!** Prescalers DIFERENTES!)

| `CS22:20` | `TCCR2B` (Normal/CTC) | Prescaler | 1 tick | Estouro `T/C2` (256 ticks) |
|---|---|---|---|---|
| `000` | `0b0000_0000` | **Parado** | — | — |
| `001` | `0b0000_0001` | **÷ 1** | 125 ns | **32 µs** |
| `010` | `0b0000_0010` | **÷ 8** | 1 µs | **256 µs** |
| `011` | `0b0000_0011` | **÷ 32** *(exclusivo T/C2)* | 4 µs | **1,024 ms** |
| `100` | `0b0000_0100` | **÷ 64** | 8 µs | **2,048 ms** |
| `101` | `0b0000_0101` | **÷ 128** *(exclusivo T/C2)* | 16 µs | **4,096 ms** |
| `110` | `0b0000_0110` | **÷ 256** | 32 µs | **8,192 ms** |
| `111` | `0b0000_0111` | **÷ 1024** | 128 µs | **32,768 ms** |

---

## 2. Modo Normal — Contagem de Estouros e Pré-Carga (`TCNTx`) @ 8 MHz

### 2A. Contagem de estouros sem pré-carga (`T/C0` e `T/C2` com ÷1024 → 32,768 ms/estouro)

| Tempo aproximado | Nº de estouros (`N`) | Tempo real obtido | `TCCR0B` (`OUT`) | `TCCR2B` (`STS`) |
|---|---|---|---|---|
| **~100 ms** | **3** | 98,30 ms | `0b0000_0101` | `0b0000_0111` |
| **~250 ms** | **8** *(ou `÷256` × 31)* | 262,14 ms *(253,95 ms)* | `0b0000_0101` | `0b0000_0111` |
| **~500 ms** | **15** *(ou 16)* | 491,52 ms *(524,29 ms)* | `0b0000_0101` | `0b0000_0111` |
| **~1 s** | **31** *(ou 30)* | **1.015,81 ms** *(983,04 ms)* | `0b0000_0101` | `0b0000_0111` |
| **~2 s** | **61** | 1.998,85 ms | `0b0000_0101` | `0b0000_0111` |
| **~4 s** | **122** | 3.997,70 ms | `0b0000_0101` | `0b0000_0111` |

- **`T/C1` Modo Normal sem pré-carga @ 8 MHz:** `÷64` gera **~0,5 s** por estouro (524,29 ms → 2 estouros ≈ 1,049 s); `÷256` gera **~2 s** em 1 estouro (2,097 s); `÷1024` gera **~8 s** em 1 estouro (8,389 s).

### 2B. Modo Normal com Pré-Carga Exata (recarregar `TCNTx` no `setup` e em toda ISR!)

| Timer | Tempo exato | Prescaler | Ticks necessários | Valor de pré-carga (`TCNTx`) | Hex (`H` / `L` no T/C1) |
|---|---|---|---|---|---|
| **T/C0** | **100 µs** | ÷ 8 | 100 | `TCNT0 = 156` | `0x9C` |
| **T/C0** | **250 µs** | ÷ 8 | 250 | `TCNT0 = 6` | `0x06` |
| **T/C0** | **1 ms** | ÷ 64 | 125 | `TCNT0 = 131` | `0x83` |
| **T/C0** | **2 ms** | ÷ 64 | 250 | `TCNT0 = 6` | `0x06` |
| **T/C0** | **4 ms** | ÷ 256 | 125 | `TCNT0 = 131` | `0x83` |
| **T/C0** | **8 ms** | ÷ 256 | 250 | `TCNT0 = 6` | `0x06` |
| **T/C0** | **16 ms** | ÷ 1024 | 125 | `TCNT0 = 131` | `0x83` |
| **T/C0** | **32 ms** | ÷ 1024 | 250 | `TCNT0 = 6` | `0x06` |
| **T/C2** | **500 µs** | ÷ 32 | 125 | `TCNT2 = 131` (`STS`) | `0x83` |
| **T/C2** | **1 ms** | ÷ 32 | 250 | `TCNT2 = 6` (`STS`) | `0x06` |
| **T/C2** | **2 ms** | ÷ 128 | 125 | `TCNT2 = 131` (`STS`) | `0x83` |
| **T/C2** | **4 ms** | ÷ 128 | 250 | `TCNT2 = 6` (`STS`) | `0x06` |
| **T/C2** | **16 ms** | ÷ 1024 | 125 | `TCNT2 = 131` (`STS`) | `0x83` |
| **T/C1** | **100 ms** | ÷ 64 | 12500 | `TCNT1 = 53036` (`STS`) | `0xCF` / `0x2C` |
| **T/C1** | **250 ms** | ÷ 64 | 31250 | `TCNT1 = 34286` (`STS`) | `0x85` / `0xEE` |
| **T/C1** | **500 ms** | ÷ 256 | 15625 | `TCNT1 = 49911` (`STS`) | `0xC2` / `0xF7` |
| **T/C1** | **1,0 s** | ÷ 256 | 31250 | `TCNT1 = 34286` (`STS`) | `0x85` / `0xEE` |
| **T/C1** | **2,0 s** | ÷ 1024 | 15625 | `TCNT1 = 49911` (`STS`) | `0xC2` / `0xF7` |
| **T/C1** | **4,0 s** | ÷ 1024 | 31250 | `TCNT1 = 34286` (`STS`) | `0x85` / `0xEE` |
| **T/C1** | **8,0 s** | ÷ 1024 | 62500 | `TCNT1 = 3036` (`STS`) | `0x0B` / `0xDC` |

> ⚠️ **16 bits no `T/C1`:** na escrita de `TCNT1`, escreva **SEMPRE `TCNT1H` primeiro** e depois `TCNT1L` (ambos com `STS`).

---

## 3. `T/C0` em Modo CTC @ 8 MHz (`0 ≤ OCR0A ≤ 255`)

Configuração: `OUT TCCR0A, 0b0000_0010` (`WGM01=1`) · `STS TIMSK0, 0b0000_0010` (`OCIE0A=1`) · Vetor **`.ORG 0x001C`**

### 3A. Tempos diretos (1 interrupção)

| $t_{\text{int}}$ desejado | Onda quadrada ($f = \frac{1}{2 t_{\text{int}}}$) | Prescaler | `TCCR0B` (`OUT`) | `OCR0A` (TOP) | Opção alternativa |
|---|---|---|---|---|---|
| **2,5 µs** | 200 kHz ($T = 5\,\mu\text{s}$) | ÷ 1 | `0b0000_0001` | **19** | — |
| **5 µs** | 100 kHz ($T = 10\,\mu\text{s}$) | ÷ 1 | `0b0000_0001` | **39** | ÷ 8, `OCR0A = 4` |
| **10 µs** | 50 kHz ($T = 20\,\mu\text{s}$) | ÷ 1 | `0b0000_0001` | **79** | ÷ 8, `OCR0A = 9` |
| **20 µs** | 25 kHz ($T = 40\,\mu\text{s}$) | ÷ 1 | `0b0000_0001` | **159** | ÷ 8, `OCR0A = 19` |
| **25 µs** | 20 kHz ($T = 50\,\mu\text{s}$) | ÷ 1 | `0b0000_0001` | **199** | ÷ 8, `OCR0A = 24` |
| **50 µs** | 10 kHz ($T = 100\,\mu\text{s}$) | ÷ 8 | `0b0000_0010` | **49** | — |
| **100 µs** | 5 kHz ($T = 200\,\mu\text{s}$) | ÷ 8 | `0b0000_0010` | **99** | — |
| **200 µs** | 2,5 kHz ($T = 400\,\mu\text{s}$) | ÷ 8 | `0b0000_0010` | **199** | ÷ 64, `OCR0A = 24` |
| **250 µs** | 2 kHz ($T = 500\,\mu\text{s}$) | ÷ 8 | `0b0000_0010` | **249** | — |
| **1 ms** | 500 Hz ($T = 2\,\text{ms}$) | ÷ 64 | `0b0000_0011` | **124** | — |
| **2 ms** | 250 Hz ($T = 4\,\text{ms}$) | ÷ 64 | `0b0000_0011` | **249** | — |
| **4 ms** | 125 Hz ($T = 8\,\text{ms}$) | ÷ 256 | `0b0000_0100` | **124** | — |
| **8 ms** | 62,5 Hz ($T = 16\,\text{ms}$) | ÷ 256 | `0b0000_0100` | **249** | — |
| **16 ms** | 31,25 Hz ($T = 32\,\text{ms}$) | ÷ 1024 | `0b0000_0101` | **124** | — |
| **32 ms** | 15,625 Hz ($T = 64\,\text{ms}$) | ÷ 1024 | `0b0000_0101` | **249** | — |

> **Pegadinha @ 8 MHz — sem `OCR0A` exato em 1 tiro no `T/C0`:**
> - **500 µs** (1 kHz): use `250 µs` (`÷8`, `OCR0A = 249`) com `N = 2` (ou use **`T/C2`** com `÷32`, `OCR2A = 124`!).
> - **5 ms** (100 Hz): use `1 ms` (`÷64`, `OCR0A = 124`) com `N = 5`.
> - **10 ms** (50 Hz): use `2 ms` (`÷64`, `OCR0A = 249`) com `N = 5` (ou `1 ms` × `10`).

### 3B. Tempos longos no `T/C0` CTC @ 8 MHz (com contador de software `N` na ISR)

| Tempo total desejado | Base ($t_{\text{bloco}}$) | Prescaler | `TCCR0B` (`OUT`) | `OCR0A` | Nº de interrupções (`N`) |
|---|---|---|---|---|---|
| **50 ms** | 1 ms | ÷ 64 | `0b0000_0011` | 124 | **50** |
| **100 ms** | 2 ms | ÷ 64 | `0b0000_0011` | 249 | **50** |
| **200 ms** | 4 ms | ÷ 256 | `0b0000_0100` | 124 | **50** |
| **250 ms** | 2 ms | ÷ 64 | `0b0000_0011` | 249 | **125** |
| **500 ms** | 4 ms | ÷ 256 | `0b0000_0100` | 124 | **125** |
| **1,0 s (exato)** | **8 ms** | **÷ 256** | **`0b0000_0100`** | **249** | **125** |
| **1,0 s (alt.)** | 4 ms | ÷ 256 | `0b0000_0100` | 124 | **250** |
| **2,0 s (exato)** | **16 ms** | **÷ 1024** | **`0b0000_0101`** | **124** | **125** |
| **4,0 s (exato)** | **16 ms** | **÷ 1024** | **`0b0000_0101`** | **124** | **250** |
| **4,0 s (alt.)** | 32 ms | ÷ 1024 | `0b0000_0101` | 249 | **125** |

---

## 4. `T/C1` (16 bits) em Modo CTC @ 8 MHz (`0 ≤ OCR1A ≤ 65535`)

Configuração (tudo via **`STS`**, byte **ALTO** primeiro): `TCCR1A = 0x00` · `OCR1AH` depois `OCR1AL` · `TIMSK1 = 0b0000_0010` (`OCIE1A=1`) · `TCCR1B = 0b0000_1xxx` (`WGM12=1`) · Vetor **`.ORG 0x0016`**

| Tempo exato ($t_{\text{int}}$) | Prescaler | `TCCR1B` (`STS`) | `OCR1A` (decimal) | `OCR1A` (hex: `H` / `L`) |
|---|---|---|---|---|
| **10 ms** | ÷ 8 | `0b0000_1010` | **9999** | `0x27` / `0x0F` |
| **20 ms** | ÷ 8 | `0b0000_1010` | **19999** | `0x4E` / `0x1F` |
| **50 ms** | ÷ 8 | `0b0000_1010` | **49999** | `0xC3` / `0x4F` |
| **100 ms** | ÷ 64 | `0b0000_1011` | **12499** | `0x30` / `0xD3` |
| **200 ms** | ÷ 64 | `0b0000_1011` | **24999** | `0x61` / `0xA7` |
| **250 ms** | ÷ 64 | `0b0000_1011` | **31249** | `0x7A` / `0x11` |
| **500 ms** | ÷ 64 | `0b0000_1011` | **62499** | `0xF4` / `0x23` |
| **500 ms (alt.)** | ÷ 256 | `0b0000_1100` | **15624** | `0x3D` / `0x08` |
| **1,0 s** | **÷ 256** | **`0b0000_1100`** | **31249** | **`0x7A` / `0x11`** |
| **2,0 s** | **÷ 256** | **`0b0000_1100`** | **62499** | **`0xF4` / `0x23`** |
| **2,0 s (alt.)** | ÷ 1024 | `0b0000_1101` | **15624** | `0x3D` / `0x08` |
| **4,0 s** | **÷ 1024** | **`0b0000_1101`** | **31249** | **`0x7A` / `0x11`** |
| **8,0 s** | **÷ 1024** | **`0b0000_1101`** | **62499** | **`0xF4` / `0x23`** |

---

## 5. `T/C2` (8 bits) em Modo CTC @ 8 MHz (`0 ≤ OCR2A ≤ 255`)

Configuração (**TODOS com `STS`**!): `STS TCCR2A, 0b0000_0010` (`WGM21=1`) · `STS TIMSK2, 0b0000_0010` (`OCIE2A=1`) · Vetor **`.ORG 0x000E`**

### 5A. Tempos diretos (1 interrupção) — atenção aos bits de `TCCR2B`!

| $t_{\text{int}}$ desejado | Onda quadrada ($f = \frac{1}{2 t_{\text{int}}}$) | Prescaler | `TCCR2B` (**`STS`**) | `OCR2A` (**`STS`**) | Opção alternativa |
|---|---|---|---|---|---|
| **2,5 µs** | 200 kHz | ÷ 1 | `0b0000_0001` | **19** | — |
| **5 µs** | 100 kHz | ÷ 1 | `0b0000_0001` | **39** | ÷ 8, `OCR2A = 4` |
| **10 µs** | 50 kHz | ÷ 1 | `0b0000_0001` | **79** | ÷ 8, `OCR2A = 9` |
| **20 µs** | 25 kHz | ÷ 1 | `0b0000_0001` | **159** | ÷ 8, `OCR2A = 19` |
| **25 µs** | 20 kHz | ÷ 1 | `0b0000_0001` | **199** | ÷ 8, `OCR2A = 24` |
| **50 µs** | 10 kHz | ÷ 8 | `0b0000_0010` | **49** | — |
| **100 µs** | 5 kHz | ÷ 8 | `0b0000_0010` | **99** | ÷ 32, `OCR2A = 24` |
| **200 µs** | 2,5 kHz | ÷ 8 | `0b0000_0010` | **199** | ÷ 32, `OCR2A = 49` |
| **250 µs** | 2 kHz | ÷ 8 | `0b0000_0010` | **249** | — |
| **500 µs** ⭐ | 1 kHz *(exclusivo T/C2!)* | **÷ 32** | **`0b0000_0011`** | **124** | — |
| **1 ms** | 500 Hz | ÷ 32 | `0b0000_0011` | **249** | ÷ 64 (`0b100`), `OCR2A = 124` |
| **2 ms** | 250 Hz | ÷ 128 | `0b0000_0101` | **124** | ÷ 64 (`0b100`), `OCR2A = 249` |
| **4 ms** | 125 Hz | ÷ 128 | `0b0000_0101` | **249** | ÷ 256 (`0b110`), `OCR2A = 124` |
| **8 ms** | 62,5 Hz | ÷ 256 | `0b0000_0110` | **249** | — |
| **16 ms** | 31,25 Hz | ÷ 1024 | `0b0000_0111` | **124** | — |
| **32 ms** | 15,625 Hz | ÷ 1024 | `0b0000_0111` | **249** | — |

### 5B. Tempos longos no `T/C2` CTC @ 8 MHz (com contador `N` na ISR)

| Tempo total desejado | Base ($t_{\text{bloco}}$) | Prescaler | `TCCR2B` (**`STS`**) | `OCR2A` | Nº de interrupções (`N`) |
|---|---|---|---|---|---|
| **50 ms** | 1 ms | ÷ 64 | `0b0000_0100` | 124 | **50** |
| **100 ms** | 2 ms | ÷ 128 | `0b0000_0101` | 124 | **50** |
| **250 ms** | 2 ms | ÷ 128 | `0b0000_0101` | 124 | **125** |
| **500 ms** | 4 ms | ÷ 128 | `0b0000_0101` | 249 | **125** |
| **1,0 s (exato)** | **8 ms** | **÷ 256** | **`0b0000_0110`** | **249** | **125** |
| **2,0 s (exato)** | **16 ms** | **÷ 1024** | **`0b0000_0111`** | **124** | **125** |
| **4,0 s (exato)** | **16 ms** | **÷ 1024** | **`0b0000_0111`** | **124** | **250** |

---

## 6. Resumo Rápido de Registradores, Instruções e Vetores

| Timer | Registradores | Instrução obrigatória | Modo CTC | Habilitação (`TIMSKx`, **`STS`**) | Vetor OVF | Vetor COMPA |
|---|---|---|---|---|---|---|
| **T/C0** (8 bits) | `TCCR0A`, `TCCR0B`, `TCNT0`, `OCR0A`, `OCR0B` | `IN` / `OUT` | `WGM01=1` em `TCCR0A` (`0x02`) | `TIMSK0`: bit 0=`TOIE0`, bit 1=`OCIE0A` | `0x0020` | `0x001C` |
| **T/C1** (16 bits) | `TCCR1A`, `TCCR1B`, `TCNT1H/L`, `OCR1AH/L` | **`LDS` / `STS`** | `WGM12=1` em `TCCR1B` (`0x08`) | `TIMSK1`: bit 0=`TOIE1`, bit 1=`OCIE1A` | `0x001A` | `0x0016` |
| **T/C2** (8 bits) | `TCCR2A`, `TCCR2B`, `TCNT2`, `OCR2A`, `OCR2B` | **`LDS` / `STS`** | `WGM21=1` em `TCCR2A` (`0x02`) | `TIMSK2`: bit 0=`TOIE2`, bit 1=`OCIE2A` | `0x0012` | `0x000E` |
