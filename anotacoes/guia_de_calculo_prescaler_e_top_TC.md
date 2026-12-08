# Passo a Passo: Cálculo de Prescaler e TOP (ATmega328p)

## 1. Definir o tempo da interrupção ($t_{\text{int}}$)

* **Para temporização simples (ex.: piscar LED ou evento periódico):**
  

  $$
  t_{\text{int}} = t_{\text{desejado}}
  $$

* **Para gerar onda quadrada (inversão de pino na ISR):**
  

  $$
  t_{\text{int}} = \frac{T}{2} = \frac{1}{2 \cdot f_{\text{onda}}}
  $$

## 2. Verificar os limites do hardware

* **Prescalers disponíveis:** $\{1,\ 8,\ 64,\ 256,\ 1024\}$

* **Limite do** $\text{TOP}$**:**

  * **T/C0 e T/C2 (8 bits):** $0 \le \text{TOP} \le 255$

  * **T/C1 (16 bits):** $0 \le \text{TOP} \le 65\,535$

## 3. Calcular o $\text{TOP}$ (Modo CTC) **\[No modo normal, $\text{TOP}$ é fixo em 255\]**

No modo CTC, o valor calculado para $\text{TOP}$ é escrito diretamente no registrador de comparação (`OCR0A` ou `OCR1A`).

1. **Calcular o total de ciclos de clock necessários:**
   

   $$
   N_{\text{ciclos}} = t_{\text{int}} \cdot f_{\text{osc}}
   $$

2. **Testar os prescalers para encontrar um** $\text{TOP}$ **inteiro dentro do limite de bits:**
   

   $$
   \text{TOP} = \frac{N_{\text{ciclos}}}{\text{prescaler}} - 1
   $$

   *(Dica: escolha o menor prescaler que resulte em um* $\text{TOP}$ *inteiro e válido, pois ele garante maior resolução).*

## 4. Se o tempo for longo demais para o T/C0 ($\text{TOP} > 255$)

Quando o timer de 8 bits não consegue contar o tempo todo de uma vez, dividimos o tempo em **$N$ repetições** (contadas por software na ISR):

1. **Escolha um valor de $\text{TOP}$ que caiba em 8 bits** ($\le 255$) e que gere um tempo menor ($t_{\text{bloco}}$):
   $$
   t_{\text{bloco}} = \frac{(\text{TOP} + 1) \times \text{prescaler}}{f_{\text{osc}}}
   $$

2. **Calcule quantas vezes a interrupção precisa acontecer ($N$):**
   $$
   N = \frac{t_{\text{desejado}}}{t_{\text{bloco}}}
   $$

   *(Escolha uma combinação de $\text{TOP}$ e prescaler em que $N$ seja um número inteiro).*

## 5. Conferência (Fórmula inversa)

Para validar se os valores escolhidos geram exatamente o tempo esperado:

$$
t_{\text{int}} = \frac{(\text{TOP} + 1) \times \text{prescaler}}{f_{\text{osc}}}
$$