.INCLUDE <m328Pdef.inc>
    
.DSEG 
.ORG SRAM_START
    VA: .BYTE 12 ; vetor com 12 bytes
    VR: .BYTE 12 ; vetor com 12 bytes
.CSEG    

.ORG 0x0000
    rjmp setup
    
.MACRO salva_contexto
    push r16	     ; salva r16
    push r20         ; ... r20,
    push r21         ; ... r21,
    push r17	     ; ... r17
    in   r17, SREG   ;			    r17 <- SREG
    push r17         ; ... e SREG na pilha
    push XL
    push XH
    push YL
    push YH
.ENDMACRO
    
.MACRO restaura_contexto
    pop YH
    pop YL
    pop XH
    pop XL
    pop r17
    out SREG, r17    ; restaura SREG,
    pop r17
    pop r21          ; ... r21,
    pop r20          ; ... r20 da pilha    
    pop r16
.ENDMACRO
    
.MACRO set_ponteiros
    LDI XH, HIGH(VA)
    LDI XL, LOW(VA) ; X - VA[0]
    LDI YH, HIGH(VR + 12)
    LDI YL, LOW(VR + 12) ; Y - VR[12]
.ENDMACRO
   
.ORG 0x0034
;=================================================
;CONFIGURA OS PONTEIROS PARA OS VETORES QUE SERÃO
;UTILIZADOS PARA ESCRITA E LEITURA
;=================================================
setup
    ; inicializa a pilha
    ldi  r16, HIGH(RAMEND)
    out  SPH, r16
    ldi  r16, LOW(RAMEND)
    out  SPL, r16
    
    set_ponteiros
    LDI R20, 12  ; contador para o loop
    LDI R21, 31  ; valor inicial para armazenar
    
main
    rcall init_array	; chama a subrotina que preenche VA
    
    clr r22
    ldi  r21, 31	; valor que quero encontrar
    rcall search_array
        
    clr r22
    ldi r21, 5		; valor que quero encontrar
    rcall search_array
            
    rcall reverse_array ; chama a subrotina que preenche VR
            
    LDI XH, HIGH(VR)
    LDI XL, LOW(VR)     ; X -> VR[0]
    
    clr r22
    ldi r21, 31		; valor que quero buscar
    rcall search_array
    
    rjmp end

    
;=================================================
;SUBROTINA PARA PREENCHER VA DE 31 À 42
;=================================================
init_array   
    
    salva_contexto
    
fill_vector_loop
    ST X+, R21	; VA[X] - R21, depois X++
    
    inc R21	; incrementa R21 (R21++)
    
    dec R20	; decrementa R20 (R20--)
    
    brne fill_vector_loop ; executa a surotina novamente enquanto 
		    ; ... houverem posições vazias no VA
		    
    restaura_contexto

    ret
    
;=================================================
;SUBROTINA PARA PREENCHER VR DE 42 À 31
;=================================================
reverse_array    
    salva_contexto
    
reverse_fill_vector_loop
    
    ld R16, X+	; R16 - VA[X], depois X++
    st -Y, R16  ; Y--, dedpois VR[Y] - R16
    
    dec R20	; decrementa R20 (R20--)
    
    brne reverse_fill_vector_loop ; repete enquanto R20 != 0
    
    restaura_contexto   
    
    ret   
    
search_array
    push r19
    salva_contexto
    
search_vector_loop
    inc R22

    ld R19, X+ ; VA[X] - R21, depois X++
    
    cp R19, R21 ; compara R19 com R21 (valor que quero encontrar)
    breq search_end
    
    dec r20    
    brne search_vector_loop
    
    clr r22
       
search_end        
    restaura_contexto
    pop r19
    
    ret
end
    rjmp end