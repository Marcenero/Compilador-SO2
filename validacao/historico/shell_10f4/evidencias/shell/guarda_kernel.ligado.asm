# dados estaticos: ultimo=17 argumentos=0..15
# Prefixo da RAM de instruções do kernel.
_vetor_boot:
jump _kernel_boot
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
_vetor_retomada:
jump _kernel_retomada
nop
nop
nop
nop
nop
nop
nop
_vetor_irq:
loadIM t3 77
_vetor_eret:
eret

_kernel_boot:
loadIM t61 255
loadIM t60 0
jump main

_kernel_retomada:
loadIM t61 255
loadIM t60 0
jal retomar
jump main

# início do código C-
# GLOBAL assinatura reservado em mem[16]
crescer:
# reserva entrada crescer palavras=42
loadIM t0 255
bgt t61 t0 _kernel_pilha_sem_espaco
loadIM t0 59
blt t61 t0 _kernel_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
storeI t60 t61
subi t61 t61 1
subi t61 t61 40
addi t60 t61 1
# PARAM nivel reservado em mem[17]
load t0 0
store t0 17
# LOCAL_ARRAY vetor em FP+0, 40 palavras
# %2[0] = %1
addi t0 t60 0
load t2 17
storeD t2 t0 0
load t0 17
loadIM t1 1
add t3 t0 t1
# reserva chamada crescer palavras=1
loadIM t0 255
bgt t61 t0 _kernel_pilha_sem_espaco
loadIM t0 18
blt t61 t0 _kernel_pilha_sem_espaco
# arg0 = $3
move t0 t3
store t0 0
load t0 17
storeI t0 t61
subi t61 t61 1
jal crescer
addi t61 t61 1
loadI t0 t61
store t0 17
# $3 = %2[0]
addi t0 t60 0
loadD t3 t0 0
move t0 t3
out t0
addi t61 t61 40
addi t61 t61 1
loadI t60 t61
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
retomar:
# reserva entrada retomar palavras=1
loadIM t0 255
bgt t61 t0 _kernel_pilha_sem_espaco
loadIM t0 18
blt t61 t0 _kernel_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
loadIM t0 77
store t0 16
# reserva chamada main palavras=0
# arg0 = 1
loadIM t0 1
store t0 0
jal crescer
_kernel_fim:
halt
# fim de função
_kernel_pilha_sem_espaco:
loadIM t62 8
multi t62 t62 8192
ori t62 t62 2
out t62
halt
