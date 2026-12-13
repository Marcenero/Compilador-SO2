# dados estaticos: ultimo=244 argumentos=0..15
loadIM t61 255
jump main
# GLOBAL_ARRAY canario reservado em mem[16..243]
contagem:
# reserva entrada contagem palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 245
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[244]
load t0 0
store t0 244
load t0 244
loadIM t1 0
bne t0 t1 _L0
# $3 = %0[227]
loadIM t0 16
loadD t3 t0 227
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
_L0:
load t0 244
loadIM t1 1
sub t3 t0 t1
# reserva chamada contagem palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 245
blt t61 t0 _so_pilha_sem_espaco
# arg0 = $3
move t0 t3
store t0 0
load t0 244
storeI t0 t61
subi t61 t61 1
jal contagem
addi t61 t61 1
loadI t0 t61
store t0 244
move t3 t62
move t0 t3
loadIM t1 1
add t4 t0 t1
move t62 t4
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# %0[227] = 77
loadIM t0 16
loadIM t2 77
storeD t2 t0 227
in t3
# reserva chamada main palavras=0
# arg0 = $3
move t0 t3
store t0 0
jal contagem
move t3 t62
move t0 t3
out t0
loadIM t62 9
jump _so_exit_main
loadIM t62 0
_so_exit_main:
syscall 4
# fim de função
_so_pilha_sem_espaco:
loadIM t62 8
multi t62 t62 8192
ori t62 t62 2
out t62
syscall 4
