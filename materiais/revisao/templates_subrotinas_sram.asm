;=============================================================================
; BIBLIOTECA DE TEMPLATES — SUB-ROTINAS DE SRAM (ATmega328P / Assembly AVR)
;=============================================================================
; Todas as sub-rotinas abaixo seguem rigorosamente o padrão de prova:
;   - Cabeçalho completo (Descrição, Entradas, Saídas)
;   - Rótulos internos de loop separados do nome da sub-rotina
;   - Salvamento e restauração completa de contexto (SREG + regs usados)
;     em ordem LIFO, preservando ponteiros e entradas (exceto o reg de saída)
;   - Compila diretamente no MPLAB X para testar no simulador!
;
; Lista de sub-rotinas incluídas:
;   1.  init_array        (preenche vetor com sequência a partir de R21)
;   2.  zero_array        (preenche vetor com zeros)
;   3.  copy_array        (copia vetor X -> Y na mesma ordem)
;   4.  reverse_array     (copia vetor X -> Y invertido usando pré-decremento)
;   5.  search_array      (busca R21 em X; retorna índice 1-based em R22 ou 0)
;   6.  count_occurrences (conta ocorrências de R21 em X -> R22)
;   7.  max_array         (maior valor unsigned em X -> R22)
;   8.  min_array         (menor valor unsigned em X -> R22)
;   9.  sum_array_16      (soma bytes de X em 16 bits -> R23:R22)
;   10. compare_arrays    (compara X e Y -> R22 = 1 se iguais, 0 se diferentes)
;   11. read_table_index  (lê tabela[indice] em Z com carry -> R22)
;   12. ring_buffer_push  (grava R21 em buffer circular Z[idx] -> prox idx R22)
;=============================================================================
.INCLUDE <m328Pdef.inc>

.EQU TAM = 4

.DSEG
.ORG SRAM_START
    VA:     .BYTE TAM        ; vetor de teste A
    VB:     .BYTE TAM        ; cópia direta de VA
    VR:     .BYTE TAM        ; cópia reversa de VA
    BUF:    .BYTE TAM        ; buffer circular de exemplo
    BUF_I:  .BYTE 1          ; índice atual do buffer circular

.CSEG
.ORG 0x0000                  ; Vetor de Reset
    rjmp setup

.ORG 0x0034                  ; Primeiro endereço livre após vetores
setup:
    ; Inicializa a pilha (SP = RAMEND = 0x08FF)
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16

main:
    ; Exemplo 1: init_array -> VA = [10, 11, 12, 13]
    ldi  XH, HIGH(VA)
    ldi  XL, LOW(VA)
    ldi  r20, TAM
    ldi  r21, 10
    rcall init_array

    ; Exemplo 2: zero_array -> BUF = [0, 0, 0, 0]
    ldi  XH, HIGH(BUF)
    ldi  XL, LOW(BUF)
    ldi  r20, TAM
    rcall zero_array

    ; Exemplo 3: copy_array -> VB = [10, 11, 12, 13]
    ldi  XH, HIGH(VA)
    ldi  XL, LOW(VA)
    ldi  YH, HIGH(VB)
    ldi  YL, LOW(VB)
    ldi  r20, TAM
    rcall copy_array

    ; Exemplo 4: reverse_array -> VR = [13, 12, 11, 10]
    ldi  XH, HIGH(VA)
    ldi  XL, LOW(VA)
    ldi  YH, HIGH(VR + TAM)  ; Y aponta 1 posição APÓS o fim de VR (para -Y)
    ldi  YL, LOW(VR + TAM)
    ldi  r20, TAM
    rcall reverse_array

    ; Exemplo 5: search_array -> procura 12 em VA (esperado R22 = 3)
    ldi  XH, HIGH(VA)
    ldi  XL, LOW(VA)
    ldi  r20, TAM
    ldi  r21, 12
    rcall search_array

    ; Exemplo 6: count_occurrences -> conta 12 em VA (esperado R22 = 1)
    ldi  XH, HIGH(VA)
    ldi  XL, LOW(VA)
    ldi  r20, TAM
    ldi  r21, 12
    rcall count_occurrences

    ; Exemplo 7 e 8: max_array (R22 = 13) e min_array (R22 = 10)
    ldi  XH, HIGH(VA)
    ldi  XL, LOW(VA)
    ldi  r20, TAM
    rcall max_array
    rcall min_array

    ; Exemplo 9: sum_array_16 -> 10+11+12+13 = 46 (R23=0, R22=46)
    ldi  XH, HIGH(VA)
    ldi  XL, LOW(VA)
    ldi  r20, TAM
    rcall sum_array_16

    ; Exemplo 10: compare_arrays -> VA vs VB (R22 = 1, iguais)
    ldi  XH, HIGH(VA)
    ldi  XL, LOW(VA)
    ldi  YH, HIGH(VB)
    ldi  YL, LOW(VB)
    ldi  r20, TAM
    rcall compare_arrays

    ; Exemplo 11: read_table_index -> lê VA[2] (esperado R22 = 12)
    ldi  ZH, HIGH(VA)
    ldi  ZL, LOW(VA)
    ldi  r20, 2
    rcall read_table_index

    ; Exemplo 12: ring_buffer_push -> grava 0x55 em BUF[0], retorna R22 = 1
    clr  r16
    sts  BUF_I, r16
    ldi  ZH, HIGH(BUF)
    ldi  ZL, LOW(BUF)
    ldi  r20, TAM
    ldi  r21, 0x55
    lds  r22, BUF_I
    rcall ring_buffer_push
    sts  BUF_I, r22

fim_programa:
    rjmp fim_programa


;-----------------------------------------------------------------------------
; 1. Sub-rotina: init_array
; Descrição : Preenche um vetor na SRAM com valores sequenciais crescentes.
; Entradas  : X (XH:XL) = endereço inicial do vetor
;             R20       = tamanho do vetor (1..255)
;             R21       = valor inicial a gravar na posição 0
; Saídas    : Vetor preenchido na SRAM (todos os registradores preservados)
;-----------------------------------------------------------------------------
init_array:
    push r16
    in   r16, SREG
    push r16
    push XL
    push XH
    push r20
    push r21

    tst  r20                 ; protege caso tamanho == 0
    breq init_array_fim

init_array_loop:
    st   X+, r21             ; grava R21 em (X) e incrementa X
    inc  r21                 ; próximo valor sequencial
    dec  r20                 ; decrementa contador
    brne init_array_loop

init_array_fim:
    pop  r21
    pop  r20
    pop  XH
    pop  XL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 2. Sub-rotina: zero_array
; Descrição : Zera todos os bytes de um vetor na SRAM.
; Entradas  : X (XH:XL) = endereço inicial do vetor
;             R20       = tamanho do vetor (1..255)
; Saídas    : Vetor zerado na SRAM (contexto preservado)
;-----------------------------------------------------------------------------
zero_array:
    push r16
    in   r16, SREG
    push r16
    push XL
    push XH
    push r20

    tst  r20
    breq zero_array_fim
    clr  r16                 ; valor 0 para preencher

zero_array_loop:
    st   X+, r16             ; (X) <- 0, X++
    dec  r20
    brne zero_array_loop

zero_array_fim:
    pop  r20
    pop  XH
    pop  XL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 3. Sub-rotina: copy_array
; Descrição : Copia um vetor de origem para destino mantendo a ordem.
; Entradas  : X (XH:XL) = ponteiro início do vetor origem
;             Y (YH:YL) = ponteiro início do vetor destino
;             R20       = quantidade de bytes (1..255)
; Saídas    : Vetor destino preenchido (contexto preservado)
;-----------------------------------------------------------------------------
copy_array:
    push r16
    in   r16, SREG
    push r16
    push XL
    push XH
    push YL
    push YH
    push r20

    tst  r20
    breq copy_array_fim

copy_array_loop:
    ld   r16, X+             ; lê origem[i] e avança X
    st   Y+, r16             ; grava destino[i] e avança Y
    dec  r20
    brne copy_array_loop

copy_array_fim:
    pop  r20
    pop  YH
    pop  YL
    pop  XH
    pop  XL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 4. Sub-rotina: reverse_array
; Descrição : Copia um vetor da SRAM na ordem inversa para outro vetor.
; Entradas  : X (XH:XL) = ponteiro para o INÍCIO do vetor origem (VA[0])
;             Y (YH:YL) = ponteiro para 1 byte APÓS o fim do destino (VR + N)
;             R20       = tamanho do vetor (1..255)
; Saídas    : Vetor destino preenchido de trás para frente (contexto salvo)
;-----------------------------------------------------------------------------
reverse_array:
    push r16
    in   r16, SREG
    push r16
    push XL
    push XH
    push YL
    push YH
    push r20

    tst  r20
    breq reverse_array_fim

reverse_array_loop:
    ld   r16, X+             ; lê origem e pós-incrementa X
    st   -Y, r16             ; pré-decrementa Y e grava no destino
    dec  r20
    brne reverse_array_loop

reverse_array_fim:
    pop  r20
    pop  YH
    pop  YL
    pop  XH
    pop  XL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 5. Sub-rotina: search_array
; Descrição : Busca um valor em um vetor na SRAM com saída antecipada.
; Entradas  : X (XH:XL) = endereço inicial do vetor
;             R20       = tamanho do vetor (1..255)
;             R21       = valor procurado
; Saídas    : R22       = posição 1-based (1..N) se encontrado, ou 0 se não
;             (demais registradores e SREG preservados)
;-----------------------------------------------------------------------------
search_array:
    push r16
    in   r16, SREG
    push r16
    push XL
    push XH
    push r20

    clr  r22                 ; inicia índice em 0 (também serve para erro/vazio)
    tst  r20
    breq search_array_fim

search_array_loop:
    inc  r22                 ; posição atual (1, 2, ..., N)
    ld   r16, X+             ; lê elemento atual
    cp   r16, r21            ; elemento == valor procurado?
    breq search_array_fim    ; sim -> saída antecipada mantendo índice em R22
    dec  r20
    brne search_array_loop

    clr  r22                 ; terminou vetor sem achar -> retorna 0

search_array_fim:
    pop  r20
    pop  XH
    pop  XL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 6. Sub-rotina: count_occurrences
; Descrição : Conta quantas vezes o valor R21 aparece no vetor.
; Entradas  : X (XH:XL) = endereço inicial do vetor
;             R20       = tamanho do vetor (1..255)
;             R21       = valor a contar
; Saídas    : R22       = número de ocorrências encontradas
;-----------------------------------------------------------------------------
count_occurrences:
    push r16
    in   r16, SREG
    push r16
    push XL
    push XH
    push r20

    clr  r22                 ; contador de ocorrências = 0
    tst  r20
    breq count_occ_fim

count_occ_loop:
    ld   r16, X+
    cp   r16, r21            ; encontrou valor?
    brne count_occ_prox
    inc  r22                 ; soma 1 ocorrência

count_occ_prox:
    dec  r20
    brne count_occ_loop

count_occ_fim:
    pop  r20
    pop  XH
    pop  XL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 7. Sub-rotina: max_array
; Descrição : Encontra o maior valor (unsigned 0..255) em um vetor na SRAM.
; Entradas  : X (XH:XL) = endereço inicial do vetor
;             R20       = tamanho do vetor (1..255)
; Saídas    : R22       = maior valor encontrado (0 se tamanho == 0)
;-----------------------------------------------------------------------------
max_array:
    push r16
    in   r16, SREG
    push r16
    push XL
    push XH
    push r20

    clr  r22
    tst  r20
    breq max_array_fim

    ld   r22, X+             ; primeiro elemento é o máximo inicial
    dec  r20
    breq max_array_fim       ; vetor de 1 elemento já terminou

max_array_loop:
    ld   r16, X+
    cp   r16, r22            ; compara atual (R16) com máximo (R22)
    brlo max_array_prox      ; se R16 < R22 (unsigned), mantém R22
    mov  r22, r16            ; senão, atualiza máximo

max_array_prox:
    dec  r20
    brne max_array_loop

max_array_fim:
    pop  r20
    pop  XH
    pop  XL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 8. Sub-rotina: min_array
; Descrição : Encontra o menor valor (unsigned 0..255) em um vetor na SRAM.
; Entradas  : X (XH:XL) = endereço inicial do vetor
;             R20       = tamanho do vetor (1..255)
; Saídas    : R22       = menor valor encontrado (0 se tamanho == 0)
;-----------------------------------------------------------------------------
min_array:
    push r16
    in   r16, SREG
    push r16
    push XL
    push XH
    push r20

    clr  r22
    tst  r20
    breq min_array_fim

    ld   r22, X+             ; primeiro elemento é o mínimo inicial
    dec  r20
    breq min_array_fim       ; vetor de 1 elemento já terminou

min_array_loop:
    ld   r16, X+
    cp   r16, r22            ; compara atual (R16) com mínimo (R22)
    brsh min_array_prox      ; se R16 >= R22 (unsigned), mantém R22
    mov  r22, r16            ; senão, atualiza mínimo

min_array_prox:
    dec  r20
    brne min_array_loop

min_array_fim:
    pop  r20
    pop  XH
    pop  XL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 9. Sub-rotina: sum_array_16
; Descrição : Soma todos os bytes (unsigned) de um vetor em 16 bits.
; Entradas  : X (XH:XL) = endereço inicial do vetor
;             R20       = tamanho do vetor (1..255)
; Saídas    : R23:R22   = soma total de 16 bits (R23 = byte alto, R22 = baixo)
;-----------------------------------------------------------------------------
sum_array_16:
    push r16
    in   r16, SREG
    push r16
    push r17
    push XL
    push XH
    push r20

    clr  r22                 ; soma baixo = 0
    clr  r23                 ; soma alto  = 0
    clr  r17                 ; constante 0 para propagar carry no ADC
    tst  r20
    breq sum_array_fim

sum_array_loop:
    ld   r16, X+
    add  r22, r16            ; soma byte baixo
    adc  r23, r17            ; soma eventual carry no byte alto
    dec  r20
    brne sum_array_loop

sum_array_fim:
    pop  r20
    pop  XH
    pop  XL
    pop  r17
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 10. Sub-rotina: compare_arrays
; Descrição : Verifica se dois vetores na SRAM têm conteúdo idêntico.
; Entradas  : X (XH:XL) = ponteiro para o vetor 1
;             Y (YH:YL) = ponteiro para o vetor 2
;             R20       = tamanho dos vetores (1..255)
; Saídas    : R22       = 1 se forem iguais, 0 se houver qualquer diferença
;-----------------------------------------------------------------------------
compare_arrays:
    push r16
    in   r16, SREG
    push r16
    push r17
    push XL
    push XH
    push YL
    push YH
    push r20

    ldi  r22, 1              ; assume iguais até encontrar diferença
    tst  r20
    breq compare_arrays_fim

compare_arrays_loop:
    ld   r16, X+
    ld   r17, Y+
    cp   r16, r17            ; elementos iguais?
    brne compare_diferente   ; não -> retorna 0 imediatamente
    dec  r20
    brne compare_arrays_loop
    rjmp compare_arrays_fim

compare_diferente:
    clr  r22                 ; diferentes -> R22 = 0

compare_arrays_fim:
    pop  r20
    pop  YH
    pop  YL
    pop  XH
    pop  XL
    pop  r17
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 11. Sub-rotina: read_table_index
; Descrição : Lê o byte tabela[R20] na SRAM usando deslocamento seguro em Z.
; Entradas  : Z (ZH:ZL) = endereço base da tabela na SRAM
;             R20       = índice desejado (0..255)
; Saídas    : R22       = valor lido em tabela[R20]
;-----------------------------------------------------------------------------
read_table_index:
    push r16
    in   r16, SREG
    push r16
    push ZL
    push ZH

    clr  r16                 ; 0 para propagar carry em ZH
    add  ZL, r20             ; Z = base + indice
    adc  ZH, r16
    ld   r22, Z              ; lê o byte apontado

    pop  ZH
    pop  ZL
    pop  r16
    out  SREG, r16
    pop  r16
    ret


;-----------------------------------------------------------------------------
; 12. Sub-rotina: ring_buffer_push
; Descrição : Grava um byte em um buffer circular na SRAM e avança o índice.
; Entradas  : Z (ZH:ZL) = endereço base do buffer na SRAM
;             R20       = tamanho total do buffer (N, 1..255)
;             R21       = dado (byte) a gravar
;             R22       = índice atual de escrita (0..N-1)
; Saídas    : Dado gravado em buffer[idx]; R22 atualizado para próximo índice
;             (volta para 0 quando atinge N)
;-----------------------------------------------------------------------------
ring_buffer_push:
    push r16
    in   r16, SREG
    push r16
    push ZL
    push ZH

    clr  r16                 ; 0 para propagar carry em ZH
    add  ZL, r22             ; Z = base + idx
    adc  ZH, r16
    st   Z, r21              ; grava dado no buffer circular

    inc  r22                 ; avança índice
    cp   r22, r20            ; idx < N?
    brlo ring_push_fim
    clr  r22                 ; atingiu N -> volta ao início (0)

ring_push_fim:
    pop  ZH
    pop  ZL
    pop  r16
    out  SREG, r16
    pop  r16
    ret
